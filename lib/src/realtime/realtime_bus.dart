// The realtime bus — folds a transport's event stream into live presence state.
//
// This is `presences = fold(events)` made concrete, mirroring the kernel's
// `state = fold(ledger)`. The bus owns a [RealtimeTransport] and a roster of
// [Presence]; every inbound [SyncEvent] folds into the roster via
// [Presence.apply]. The UI reads [presences] and [connection] and never touches
// the wire. Because the transport is a seam, the bus runs identically over live
// SSE or the offline simulator — the same code path demos multiplayer with no
// backend and scales to a real one.

import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'presence.dart';
import 'realtime_transport.dart';
import 'sync_event.dart';

/// Folds a [SyncEvent] into the roster, returning a new map. Pure: the bus
/// keeps the authoritative roster immutable and rebinds a fresh copy on every
/// event, so the presence painter reprojects from one source of truth.
Map<String, Presence> foldPresence(
  Map<String, Presence> roster,
  SyncEvent event,
  DateTime now,
) {
  switch (event) {
    case PresenceJoin():
      return {...roster, event.userId: joinPresence(event, now)};
    case PresenceLeave():
      return {...roster}..remove(event.userId);
    case CursorMove() || NodeSelect() || Heartbeat():
      final current = roster[event.userId];
      if (current == null) return roster;
      return {...roster, event.userId: current.apply(event)};
  }
}

/// Owns a transport + roster and exposes the live state the UI renders.
class RealtimeBus {
  final RealtimeTransport transport;
  final String localUserId;
  final String localName;
  final Duration staleAfter;

  Map<String, Presence> _presences = <String, Presence>{};
  final _presencesCtrl =
      ValueNotifier<Map<String, Presence>>(<String, Presence>{});
  final _connectionCtrl = ValueNotifier<ConnectionState>(ConnectionState.offline);
  final _eventsCtrl = StreamController<SyncEvent>.broadcast();

  StreamSubscription<SyncEvent>? _eventsSub;
  StreamSubscription<ConnectionState>? _stateSub;
  Timer? _gcTimer;
  int _seq = 0;

  RealtimeBus({
    required this.transport,
    required this.localUserId,
    required this.localName,
    this.staleAfter = const Duration(seconds: 12),
  });

  /// The live roster. The presence painter binds to this ValueNotifier and
  /// repaints on every change — other users' cursors, selections, joins/leaves.
  ValueNotifier<Map<String, Presence>> get presences => _presencesCtrl;

  /// Current connection state for the HUD.
  ValueNotifier<ConnectionState> get connection => _connectionCtrl;

  /// The raw event stream — for logging, the feed, or custom projections.
  Stream<SyncEvent> get rawEvents => _eventsCtrl.stream;

  /// Connect the transport and start folding. Safe to call repeatedly.
  /// Subscribes to the transport *before* connecting so the events a
  /// transport emits during connect (e.g. PresenceJoin) aren't missed — the
  /// controller is eager, so the subscription lands on the right stream.
  Future<void> start() async {
    _eventsSub = transport.events.listen(_onEvent);
    _stateSub = transport.onStateChanged.listen((s) {
      _connectionCtrl.value = s;
      if (s == ConnectionState.connected) _startGc();
    });
    _connectionCtrl.value = transport.state;
    await transport.connect();
  }

  void _onEvent(SyncEvent event) {
    _presences = _presences.folded(event);
    _emit();
    _eventsCtrl.add(event);
  }

  /// Publish a local cursor move (throttled by the caller). Echoes to the
  /// roster immediately for zero-perceived-latency local movement.
  void moveCursor(Offset world) {
    final e = CursorMove(
        userId: localUserId, x: world.dx, y: world.dy, seq: _seq++);
    _presences = _presences.folded(e);
    _emit();
    transport.send(e);
  }

  /// Publish a local node selection.
  void selectNode(String? nodeId) {
    final e = NodeSelect(userId: localUserId, nodeId: nodeId, seq: _seq++);
    _presences = _presences.folded(e);
    _emit();
    transport.send(e);
  }

  /// Evict presences that have gone stale (no event in [staleAfter]).
  void _gc() {
    final now = DateTime.now();
    var changed = false;
    final next = <String, Presence>{};
    for (final entry in _presences.entries) {
      if (now.difference(entry.value.lastSeen) > staleAfter) {
        changed = true;
      } else {
        next[entry.key] = entry.value;
      }
    }
    if (changed) {
      _presences = next;
      _emit();
    }
  }

  void _startGc() {
    _gcTimer?.cancel();
    _gcTimer = Timer.periodic(const Duration(seconds: 3), (_) => _gc());
  }

  void _emit() {
    _presencesCtrl.value = Map.unmodifiable(_presences);
  }

  Future<void> dispose() async {
    _gcTimer?.cancel();
    // Stop the transport synchronously (its dispose() prefix cancels its
    // periodic timer) before awaiting anything — the caller's dispose() is
    // often synchronous and can't await, so this is the only way to guarantee
    // no timer survives teardown.
    transport.dispose();
    await _eventsSub?.cancel();
    await _stateSub?.cancel();
    await _eventsCtrl.close();
  }
}

extension _RosterOps on Map<String, Presence> {
  /// Folds [event] into this roster via the pure [foldPresence], returning the
  /// new map (a fresh copy when changed, the same ref when not).
  Map<String, Presence> folded(SyncEvent event) =>
      foldPresence(this, event, DateTime.now());
}
