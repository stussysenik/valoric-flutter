// The realtime sync algebra — a closed, event-sourced protocol the builder
// uses to stay in lockstep across collaborators.
//
// Everything that moves over the wire is a [SyncEvent]. The set is closed: a
// switch over it is exhaustive, so the protocol can never silently gain an
// unhandled message. [RealtimeBus] folds this stream into presence + document
// state the same way `Eval` folds a ledger: `presences = fold(events)`.
//
// The wire format is transport-specific (SSE frames, WebSocket messages);
// this file is the language-agnostic core. Events are immutable values.

/// A clocked, causally-ordered sync event. Every event carries a [seq] (a
/// per-sender monotonic counter) so a transport can detect gaps and a bus can
/// discard out-of-order replay. Every event also carries the [userId] of the
/// actor who produced it — declares on the sealed base so a merged switch case
/// (e.g. `CursorMove() || NodeSelect()`) can read it without casting.
sealed class SyncEvent {
  const SyncEvent();

  /// The id of the collaborator who produced this event.
  String get userId;
}

/// A collaborator joined the session. The bus adds them to the roster.
final class PresenceJoin extends SyncEvent {
  @override
  final String userId;
  final String name;
  final int color; // 0xAARRGGBB
  final int seq;
  const PresenceJoin({
    required this.userId,
    required this.name,
    required this.color,
    required this.seq,
  });

  @override
  bool operator ==(Object other) =>
      other is PresenceJoin &&
      other.userId == userId &&
      other.name == name &&
      other.color == color &&
      other.seq == seq;

  @override
  int get hashCode => Object.hash(userId, name, color, seq);
}

/// A collaborator left (or timed out). The bus removes them.
final class PresenceLeave extends SyncEvent {
  @override
  final String userId;
  final int seq;
  const PresenceLeave({required this.userId, required this.seq});

  @override
  bool operator ==(Object other) =>
      other is PresenceLeave && other.userId == userId && other.seq == seq;

  @override
  int get hashCode => Object.hash(userId, seq);
}

/// A collaborator's cursor moved to world-space (x, y) on the shared canvas.
/// World-space, not screen-space, so it survives pan/zoom on every client.
final class CursorMove extends SyncEvent {
  @override
  final String userId;
  final double x;
  final double y;
  final int seq;
  const CursorMove({
    required this.userId,
    required this.x,
    required this.y,
    required this.seq,
  });

  @override
  bool operator ==(Object other) =>
      other is CursorMove &&
      other.userId == userId &&
      other.x == x &&
      other.y == y &&
      other.seq == seq;

  @override
  int get hashCode => Object.hash(userId, x, y, seq);
}

/// A collaborator selected (or deselected) a node. [nodeId] null = cleared.
final class NodeSelect extends SyncEvent {
  @override
  final String userId;
  final String? nodeId;
  final int seq;
  const NodeSelect({required this.userId, required this.nodeId, required this.seq});

  @override
  bool operator ==(Object other) =>
      other is NodeSelect &&
      other.userId == userId &&
      other.nodeId == nodeId &&
      other.seq == seq;

  @override
  int get hashCode => Object.hash(userId, nodeId, seq);
}

/// A heartbeat — the periodic keepalive that proves a peer is still alive and
/// carries the sender's latest seq so others can measure the gap.
final class Heartbeat extends SyncEvent {
  @override
  final String userId;
  final int seq;
  const Heartbeat({required this.userId, required this.seq});

  @override
  bool operator ==(Object other) =>
      other is Heartbeat && other.userId == userId && other.seq == seq;

  @override
  int get hashCode => Object.hash(userId, seq);
}

/// Human-readable label for logging + the connection HUD. Pulls the meaningful
/// payload out of each case — the same role [_labelFor] plays for [DevEvent].
String describeEvent(SyncEvent e) => switch (e) {
      PresenceJoin(:final name, :final userId) => '$name joined ($userId)',
      PresenceLeave(:final userId) => '$userId left',
      CursorMove(:final userId) => '$userId moved',
      NodeSelect(:final userId, :final nodeId) =>
        nodeId == null ? '$userId deselected' : '$userId selected $nodeId',
      Heartbeat() => 'heartbeat',
    };
