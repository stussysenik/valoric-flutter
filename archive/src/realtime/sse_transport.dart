// The live realtime transport — Server-Sent Events over HTTP.
//
// Connects to an SSE endpoint (default `/sync/stream`), parses the
// `text/event-stream` wire format, and emits decoded [SyncEvent]s. Outbound
// events are POSTed to [postUrl]. On any drop it reconnects with exponential
// backoff (capped), so a flaky network degrades to reconnecting instead of
// dying. This is the production path; [SimulatorTransport] is the offline
// default. The bus never knows which one it's talking to.
//
// SSE wire format parsed here:
//   event: <type>
//   data: <json>
//   <blank line = dispatch>

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'realtime_transport.dart';
import 'sync_event.dart';

/// Decodes typed [SyncEvent]s from the JSON `data:` payload. A transport-level
/// concern (wire → algebra) kept pure so it's unit-testable without a socket.
/// Returns null for unparseable payloads — the bus skips them, it never throws.
SyncEvent? decodeEvent(String type, String data) {
  Map<String, dynamic> json;
  try {
    json = jsonDecode(data) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
  int seq(Map<String, dynamic> json, [int fallback = 0]) =>
      (json['seq'] as int?) ?? fallback;
  switch (type) {
    case 'presence_join':
      return PresenceJoin(
        userId: json['userId'] as String,
        name: json['name'] as String? ?? 'anon',
        color: (json['color'] as int?) ?? 0xFF5C7CFF,
        seq: seq(json),
      );
    case 'presence_leave':
      return PresenceLeave(userId: json['userId'] as String, seq: seq(json));
    case 'cursor':
      return CursorMove(
        userId: json['userId'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        seq: seq(json),
      );
    case 'select':
      return NodeSelect(
        userId: json['userId'] as String,
        nodeId: json['nodeId'] as String?,
        seq: seq(json),
      );
    case 'heartbeat':
      return Heartbeat(userId: json['userId'] as String, seq: seq(json));
    default:
      return null;
  }
}

/// Encodes an outbound [SyncEvent] to the `{event, data}` SSE frame the server
/// expects. Pure + testable.
({String event, String data}) encodeEvent(SyncEvent e) {
  String type;
  Map<String, dynamic> json;
  switch (e) {
    case PresenceJoin(:final userId, :final name, :final color, :final seq):
      type = 'presence_join';
      json = {'userId': userId, 'name': name, 'color': color, 'seq': seq};
    case PresenceLeave(:final userId, :final seq):
      type = 'presence_leave';
      json = {'userId': userId, 'seq': seq};
    case CursorMove(:final userId, :final x, :final y, :final seq):
      type = 'cursor';
      json = {'userId': userId, 'x': x, 'y': y, 'seq': seq};
    case NodeSelect(:final userId, :final nodeId, :final seq):
      type = 'select';
      json = {'userId': userId, 'nodeId': nodeId, 'seq': seq};
    case Heartbeat(:final userId, :final seq):
      type = 'heartbeat';
      json = {'userId': userId, 'seq': seq};
  }
  return (event: type, data: jsonEncode(json));
}

class SseTransport implements RealtimeTransport {
  final String streamUrl;
  final String postUrl;
  final http.Client _client;
  final Duration baseDelay;
  final Duration maxDelay;

  StreamController<SyncEvent>? _ctrl;
  final _stateCtrl = StreamController<ConnectionState>.broadcast();
  StreamSubscription<String>? _streamSub;
  ConnectionState _state = ConnectionState.offline;
  bool _disposed = false;
  int _backoffMs = 0;

  SseTransport({
    required this.streamUrl,
    required this.postUrl,
    http.Client? client,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 16),
  }) : _client = client ?? http.Client();

  @override
  Stream<SyncEvent> get events => _ctrl?.stream ?? const Stream.empty();

  @override
  ConnectionState get state => _state;

  @override
  Stream<ConnectionState> get onStateChanged => _stateCtrl.stream;

  @override
  Future<void> connect() async {
    if (_state == ConnectionState.connected) return;
    _ctrl ??= StreamController<SyncEvent>.broadcast();
    await _connectLoop();
  }

  Future<void> _connectLoop() async {
    while (!_disposed) {
      _setState(
          _state == ConnectionState.reconnecting || _backoffMs > 0
              ? ConnectionState.reconnecting
              : ConnectionState.connecting);
      try {
        final req = http.Request('GET', Uri.parse(streamUrl))
          ..headers['Accept'] = 'text/event-stream';
        final resp = await _client.send(req);
        if (resp.statusCode != 200) {
          throw Exception('SSE ${resp.statusCode}');
        }
        _backoffMs = 0;
        _setState(ConnectionState.connected);
        final completer = Completer<void>();
        String pendingEvent = 'message';
        final buf = StringBuffer();
        _streamSub = resp.stream.transform(utf8.decoder).listen(
          (chunk) {
            for (final line in chunk.split('\n')) {
              final l = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
              if (l.isEmpty) {
                if (buf.isNotEmpty) {
                  final ev = decodeEvent(pendingEvent, buf.toString());
                  if (ev != null) _ctrl?.add(ev);
                  buf.clear();
                }
                continue;
              }
              if (l.startsWith('event:')) {
                pendingEvent = l.substring(6).trim();
              } else if (l.startsWith('data:')) {
                if (buf.isNotEmpty) buf.write('\n');
                buf.write(l.substring(5).trim());
              }
            }
          },
          onError: (Object e) {
            if (!completer.isCompleted) completer.completeError(e);
          },
          onDone: () {
            if (!completer.isCompleted) completer.complete();
          },
        );
        await completer.future;
        // Stream ended (server closed) → reconnect with backoff.
      } catch (_) {
        if (_disposed) return;
      }
      await _backoff();
    }
  }

  Future<void> _backoff() async {
    _backoffMs = _backoffMs == 0 ? baseDelay.inMilliseconds : _backoffMs * 2;
    if (_backoffMs > maxDelay.inMilliseconds) {
      _backoffMs = maxDelay.inMilliseconds;
    }
    _setState(ConnectionState.reconnecting);
    await Future<void>.delayed(Duration(milliseconds: _backoffMs));
  }

  @override
  void send(SyncEvent event) {
    if (_state != ConnectionState.connected) return;
    final f = encodeEvent(event);
    // Fire-and-forget; a dropped POST is recovered by the next heartbeat.
    unawaited(
      _client
          .post(Uri.parse(postUrl),
              headers: {'Content-Type': 'application/json'}, body: f.data)
          .catchError((Object _) => http.Response('', 500)),
    );
  }

  void _setState(ConnectionState s) {
    if (_state == s) return;
    _state = s;
    _stateCtrl.add(s);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _streamSub?.cancel();
    await _ctrl?.close();
    _ctrl = null;
    await _stateCtrl.close();
    _client.close();
    _state = ConnectionState.offline;
  }
}
