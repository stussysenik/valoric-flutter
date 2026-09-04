// The semantic projection — the generated app's content tree made real.
//
// The emitter renders bare Flutter widgets (InkWell, raw Text) with no Semantics,
// so the a11y/content tree is empty and nothing is meaningfully navigable. This
// file is the fix: a pure, immutable projection of App + Rt into a navigable
// [SemanticNode] tree, exhaustive over the 9 NodeKind (closed algebra — adding a
// kind breaks this file at compile time, so the projection can never silently
// drop a node).
//
// Two consumers read it:
//   * the emitter wraps each node in a real Semantics widget (a11y tree becomes real)
//   * the semantic inspector renders it as a clickable, inspectable outline
//
// Same role Eval.fold and LayoutTree play: a projection the rest of the app reads.
// Faithful to "no object holds hidden state" — this is data, not a service.

import '../eval/eval.dart';
import '../ir/ir.dart';

/// What a node means to a reader (human or machine). The IR's `Role` algebra
/// (`rHead/rSub/rNav/rItem/…`) exists but was never projected; this is where it
/// lands. Mapped to the platform's accessibility roles so the Semantics widget and
/// the spoken/content tree agree.
enum SemanticRole {
  heading,
  subheading,
  button,
  link,
  text,
  image,
  input,
  listItem,
  navigation,
  region,
  toolbar,
  value,
  none,
}

/// One node's semantics: what it is, what it says, its live value, the actions it
/// can fire, and its children. Immutable; rebuilt from `Rt` on every step.
class SemanticNode {
  final String id;
  final SemanticRole role;
  final String? label;
  final String? value;
  final bool interactive;
  final List<SemanticTransition> transitions;
  final List<SemanticNode> children;

  const SemanticNode({
    required this.id,
    required this.role,
    this.label,
    this.value,
    this.interactive = false,
    this.transitions = const [],
    this.children = const [],
  });

  /// A leaf with no children — the common shape, stated once.
  SemanticNode.leaf({
    required this.id,
    required this.role,
    this.label,
    this.value,
    this.interactive = false,
    this.transitions = const [],
  }) : children = const [];

  bool get isNavigable => role == SemanticRole.button || role == SemanticRole.link;

  /// A short role tag for the inspector ("btn", "inp", …).
  String get roleTag => switch (role) {
        SemanticRole.heading => 'h',
        SemanticRole.subheading => 'h2',
        SemanticRole.button => 'btn',
        SemanticRole.link => 'a',
        SemanticRole.text => 'p',
        SemanticRole.image => 'img',
        SemanticRole.input => 'inp',
        SemanticRole.listItem => 'li',
        SemanticRole.navigation => 'nav',
        SemanticRole.region => 'sec',
        SemanticRole.toolbar => 'tbar',
        SemanticRole.value => 'val',
        SemanticRole.none => '·',
      };
}

/// An action a node can fire — the "event" in state-machine terms. `targetScreen`
/// names the screen an `ASet` navigates to (or null when the action only mutates
/// state). The inspector surfaces these as clickable transitions.
class SemanticTransition {
  final String label;
  final ActionData action;
  final String? targetScreen;

  const SemanticTransition({
    required this.label,
    required this.action,
    this.targetScreen,
  });

  bool get navigates => targetScreen != null;
}

/// The whole semantic tree, rooted at the app root. Built by [SemanticTree.of].
class SemanticTree {
  final SemanticNode root;

  /// Flat id → node, so the emitter can look a node up in O(1) during its walk.
  final Map<String, SemanticNode> _index;

  SemanticTree(this.root) : _index = _indexOf(root);

  /// Projects `rt` into a navigable semantic tree. Pure: same `rt` → same tree.
  static SemanticTree of(Rt rt) {
    final cells = screenAtCells(rt.app);
    return SemanticTree(build(rt, rt.app.root.id, rt.app.root.k,
        rt.app.root.role, cells));
  }

  /// The node with [id], or null. Used by the emitter to attach Semantics.
  SemanticNode? nodeById(String id) => _index[id];

  static Map<String, SemanticNode> _indexOf(SemanticNode n) {
    final out = <String, SemanticNode>{n.id: n};
    for (final c in n.children) {
      out.addAll(_indexOf(c));
    }
    return out;
  }

  /// The role a kind plays, refined by the IR `Role` — exposed so the emitter
  /// derives a fallback role for nodes not in the tree (e.g. repeated rows).
  static SemanticRole roleFor(NodeKind k, Role role) => _roleFor(k, role);

  /// Every cell that an NScreen reads for its current screen — the cells an
  /// `ASet` can navigate by writing a screen id into.
  static Set<String> screenAtCells(App app) {
    final out = <String>{};
    void walk(NodeKind k) => switch (k) {
          NScreen(at: final at, kids: final kids) => {
              out.add(at),
              for (final c in kids) walk(c.k),
            },
          NStack(kids: final kids) ||
          NEach(kids: final kids) ||
          NGrid(kids: final kids) ||
          NIf(kids: final kids) =>
            {for (final c in kids) walk(c.k)},
          NText() || NButton() || NInput() || NImg() || NPath() => {},
        };
    walk(app.root.k);
    return out;
  }

  static SemanticNode build(
      Rt rt, String id, NodeKind k, Role role, Set<String> screenAtCells) {
    final r = _roleFor(k, role);
    switch (k) {
      case NStack(kids: final kids) || NIf(kids: final kids):
        return SemanticNode(
          id: id,
          role: r,
          children: _children(rt, kids, screenAtCells),
        );
      case NText(content: final c):
        final live = rt.slots[Eval.seat(id, Slot.sText)] ?? c;
        return SemanticNode.leaf(
          id: id,
          role: r,
          label: live.isEmpty ? null : live,
        );
      case NButton(label: final l, act: final act):
        return SemanticNode.leaf(
          id: id,
          role: r, // Role refines the base (rNav→navigation, rItem→listItem, …)
          label: l,
          interactive: true,
          transitions: [_transition(l, act, screenAtCells)],
        );
      case NInput(cell: final cell, placeholder: final p):
        final v = rt.cells[cell];
        return SemanticNode.leaf(
          id: id,
          role: SemanticRole.input,
          label: p,
          value: v is VStr ? v.value : null,
          interactive: true,
        );
      case NEach(kids: final kids):
        return SemanticNode(
          id: id,
          role: r,
          children: _children(rt, kids, screenAtCells),
        );
      case NImg(src: _, alt: final a):
        return SemanticNode.leaf(
          id: id,
          role: SemanticRole.image,
          label: a.isEmpty ? null : a,
        );
      case NGrid(kids: final kids):
        return SemanticNode(
          id: id,
          role: r,
          children: _children(rt, kids, screenAtCells),
        );
      case NScreen(at: _, kids: final kids):
        return SemanticNode(
          id: id,
          role: SemanticRole.region,
          children: _children(rt, kids, screenAtCells),
        );
      case NPath():
        return SemanticNode.leaf(
          id: id,
          role: SemanticRole.image,
          label: 'vector path',
        );
    }
  }

  static List<SemanticNode> _children(
      Rt rt, List<ChildEntry> kids, Set<String> screenAtCells) =>
      [for (final e in kids) build(rt, e.id, e.k, e.role, screenAtCells)];

  /// The role a kind plays, refined by the IR `Role`. `rNone` falls back to the
  /// kind's base role; any other role overrides it.
  static SemanticRole _roleFor(NodeKind k, Role role) {
    final base = switch (k) {
      NStack() => SemanticRole.none,
      NText() => SemanticRole.text,
      NButton() => SemanticRole.button,
      NInput() => SemanticRole.input,
      NEach() => SemanticRole.none,
      NImg() => SemanticRole.image,
      NGrid() => SemanticRole.none,
      NScreen() => SemanticRole.region,
      NPath() => SemanticRole.image,
      NIf() => SemanticRole.none,
    };
    return switch (role) {
      Role.rHead => SemanticRole.heading,
      Role.rSub => SemanticRole.subheading,
      Role.rBody => SemanticRole.text,
      Role.rNote => SemanticRole.text,
      Role.rNav => SemanticRole.navigation,
      Role.rItem => SemanticRole.listItem,
      Role.rMedia => SemanticRole.image,
      Role.rVal => SemanticRole.value,
      Role.rNone => base,
    };
  }

  /// One action → one transition. An `ASet` into a screen's `at` cell is a
  /// navigation (its target screen is known); everything else is a state mutation.
  static SemanticTransition _transition(
      String label, ActionData act, Set<String> screenAtCells) {
    final target = switch (act) {
      ASet(cell: final cell, to: final to) =>
        screenAtCells.contains(cell) && to is VStr ? to.value : null,
      AToggle() || AIncr() || AAppend() || ADrop() || APatch() || AMove() => null,
      ARetry(inner: final inner) =>
          _transition(label, inner, screenAtCells).targetScreen,
    };
    return SemanticTransition(
      label: label,
      action: act,
      targetScreen: target,
    );
  }
}
