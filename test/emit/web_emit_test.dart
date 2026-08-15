// Tests for the Web Emit target — verifies IR → HTML generation.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/emit/web_emit.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/scale/style.dart';

void main() {
  group('WebEmit', () {
    test('generates a complete HTML document from a simple app', () {
      final app = _simpleApp();
      final html = WebEmit.render(app);

      expect(html, contains('<!DOCTYPE html>'));
      expect(html, contains('<html lang="en">'));
      expect(html, contains('<head>'));
      expect(html, contains('<body>'));
      expect(html, contains('Hello Web'));
      expect(html, contains('Click me'));
      expect(html, contains('valoricPress'));
      expect(html, contains('valoricEdit'));
    });

    test('renders text nodes as paragraphs', () {
      final app = _simpleApp();
      final html = WebEmit.render(app);
      expect(html, contains('<p data-node='));
      expect(html, contains('Hello Web'));
    });

    test('renders buttons with click handlers', () {
      final app = _simpleApp();
      final html = WebEmit.render(app);
      expect(html, contains('<button'));
      expect(html, contains('onclick="valoricPress'));
      expect(html, contains('Click me'));
    });

    test('renders inputs with change handlers', () {
      final app = _simpleApp();
      final html = WebEmit.render(app);
      expect(html, contains('<input'));
      expect(html, contains('oninput="valoricEdit'));
    });

    test('renders style tokens as CSS custom properties', () {
      final app = _simpleApp();
      final html = WebEmit.render(app);
      expect(html, contains('--ink-soft'));
      expect(html, contains('--paper-mid'));
      expect(html, contains('--blue-mid'));
    });

    test('renders inline styles on styled nodes', () {
      final app = _simpleApp();
      final html = WebEmit.render(app);
      expect(html, contains('font-size:36px'));
      expect(html, contains('background-color:#5C7CFF'));
    });

    test('renders a list with items', () {
      final app = _listApp();
      final html = WebEmit.render(app);
      expect(html, contains('Item 1'));
      expect(html, contains('Item 2'));
      expect(html, contains('Item 3'));
    });

    test('renders a grid layout', () {
      final app = _gridApp();
      final html = WebEmit.render(app);
      expect(html, contains('display:grid'));
      expect(html, contains('grid-template-columns:repeat(3,1fr)'));
    });

    test('renders a multi-screen app with data-screen attributes', () {
      final app = _multiScreenApp();
      final html = WebEmit.render(app);
      expect(html, contains('data-screen='));
    });

    test('produces deterministic output for the same input', () {
      final app = _simpleApp();
      final html1 = WebEmit.render(app);
      final html2 = WebEmit.render(app);
      expect(html1, equals(html2));
    });
  });
}

App _simpleApp() {
  final cells = <Cell>[
    Cell('name', const TStr(), init: const VStr('World')),
  ];
  final edges = <EdgeData>[
    EdgeData(const SCell('name'), const FIdStr(), 'greeting', Slot.sText),
  ];
  final root = Node('root', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('heading', '01', NText('Hello Web'),
        style: const Style(step: TypeStep.Ts6, weight: Weight.WtBold)),
    ChildEntry('cta', '02', NButton('Click me', ASet('name', const VStr('Clicked'))),
        style: const Style(bg: PBlue(BlueTone.blueDeep), pad: Measure.MsComfy)),
    ChildEntry('field', '03', NInput('name', 'Type here'),
        style: const Style(pad: Measure.MsComfy)),
  ]));
  return Ir.app(0, cells, edges, root);
}

App _listApp() {
  final recTy = TRec([
    const Field('key', TStr()),
    const Field('title', TStr()),
  ]);
  final cells = <Cell>[
    Cell('items', TList(recTy), init: VList(recTy, [
      VRec({'key': const VStr('1'), 'title': const VStr('Item 1')}),
      VRec({'key': const VStr('2'), 'title': const VStr('Item 2')}),
      VRec({'key': const VStr('3'), 'title': const VStr('Item 3')}),
    ])),
  ];
  final edges = <EdgeData>[
    const EdgeData(SField('title'), FIdStr(), 'item-title', Slot.sText),
  ];
  final root = Node('root', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('list', '01', NEach('items', [
      ChildEntry('row', '01', NStack(Dir.dh, SpaceRank.within, [
        ChildEntry('item-title', '01', NText(''),
            style: const Style(weight: Weight.WtMedium)),
      ])),
    ])),
  ]));
  return Ir.app(0, cells, edges, root);
}

App _gridApp() {
  final cells = <Cell>[];
  final edges = <EdgeData>[];
  final root = Node('root', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('grid', '01', NGrid(Cols.c3, SpaceRank.groupPad, [
      ChildEntry('c1', '01', NText('Card 1')),
      ChildEntry('c2', '02', NText('Card 2')),
      ChildEntry('c3', '03', NText('Card 3')),
    ])),
  ]));
  return Ir.app(0, cells, edges, root);
}

App _multiScreenApp() {
  final cells = <Cell>[
    Cell('view', const TStr(), init: const VStr('home')),
  ];
  final edges = <EdgeData>[];
  final root = Node('root', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('nav', '01', NStack(Dir.dh, SpaceRank.within, [
      ChildEntry('tab-home', '01', NButton('Home', ASet('view', const VStr('home')))),
      ChildEntry('tab-settings', '02', NButton('Settings', ASet('view', const VStr('settings')))),
    ])),
    ChildEntry('body', '02', NScreen('view', [
      ChildEntry('home', '01', NStack(Dir.dv, SpaceRank.between, [
        ChildEntry('home-h', '01', NText('Home'),
            style: const Style(step: TypeStep.Ts6)),
      ])),
      ChildEntry('settings', '02', NStack(Dir.dv, SpaceRank.between, [
        ChildEntry('settings-h', '01', NText('Settings'),
            style: const Style(step: TypeStep.Ts6)),
      ])),
    ])),
  ]));
  return Ir.app(0, cells, edges, root);
}
