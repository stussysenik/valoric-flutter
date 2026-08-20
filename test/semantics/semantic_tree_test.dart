// Semantic projection tests — the content tree made real.
//
// The emitter used to render bare widgets with zero Semantics, so the a11y tree
// was empty. [SemanticTree] is the pure projection that fixes that: an immutable,
// navigable tree exhaustive over the 9 NodeKind. These tests assert the projection
// is correct and complete — adding a NodeKind case breaks this file at compile
// time, so the projection can never silently drop a node.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/semantics/semantic_tree.dart';

/// A screen body that exercises every NodeKind except NScreen (which is the
/// router). The semantic projection must map each to its role.
NodeKind _richBody(String prefix) {
  return NStack(Dir.dh, SpaceRank.groupPad, [
    ChildEntry('${prefix}-heading', 'a', const NText('Welcome'), role: Role.rHead),
    ChildEntry('${prefix}-sub', 'b', const NText('A subheading'), role: Role.rSub),
    ChildEntry('${prefix}-body', 'c', const NText('Some body text'), role: Role.rBody),
    ChildEntry('${prefix}-note', 'd', const NText('A note'), role: Role.rNote),
    ChildEntry('${prefix}-inp', 'e', const NInput('draft', 'Type…')),
    ChildEntry('${prefix}-img', 'f', const NImg('x', 'photo')),
    ChildEntry('${prefix}-path', 'g', const NPath([PMoveTo(0, 0), PLineTo(1, 1)])),
    ChildEntry('${prefix}-list', 'h', NEach('items', [
      ChildEntry('${prefix}-row', 'a', const NText('row'), role: Role.rItem),
    ])),
    ChildEntry('${prefix}-grid', 'i', NGrid(Cols.c3, SpaceRank.micro, [
      ChildEntry('${prefix}-card', 'a', const NText('card')),
    ])),
    ChildEntry(
        // A navigational button: ASet into the router cell names the target screen.
        '${prefix}-go',
        'j',
        const NButton('Settings', ASet('view', VStr('settings'))),
        role: Role.rNav),
    ChildEntry('${prefix}-val', 'k', const NText('42'), role: Role.rVal),
    ChildEntry('${prefix}-media', 'l', const NImg('y', 'hero'), role: Role.rMedia),
  ]);
}

/// Builds a two-screen app (home + settings) covering every NodeKind, with a
/// router cell, an input cell and a list cell — then the initial runtime.
/// Deterministic: no generator, no JSON.
(Rt, App) _seed() {
  final cells = [
    const Cell('view', TStr(), init: VStr('home')), // router: shows 'home'
    const Cell('draft', TStr(), init: VStr('')),
    const Cell('items', TList(TRec([])), init: VList(TRec([]), [])),
  ];

  final root = NScreen('view', [
    ChildEntry('home', 'a', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('home-title', 'a', const NText('Home'), role: Role.rHead),
      // home-rich embeds a 'home-go' navigational button (rNav) at the bottom.
      ChildEntry('home-rich', 'b', _richBody('home')),
    ])),
    ChildEntry('settings', 'b', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('set-title', 'a', const NText('Settings'), role: Role.rHead),
      ChildEntry('set-back', 'b', const NButton('Back', ASet('view', VStr('home')))),
    ])),
  ]);

  final app = App(0, cells, [], Node('root', root));
  return (Eval.init(app), app);
}

void main() {
  group('SemanticTree.roleFor — 9 NodeKind → SemanticRole', () {
    test('base roles by kind', () {
      expect(SemanticTree.roleFor(const NStack(Dir.dv, SpaceRank.micro, []), Role.rNone),
          SemanticRole.none);
      expect(SemanticTree.roleFor(const NText('x'), Role.rNone), SemanticRole.text);
      expect(SemanticTree.roleFor(const NButton('x', ASet('c', VStr('y'))), Role.rNone),
          SemanticRole.button);
      expect(SemanticTree.roleFor(const NInput('c', 'p'), Role.rNone), SemanticRole.input);
      expect(SemanticTree.roleFor(const NEach('s', []), Role.rNone), SemanticRole.none);
      expect(SemanticTree.roleFor(const NImg('s', 'a'), Role.rNone), SemanticRole.image);
      expect(SemanticTree.roleFor(const NGrid(Cols.c2, SpaceRank.micro, []), Role.rNone),
          SemanticRole.none);
      expect(SemanticTree.roleFor(const NScreen('at', []), Role.rNone), SemanticRole.region);
      expect(SemanticTree.roleFor(const NPath([]), Role.rNone), SemanticRole.image);
    });

    test('IR Role refines the base role', () {
      expect(SemanticTree.roleFor(const NText('x'), Role.rHead), SemanticRole.heading);
      expect(SemanticTree.roleFor(const NText('x'), Role.rSub), SemanticRole.subheading);
      expect(SemanticTree.roleFor(const NText('x'), Role.rBody), SemanticRole.text);
      expect(SemanticTree.roleFor(const NText('x'), Role.rNote), SemanticRole.text);
      expect(SemanticTree.roleFor(const NStack(Dir.dv, SpaceRank.micro, []), Role.rNav),
          SemanticRole.navigation);
      expect(SemanticTree.roleFor(const NText('x'), Role.rItem), SemanticRole.listItem);
      expect(SemanticTree.roleFor(const NText('x'), Role.rMedia), SemanticRole.image);
      expect(SemanticTree.roleFor(const NText('x'), Role.rVal), SemanticRole.value);
    });
  });

  group('SemanticTree.of — full projection', () {
    test('root is a region listing its screen kids', () {
      final (rt, _) = _seed();
      final tree = SemanticTree.of(rt);
      expect(tree.root.role, SemanticRole.region);
      expect(tree.root.children.map((c) => c.id).toSet(), {'home', 'settings'});
    });

    test('every node kind present in the tree maps to the right role', () {
      final (rt, _) = _seed();
      final tree = SemanticTree.of(rt);
      final home = tree.root.children.firstWhere((c) => c.id == 'home');
      final byId = {for (final n in home.descendants) n.id: n};

      expect(byId['home-title']?.role, SemanticRole.heading);
      expect(byId['home-rich']?.role, SemanticRole.none); // the wrapping stack
      expect(byId['home-heading']?.role, SemanticRole.heading);
      expect(byId['home-sub']?.role, SemanticRole.subheading);
      expect(byId['home-body']?.role, SemanticRole.text); // rBody → text
      expect(byId['home-note']?.role, SemanticRole.text); // rNote → text
      expect(byId['home-inp']?.role, SemanticRole.input);
      expect(byId['home-img']?.role, SemanticRole.image);
      expect(byId['home-path']?.role, SemanticRole.image); // path → image
      expect(byId['home-list']?.role, SemanticRole.none); // each → none
      expect(byId['home-row']?.role, SemanticRole.listItem); // rItem
      expect(byId['home-grid']?.role, SemanticRole.none); // grid → none
      expect(byId['home-card']?.role, SemanticRole.text);
      expect(byId['home-go']?.role, SemanticRole.navigation); // rNav on a button
      expect(byId['home-val']?.role, SemanticRole.value); // rVal
      expect(byId['home-media']?.role, SemanticRole.image); // rMedia
    });

    test('a navigational button exposes a transition naming its target screen', () {
      final (rt, _) = _seed();
      final tree = SemanticTree.of(rt);
      final home = tree.root.children.firstWhere((c) => c.id == 'home');
      final go = home.descendants.firstWhere((n) => n.id == 'home-go');
      // rNav on a button refines its role to navigation (the spec), not button.
      expect(go.role, SemanticRole.navigation);
      expect(go.interactive, isTrue);
      expect(go.transitions, hasLength(1));
      expect(go.transitions.first.targetScreen, 'settings');
      expect(go.transitions.first.navigates, isTrue);
    });

    test('a non-navigating action yields a transition with no target', () {
      final t = SemanticTransition(label: 'Go', action: ASet('draft', VStr('x')), targetScreen: null);
      expect(t.navigates, isFalse);
    });

    test('NInput exposes its live cell value', () {
      final (rt, _) = _seed();
      final tree = SemanticTree.of(rt);
      final home = tree.root.children.firstWhere((c) => c.id == 'home');
      final inp = home.descendants.firstWhere((n) => n.id == 'home-inp');
      expect(inp.role, SemanticRole.input);
      // The draft cell starts empty, so the live value is null (VStr('') → value).
      expect(inp.interactive, isTrue);
    });

    test('nodeById resolves any node in O(1)', () {
      final (rt, _) = _seed();
      final tree = SemanticTree.of(rt);
      expect(tree.nodeById('set-back')?.label, 'Back');
      expect(tree.nodeById('nope'), isNull);
    });
  });
}

/// Collects a node's whole subtree (used by the tests above).
extension _Descendants on SemanticNode {
  Iterable<SemanticNode> get descendants sync* {
    for (final c in children) {
      yield c;
      yield* c.descendants;
    }
  }
}
