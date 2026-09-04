// A collaborator's live presence on the shared canvas — an immutable value.
//
// [RealtimeBus] holds a `Map<String, Presence>` and folds every [SyncEvent]
// into it (`presences = fold(events)`), exactly the way the kernel folds a
// ledger. Presence is pure data: the canvas painter reads it, the bus writes
// new copies, nothing mutates in place.

import 'package:flutter/material.dart';

import 'sync_event.dart';

/// One collaborator's live state. World-space [cursor] is where their pointer
/// is on the shared canvas; [selectedNodeId] is the node they have highlighted
/// (null if none). [lastSeen] is the local clock their last event arrived on —
/// the bus evicts presences that go stale.
class Presence {
  final String userId;
  final String name;
  final Color color;
  final Offset? cursor;
  final String? selectedNodeId;
  final DateTime lastSeen;

  const Presence({
    required this.userId,
    required this.name,
    required this.color,
    this.cursor,
    this.selectedNodeId,
    required this.lastSeen,
  });

  /// Fold one event into this presence, returning a copy. Returns `this`
  /// unchanged for events that don't concern this user — the bus calls it for
  /// every presence on every event, so the no-op path must be allocation-free.
  ///
  /// Builds the new [Presence] directly (not via [copyWith]) so a `null`
  /// [NodeSelect.nodeId] clears the selection instead of being read as
  /// "leave unchanged".
  Presence apply(SyncEvent event) {
    if (event is CursorMove && event.userId == userId) {
      return Presence(
        userId: userId,
        name: name,
        color: color,
        cursor: Offset(event.x, event.y),
        selectedNodeId: selectedNodeId,
        lastSeen: DateTime.now(),
      );
    }
    if (event is NodeSelect && event.userId == userId) {
      return Presence(
        userId: userId,
        name: name,
        color: color,
        cursor: cursor,
        selectedNodeId: event.nodeId,
        lastSeen: DateTime.now(),
      );
    }
    if (event is Heartbeat && event.userId == userId) {
      return Presence(
        userId: userId,
        name: name,
        color: color,
        cursor: cursor,
        selectedNodeId: selectedNodeId,
        lastSeen: DateTime.now(),
      );
    }
    return this;
  }

  @override
  bool operator ==(Object other) =>
      other is Presence &&
      other.userId == userId &&
      other.name == name &&
      other.color == color &&
      other.cursor == cursor &&
      other.selectedNodeId == selectedNodeId;

  @override
  int get hashCode => Object.hash(userId, name, color, cursor, selectedNodeId);
}

/// Builds the initial presence for a freshly-joined collaborator.
Presence joinPresence(PresenceJoin e, DateTime now) => Presence(
      userId: e.userId,
      name: e.name,
      color: Color(e.color),
      lastSeen: now,
    );
