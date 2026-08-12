// Immutable state history, time-travel engine, and data-first interaction
// ledger for Valoric Rt snapshots.
//
// In Smalltalk and pure functional state systems (Elm/Clojure), state snapshots
// are immutable data structures. Moving forward in time appends a snapshot to
// the ledger; moving backward restores an earlier snapshot without mutating
// past states.
//
// DATA-FIRST LEDGER — every interaction is a structured, kept record. The ledger
// only grows (infinite history): acting from a past step branches a new timeline
// instead of discarding the future, so no interaction is ever lost. Events carry
// their payload (the prompt, the pressed button + label, the edited input text,
// the teleport target) so the whole history is a queryable dataset, not just a
// list of undo states.

import 'eval.dart';

/// The structured cause of one ledger step. Stored beside every immutable
/// snapshot so the history is a dataset: the prompt that generated an app, the
/// button that was pressed, the text that was typed, the screen teleported to.
/// A step without a richer cause is just `DevInitial`.
sealed class DevEvent {
  const DevEvent();
}

class DevInitial extends DevEvent {
  const DevInitial();
}

class DevGenerated extends DevEvent {
  final String prompt;
  const DevGenerated(this.prompt);
}

class DevPressed extends DevEvent {
  final String nodeId;
  final String label;
  const DevPressed(this.nodeId, this.label);
}

class DevEdited extends DevEvent {
  final String nodeId;
  final String text;
  const DevEdited(this.nodeId, this.text);
}

class DevTeleported extends DevEvent {
  final String viewId;
  const DevTeleported(this.viewId);
}

/// A record of a state transition in the runtime ledger.
class HistoryStep {
  final String label;
  final DateTime timestamp;
  final Rt rt;
  final DevEvent event;

  /// The step this one branched from. `null` for the initial step. Acting from
  /// a past step branches: parentIndex preserves the tree so the future that
  /// was "ahead" is never lost — history is append-only.
  final int? parentIndex;

  const HistoryStep({
    required this.label,
    required this.timestamp,
    required this.rt,
    this.event = const DevInitial(),
    this.parentIndex,
  });
}

/// Holds the timeline of immutable [Rt] states for time-travel debugging and
/// the data-first interaction ledger.
///
/// History is append-only: [push] never discards the future. Acting from a past
/// step branches a new timeline whose [HistoryStep.parentIndex] points back at
/// the fork, so the ledger only ever grows — infinite history by default.
class RtHistory {
  final List<HistoryStep> steps;
  final int currentIndex;

  const RtHistory({
    required this.steps,
    required this.currentIndex,
  });

  factory RtHistory.initial(Rt initialRt) {
    return RtHistory(
      steps: [
        HistoryStep(
          label: 'Initial State',
          timestamp: DateTime.now(),
          rt: initialRt,
          event: const DevInitial(),
          parentIndex: null,
        ),
      ],
      currentIndex: 0,
    );
  }

  Rt get current => steps[currentIndex].rt;
  DevEvent get currentEvent => steps[currentIndex].event;
  bool get canUndo => currentIndex > 0;
  bool get canRedo => currentIndex < steps.length - 1;

  /// Append a new snapshot. Never truncates — the future the cursor had left
  /// behind stays in the ledger (reachable via parentIndex walks), so nothing
  /// is ever lost. The new step's parent is the step the cursor was on, which
  /// makes branching explicit.
  RtHistory push(String label, Rt nextRt, {DevEvent event = const DevInitial()}) {
    final newStep = HistoryStep(
      label: label,
      timestamp: DateTime.now(),
      rt: nextRt,
      event: event,
      parentIndex: currentIndex,
    );
    return RtHistory(
      steps: [...steps, newStep],
      currentIndex: steps.length,
    );
  }

  RtHistory undo() {
    if (!canUndo) return this;
    return RtHistory(
      steps: steps,
      currentIndex: currentIndex - 1,
    );
  }

  RtHistory redo() {
    if (!canRedo) return this;
    return RtHistory(
      steps: steps,
      currentIndex: currentIndex + 1,
    );
  }

  /// Teleport to any point in the ledger. Because history never truncates, any
  /// past or formerly-"future" step is reachable — outcome-based navigation
  /// across the whole interaction dataset.
  RtHistory jumpTo(int index) {
    if (index < 0 || index >= steps.length) return this;
    return RtHistory(
      steps: steps,
      currentIndex: index,
    );
  }
}
