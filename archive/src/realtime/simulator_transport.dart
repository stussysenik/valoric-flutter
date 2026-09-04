// The offline realtime transport — synthesises moving ghost collaborators so
// the multiplayer surface demonstrates itself with no backend, the same way the
// [mock_generator] makes the builder run offline.
//
// It spawns N ghosts, each roaming the shared canvas with a smooth random walk
// and occasionally selecting a node. Events flow onto [events] on a timer, so
// the bus folds exactly the same stream it would from live SSE. This is the
// default transport; a live backend drops in by swapping this for
// [SseTransport] — the bus never knows the difference.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide ConnectionState;

import 'realtime_transport.dart';
import 'sync_event.dart';

/// Names + avatar colours for the synthesised collaborators. Kept small and
/// deterministic so a demo looks intentional, not noisy.
const _kGhosts = [
  _GhostSeed('ada', Color(0xFF8B5CF6)),
  _GhostSeed('lin', Color(0xFF34D399)),
  _GhostSeed('maya', Color(0xFFF59E0B)),
  _GhostSeed('theo', Color(0xFFEC4899)),
];

class _GhostSeed {
  final String name;
  final Color color;
  const _GhostSeed(this.name, this.color);
}

class _Ghost {
  final String userId;
  final String name;
  final Color color;
  double x;
  double y;
  double vx;
  double vy;
  _Ghost({
    required this.userId,
    required this.name,
    required this.color,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });
}

/// Offline transport that synthesises [ghostCount] roaming collaborators.
/// World-space bounds [bounds] match the canvas so ghosts roam where the nodes
/// are. [period] is how often each ghost emits a cursor move.
class SimulatorTransport implements RealtimeTransport {
  final int ghostCount;
  final Rect bounds;
  final Duration period;
  final Random _rng;

  StreamController<SyncEvent>? _ctrl;
  final _stateCtrl = StreamController<ConnectionState>.broadcast();
  Timer? _t;
  final Map<String, _Ghost> _ghosts = {};
  ConnectionState _state = ConnectionState.offline;
  bool _disposed = false;
  int _seq = 0;

  /// [seed] makes the simulation deterministic — handy for tests + demos that
  /// need the same ghosts every run.
  SimulatorTransport({
    this.ghostCount = 2,
    this.bounds = const Rect.fromLTWH(40, 60, 600, 700),
    this.period = const Duration(milliseconds: 120),
    int? seed,
  }) : _rng = Random(seed);

  @override
  Stream<SyncEvent> get events {
    // Eagerly create the controller so a listener can attach before
    // [connect] runs — otherwise the join events emitted during connect
    // would be broadcast into the void.
    _ctrl ??= StreamController<SyncEvent>.broadcast();
    return _ctrl!.stream;
  }

  @override
  ConnectionState get state => _state;

  @override
  Stream<ConnectionState> get onStateChanged => _stateCtrl.stream;

  @override
  Future<void> connect() async {
    if (_state == ConnectionState.connected || _disposed) return;
    _setState(ConnectionState.connecting);
    // Brief connecting delay so the HUD visibly flips connecting → connected.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (_disposed) return; // disposed during the delay
    _spawn();
    _setState(ConnectionState.connected);
    _t = Timer.periodic(period, (_) => _tick());
  }

  void _spawn() {
    final n = min(ghostCount, _kGhosts.length);
    for (var i = 0; i < n; i++) {
      final seed = _kGhosts[i];
      final id = 'ghost-$i';
      final g = _Ghost(
        userId: id,
        name: seed.name,
        color: seed.color,
        x: bounds.left + _rng.nextDouble() * bounds.width,
        y: bounds.top + _rng.nextDouble() * bounds.height,
        vx: (_rng.nextDouble() - 0.5) * 6,
        vy: (_rng.nextDouble() - 0.5) * 6,
      );
      _ghosts[id] = g;
      _ctrl?.add(PresenceJoin(
        userId: id,
        name: seed.name,
        color: seed.color.toARGB32(),
        seq: _seq++,
      ));
    }
  }

  void _tick() {
    if (_state != ConnectionState.connected) return;
    for (final g in _ghosts.values) {
      // Smooth random walk, reflected off the world bounds.
      g.x += g.vx;
      g.y += g.vy;
      if (g.x < bounds.left || g.x > bounds.right) g.vx = -g.vx;
      if (g.y < bounds.top || g.y > bounds.bottom) g.vy = -g.vy;
      g.x = g.x.clamp(bounds.left, bounds.right);
      g.y = g.y.clamp(bounds.top, bounds.bottom);
      // Nudge velocity a little so the path curves instead of bouncing straight.
      g.vx += (_rng.nextDouble() - 0.5) * 1.5;
      g.vy += (_rng.nextDouble() - 0.5) * 1.5;
      g.vx = g.vx.clamp(-8, 8);
      g.vy = g.vy.clamp(-8, 8);
      _ctrl?.add(CursorMove(userId: g.userId, x: g.x, y: g.y, seq: _seq++));
    }
  }

  @override
  void send(SyncEvent event) {
    // Offline: swallow outbound events. A live transport would POST them.
  }

  void _setState(ConnectionState s) {
    if (_state == s) return;
    _state = s;
    _stateCtrl.add(s);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _t?.cancel();
    _t = null;
    _ghosts.clear();
    await _ctrl?.close();
    _ctrl = null;
    await _stateCtrl.close();
    _state = ConnectionState.offline;
  }
}
