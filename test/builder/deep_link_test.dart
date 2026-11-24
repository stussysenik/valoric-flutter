import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/builder/builder_screen.dart';

void main() {
  testWidgets('an initial prompt seeds the prompt rail', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: BuilderScreen(
        generator: MockGenerator(),
        initialPrompt: 'a todo app with a list and a counter',
      ),
    ));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, 'a todo app with a list and a counter');
  });

  testWidgets('no initial prompt leaves the rail empty', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: BuilderScreen(generator: MockGenerator()),
    ));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, '');
  });
}
