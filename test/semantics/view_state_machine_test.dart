// View state machine tests — the implicit routing machine made explicit.
//
// Navigation in the generated app is implicit: NScreen(at, kids) reads a TStr cell
// to pick its child, and a button does ASet(atCell, VStr(screenId)) to navigate.
// [ViewStateMachine] makes that machine explicit and inspectable — an XState-style
// state machine the semantic inspector visualizes and drives. These tests assert
// it derives the right states, current screen, available events and transitions.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/semantics/view_state_machine.dart';

/// A two-screen app: home shows a "Go to settings" button (ASet view 'settings');
/// settings shows a "Back" button (ASet view 'home'). The router cell 'view' starts
/// at 'home'. Deterministic: no generator, no JSON.
(Rt, App) _seed({String start = 'home'}) {
  final cells = [
    Cell('view', TStr(), init: VStr(start)),
  ];

  final root = NScreen('view', [
    ChildEntry('home', 'a', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('home-title', 'a', const NText('Home'), role: Role.rHead),
      ChildEntry('home-go', 'b', const NButton('Settings', ASet('view', VStr('settings')))),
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
  group('ViewStateMachine.from', () {
    test('enumerates every screen as a state', () {
      final (rt, _) = _seed();
      final machine = ViewStateMachine.from(rt);
      expect(machine.states.map((s) => s.id).toList(), ['home', 'settings']);
    });

    test('current follows the router cell', () {
      final (rt, _) = _seed(start: 'home');
      expect(ViewStateMachine.from(rt).current, 'home');

      final (rt2, _) = _seed(start: 'settings');
      expect(ViewStateMachine.from(rt2).current, 'settings');
    });

    test('each state carries its semantic subtree + outgoing transitions', () {
      final (rt, _) = _seed();
      final machine = ViewStateMachine.from(rt);
      final home = machine.state('home')!;
      final settings = machine.state('settings')!;

      expect(home.label, 'Home'); // first text
      expect(settings.label, 'Settings');

      // Home has one button → one navigable transition.
      expect(home.transitions, hasLength(1));
      expect(home.transitions.first.label, 'Settings');
      expect(home.transitions.first.navigates, isTrue);

      expect(settings.transitions, hasLength(1));
      expect(settings.transitions.first.label, 'Back');
    });

    test('available lists the current screen\'s outgoing transitions', () {
      final (rt, _) = _seed(start: 'home');
      final machine = ViewStateMachine.from(rt);
      expect(machine.available.map((t) => t.label), ['Settings']);

      final (rt2, _) = _seed(start: 'settings');
      final machine2 = ViewStateMachine.from(rt2);
      expect(machine2.available.map((t) => t.label), ['Back']);
    });
  });

  group('ViewStateMachine.targetFor — the single transition rule', () {
    test('resolves a navigation action to its target screen', () {
      final (rt, _) = _seed();
      final machine = ViewStateMachine.from(rt);
      // The home screen's button fires ASet('view', VStr('settings')).
      expect(machine.targetFor(const ASet('view', VStr('settings'))), 'settings');
      expect(machine.targetFor(const ASet('view', VStr('home'))), 'home');
    });

    test('a non-navigating action returns null', () {
      final (rt, _) = _seed();
      final machine = ViewStateMachine.from(rt);
      expect(machine.targetFor(const ASet('draft', VStr('x'))), isNull); // not a router cell
      expect(machine.targetFor(const AToggle(Path('t', []))), isNull);
      expect(machine.targetFor(const AIncr('n')), isNull);
    });

    test('targeting a non-existent state returns null', () {
      final (rt, _) = _seed();
      final machine = ViewStateMachine.from(rt);
      expect(machine.state('nope'), isNull);
    });
  });
}
