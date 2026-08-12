import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/emit/emit.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  testWidgets('todos corpus renders input + add button', (tester) async {
    final app = _app();
    await tester.pumpWidget(MaterialApp(home: ValoricApp(app: app)));
    await tester.pumpAndSettle();

    // The corpus root is a stack with an input ("new") and an "Add" button.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Add'), findsOneWidget);
  });

  testWidgets('typing + add appends a row to the live list', (tester) async {
    final app = _app();
    await tester.pumpWidget(MaterialApp(home: ValoricApp(app: app)));
    await tester.pumpAndSettle();

    // No rows before adding: the "Drop" button is rendered once per row.
    expect(find.widgetWithText(ElevatedButton, 'Drop'), findsNothing);

    await tester.enterText(find.byType(TextField), 'buy milk');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    // One appended row now renders — and its txt surfaces in the live tree.
    expect(find.widgetWithText(ElevatedButton, 'Drop'), findsOneWidget);
    expect(find.text('buy milk'), findsAtLeastNWidgets(1));
  });
}

App _app() {
  final bytes = File('/Users/s3nik/Desktop/valoric/kernel/corpus/todos.json')
      .readAsStringSync();
  final parsed = parseApp(bytes);
  switch (parsed) {
    case PRefusal(refusal: final r):
      fail('parse refused: gate ${r.gate} at "${r.path}": ${r.msg}');
    case PApp(app: final app):
      return app;
  }
}
