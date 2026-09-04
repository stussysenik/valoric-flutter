// Content mode: the preview projection that leaves layout alone and makes only
// the text editable. With [ContentEditScope] enabled, every [NText] renders as
// an inline editable [TextField] (not static text) — so the user rewrites the
// generated app's wording in place. Edits route back through the scope's
// [onTextChanged] as (nodeId, text); the IR kernel is never mutated, and the
// override map (not the document) is what changes. Toggling the mode off
// restores the original wording.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/builder/content_edit_scope.dart';
import 'package:valoric/src/emit/emit.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';

/// The id of the first [NText] in the tree (depth-first) — lets a test target a
/// real node with an override without first editing it.
String? _firstTextId(NodeKind k) => switch (k) {
      NText() => null, // child id lives on the enclosing ChildEntry, walked below
      NStack(kids: final ks) || NEach(kids: final ks) || NGrid(kids: final ks) ||
      NScreen(kids: final ks) || NIf(kids: final ks) =>
        ks.map((e) => e.k is NText ? e.id : _firstTextId(e.k)).firstWhere(
            (r) => r != null,
            orElse: () => null,
          ),
      NButton() || NInput() || NImg() || NPath() => null,
    };

/// The content of the first [NText] in the tree (depth-first) — the immutability
/// probe. Content mode must change the override map, never this value.
String? _firstText(NodeKind k) => switch (k) {
      NText(content: final c) => c,
      NStack(kids: final ks) || NEach(kids: final ks) || NGrid(kids: final ks) ||
      NScreen(kids: final ks) || NIf(kids: final ks) =>
        ks.map((e) => _firstText(e.k)).firstWhere((r) => r != null, orElse: () => null),
      NButton() || NInput() || NImg() || NPath() => null,
    };

void main() {
  Future<PApp> _landing() async {
    final json = await const MockGenerator().generate(Prompt('a landing page'));
    return parseApp(json.json) as PApp;
  }

  Widget _preview(
    PApp app, {
    required bool contentEdit,
    Map<String, String>? overrides,
    void Function(String id, String text)? onChanged,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: ContentEditScope(
          enabled: contentEdit,
          overrides: overrides ?? const {},
          onTextChanged: onChanged ?? (_, _) {},
          child: ValoricApp(app: app.app),
        ),
      ),
    );
  }

  testWidgets('content mode turns text nodes into editable fields',
      (tester) async {
    final app = await _landing();

    // OFF: the landing page renders its hero as static text, no text fields.
    await tester.pumpWidget(_preview(app, contentEdit: false));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    // ON: text nodes become inline editable fields.
    await tester.pumpWidget(_preview(app, contentEdit: true));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('editing a text node routes the override back to the scope',
      (tester) async {
    final app = await _landing();
    final edits = <String, String>{};

    await tester.pumpWidget(_preview(
      app,
      contentEdit: true,
      onChanged: (id, text) => edits[id] = text,
    ));
    await tester.pumpAndSettle();

    final field = find.byType(TextField).first;
    await tester.enterText(field, 'Rewritten headline');
    await tester.pumpAndSettle();

    // Exactly one edit landed, carrying the target node id + new text.
    expect(edits.length, 1);
    expect(edits.values.first, 'Rewritten headline');

    // The original document is untouched — the override map holds the change,
    // not a mutation of the IR. The first text node's content is as it was.
    expect(_firstText(app.app.root.k), isNotNull);
    expect(_firstText(app.app.root.k), isNot('Rewritten headline'));
  });

  testWidgets('the override seed shows through the editable field',
      (tester) async {
    final app = await _landing();
    const seeded = 'Seeded override';

    // Find any text node's id up front (depth-first walk of the IR), then pump
    // with that id pre-seeded in the override map — no prior edit, no focus.
    final id = _firstTextId(app.app.root.k);
    expect(id, isNotNull);

    await tester.pumpWidget(_preview(
      app,
      contentEdit: true,
      overrides: {id!: seeded},
    ));
    await tester.pumpAndSettle();

    // A field renders the seeded override — the scope's override map reached
    // the emit walk and pre-filled that node's field with the override text.
    final seededFinder = find.byWidgetPredicate(
      (w) => w is TextField && w.controller?.text == seeded,
    );
    expect(seededFinder, findsWidgets);
  });
}
