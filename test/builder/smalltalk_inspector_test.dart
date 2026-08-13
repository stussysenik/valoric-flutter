import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/builder/smalltalk_inspector.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/eval/history.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/scale/parametric.dart';

void main() {
  testWidgets('SmalltalkInspectorPanel switches tabs and renders objects and parametric sliders', (tester) async {
    final generated = await const MockGenerator().generate(const Prompt('a todo list'));
    final parsed = parseApp(generated.json);
    expect(parsed, isA<PApp>());
    final PApp(:app) = parsed as PApp;
    final initialRt = Eval.init(app);
    final history = RtHistory.initial(initialRt);

    ParametricConfig config = const ParametricConfig();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 350,
            height: 800,
            child: SmalltalkInspectorPanel(
              rawJson: generated.json,
              status: GenerationStatus.ready,
              parsed: parsed as PApp,
              history: history,
              parametricConfig: config,
              onParametricChanged: (c) => config = c,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default tab is Objects: shows state ledger and cells
    expect(find.text('STATE LEDGER (1 STEPS)'), findsOneWidget);
    expect(find.textContaining('LIVE OBJECT CELLS'), findsOneWidget);

    // Switch to Parametric tab
    await tester.tap(find.text('Parametric'));
    await tester.pumpAndSettle();

    expect(find.text('PARAMETRIC SPACING SYSTEM'), findsOneWidget);
    expect(find.text('Gap Scale'), findsOneWidget);
    expect(find.text('Padding Scale'), findsOneWidget);
    expect(find.text('Corner Radius Scale'), findsOneWidget);

    // Switch to Gates tab
    await tester.tap(find.text('Gates'));
    await tester.pumpAndSettle();

    expect(find.text('COMPILER PIPELINE DIAGNOSTICS'), findsOneWidget);
    expect(find.text('Gate 1: Schema & Syntax Parser'), findsOneWidget);
    expect(find.text('Gate 2: Closed Graph & Uniquing'), findsOneWidget);

    // Switch to IR tab
    await tester.tap(find.text('IR'));
    await tester.pumpAndSettle();

    expect(find.byType(SelectableText), findsOneWidget);
  });
}
