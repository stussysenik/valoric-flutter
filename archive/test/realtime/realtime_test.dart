// Unit tests for the realtime sync core — the algebra, the presence fold, and
// the offline simulator. These are the cheap, high-signal stress test of the
// logic: `presences = fold(events)` must hold, the simulator must emit a
// steady stream of in-bounds cursor moves, and the SSE codec must round-trip.

import 'dart:async';

import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/realtime/presence.dart';
import 'package:valoric/src/realtime/realtime_bus.dart';
import 'package:valoric/src/realtime/realtime_transport.dart';
import 'package:valoric/src/realtime/simulator_transport.dart';
import 'package:valoric/src/realtime/sse_transport.dart';
import 'package:valoric/src/realtime/sync_event.dart';

void main() {
  group('foldPresence', () {
    test('join adds a presence, leave removes it', () {
      var r = <String, Presence>{};
      final now = DateTime(2026, 1, 1);
      r = foldPresence(
          r,
          const PresenceJoin(
              userId: 'a', name: 'ada', color: 0xFF000000, seq: 0),
          now);
      expect(r.containsKey('a'), isTrue);
      expect(r['a']!.name, 'ada');

      r = foldPresence(r, const PresenceLeave(userId: 'a', seq: 1), now);
      expect(r.containsKey('a'), isFalse);
    });

    test('cursor move updates position for the right user only', () {
      var r = <String, Presence>{};
      final now = DateTime(2026, 1, 1);
      r = foldPresence(
          r,
          const PresenceJoin(
              userId: 'a', name: 'ada', color: 0xFF000000, seq: 0),
          now);
      r = foldPresence(
          r,
          const PresenceJoin(
              userId: 'b', name: 'lin', color: 0xFF000001, seq: 0),
          now);
      r = foldPresence(
          r, const CursorMove(userId: 'a', x: 10, y: 20, seq: 1), now);

      expect(r['a']!.cursor, const Offset(10, 20));
      expect(r['b']!.cursor, isNull); // untouched
    });

    test('select updates selectedNodeId', () {
      var r = <String, Presence>{};
      final now = DateTime(2026, 1, 1);
      r = foldPresence(
          r,
          const PresenceJoin(
              userId: 'a', name: 'ada', color: 0xFF000000, seq: 0),
          now);
      r = foldPresence(
          r, const NodeSelect(userId: 'a', nodeId: 'n1', seq: 1), now);
      expect(r['a']!.selectedNodeId, 'n1');
      r = foldPresence(
          r, const NodeSelect(userId: 'a', nodeId: null, seq: 2), now);
      expect(r['a']!.selectedNodeId, isNull);
    });

    test('event for an unknown user is a no-op', () {
      final r = <String, Presence>{};
      final now = DateTime(2026, 1, 1);
      final out = foldPresence(
          r, const CursorMove(userId: 'ghost', x: 1, y: 2, seq: 0), now);
      expect(out, same(r)); // unchanged -> same reference
    });
  });

  group('Presence.apply', () {
    test('returns same reference when the event is not about me', () {
      final p = Presence(
        userId: 'a',
        name: 'ada',
        color: const Color(0xFF000000),
        lastSeen: DateTime(2026),
      );
      final applied = p.apply(
          const CursorMove(userId: 'b', x: 1, y: 2, seq: 0));
      expect(applied, same(p));
    });
  });

  group('SimulatorTransport', () {
    test('connects, joins ghosts, then emits in-bounds cursor moves', () async {
      final t = SimulatorTransport(
        ghostCount: 2,
        bounds: const Rect.fromLTWH(0, 0, 100, 100),
        period: const Duration(milliseconds: 10),
        seed: 42,
      );
      // Subscribe BEFORE connecting so we catch the PresenceJoin events the
      // transport emits during connect (a broadcast stream drops unlistened
      // events) — the same ordering the bus uses.
      final seen = <SyncEvent>[];
      final sub = t.events.listen(seen.add);
      await t.connect();
      expect(t.state, ConnectionState.connected);

      // Drain events for a few periods; expect joins then moves, all in bounds.
      await Future<void>.delayed(const Duration(milliseconds: 45));
      await sub.cancel();
      await t.dispose();

      expect(seen.whereType<PresenceJoin>().length, 2);
      final moves = seen.whereType<CursorMove>().toList();
      expect(moves, isNotEmpty);
      for (final m in moves) {
        expect(m.x, inInclusiveRange(0, 100));
        expect(m.y, inInclusiveRange(0, 100));
      }
    });

    test('dispose lands in offline', () async {
      final t = SimulatorTransport(ghostCount: 1, seed: 1);
      await t.connect();
      await t.dispose();
      expect(t.state, ConnectionState.offline);
    });
  });

  group('SSE codec', () {
    test('round-trips a cursor move', () {
      const e = CursorMove(userId: 'a', x: 12.5, y: 34.5, seq: 7);
      final f = encodeEvent(e);
      expect(f.event, 'cursor');
      final back = decodeEvent(f.event, f.data);
      expect(back, equals(e));
    });

    test('round-trips a node select with null', () {
      const e = NodeSelect(userId: 'a', nodeId: null, seq: 3);
      final back = decodeEvent(encodeEvent(e).event, encodeEvent(e).data);
      expect(back, equals(e));
    });

    test('decode returns null for garbage', () {
      expect(decodeEvent('cursor', '{not json}'), isNull);
      expect(decodeEvent('unknown_type', '{"userId":"a"}'), isNull);
    });
  });

  group('RealtimeBus', () {
    test('folds a join into the public roster', () async {
      final t = SimulatorTransport(ghostCount: 1, seed: 7);
      final bus = RealtimeBus(
          transport: t, localUserId: 'me', localName: 'me');
      await bus.start();
      // Wait for the join to propagate (the notifier updates asynchronously).
      final ok = await _pumpUntil(
        () => bus.presences.value.containsKey('ghost-0'),
        timeout: const Duration(seconds: 2),
      );
      expect(ok, isTrue);
      expect(bus.connection.value, ConnectionState.connected);
      await bus.dispose();
    });
  });
}

/// Polls [cond] every 10ms until it returns true or [timeout] elapses. Lets
/// async notifier updates land without a real clock tick.
Future<bool> _pumpUntil(bool Function() cond,
    {Duration timeout = const Duration(seconds: 2)}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (cond()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return cond();
}
