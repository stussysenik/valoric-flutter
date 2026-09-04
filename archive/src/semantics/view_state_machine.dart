// The view state machine — the implicit screen-routing machine made explicit.
//
// Navigation in the generated app is implicit: NScreen(at, kids) reads a TStr cell
// to pick its child, and a button's ActionData does ASet(atCell, VStr(screenId)) to
// navigate. The machine is buried in the IR + evaluator. This file makes it
// explicit and inspectable — an XState-style state machine that the semantic
// inspector visualizes and drives.
//
// States are screens (NScreen kids); events are button actions; transitions are
// the actions that write a screen id into that screen's `at` cell. Pure data +
// pure functions — no widget, no setState, fully unit-testable.

import '../eval/eval.dart';
import '../ir/ir.dart';
import 'semantic_tree.dart';

/// One screen = one state. `label` is the human name (first text, else the id);
/// `root` is that screen's semantic subtree.
class ScreenState {
  final String id;
  final String label;
  final SemanticNode root;
  final List<Transition> transitions;

  const ScreenState({
    required this.id,
    required this.label,
    required this.root,
    required this.transitions,
  });
}

/// An outgoing transition — an event the state can fire. `target` names the
/// destination screen (or null for a non-navigating state mutation).
class Transition {
  final String label;
  final ActionData action;
  final String? target;

  const Transition({
    required this.label,
    required this.action,
    this.target,
  });

  bool get navigates => target != null;
}

/// The explicit machine, derived from `Rt`. Immutable; re-derived on every step.
class ViewStateMachine {
  final List<ScreenState> states;
  final String? current;

  /// Cells an NScreen reads for its current screen — the only cells an `ASet`
  /// can navigate by writing a screen id into.
  final Set<String> _screenAtCells;

  ViewStateMachine({
    required this.states,
    this.current,
    Set<String> screenAtCells = const {},
  }) : _screenAtCells = screenAtCells;

  /// Builds the machine from a live runtime. Enumerates every NScreen kid as a
  /// state, reads the live `at` cell for `current`, and derives each state's
  /// outgoing transitions from its buttons.
  static ViewStateMachine from(Rt rt) {
    final screenAtCells = SemanticTree.screenAtCells(rt.app);
    final states = <ScreenState>[];
    String? current;

    void collect(NodeKind k, String id) {
      switch (k) {
        case NScreen(at: final at, kids: final kids):
          final here = rt.cells[at];
          final active = here is VStr ? here.value : null;
          final sorted = [...kids]..sort((a, b) => a.pos.compareTo(b.pos));
          for (final kid in sorted) {
            if (active != null && kid.id == active) current = kid.id;
            states.add(_stateFor(rt, kid, screenAtCells));
          }
          for (final kid in sorted) {
            collect(kid.k, kid.id);
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            collect(c.k, c.id);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    collect(rt.app.root.k, rt.app.root.id);
    return ViewStateMachine(
      states: states,
      current: current,
      screenAtCells: screenAtCells,
    );
  }

  static ScreenState _stateFor(
      Rt rt, ChildEntry kid, Set<String> screenAtCells) {
    final root = SemanticTree.build(rt, kid.id, kid.k, kid.role, screenAtCells);
    final label = Ir.firstText(kid.k) ?? kid.id;
    final transitions = _transitionsUnder(root);
    return ScreenState(
      id: kid.id,
      label: label,
      root: root,
      transitions: transitions,
    );
  }

  /// All navigable transitions anywhere under a node — the events this state can
  /// fire. Walks the semantic tree collecting button transitions.
  static List<Transition> _transitionsUnder(SemanticNode node) {
    final out = <Transition>[];
    void walk(SemanticNode n) {
      for (final t in n.transitions) {
        out.add(Transition(label: t.label, action: t.action, target: t.targetScreen));
      }
      for (final c in n.children) {
        walk(c);
      }
    }

    walk(node);
    return out;
  }

  /// The state matching [id], or null.
  ScreenState? state(String id) {
    for (final s in states) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Where [action] navigates from the current state — the target screen id, or
  /// null if the action is not a navigation. This is the single transition rule:
  /// an `ASet` into a screen's `at` cell names the destination.
  String? targetFor(ActionData action) => switch (action) {
        ASet(cell: final cell, to: final to) =>
          _screenAtCells.contains(cell) && to is VStr ? to.value : null,
        AToggle() || AIncr() || AAppend() || ADrop() || APatch() || AMove() => null,
        ARetry(inner: final inner) => targetFor(inner),
      };

  /// The current state's outgoing transitions — the events available right now.
  List<Transition> get available {
    final c = current;
    if (c == null) return const [];
    final s = state(c);
    return s?.transitions ?? const [];
  }
}
