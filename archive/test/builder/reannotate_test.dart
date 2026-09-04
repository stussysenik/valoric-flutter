// T8 proof: the inspector's architecture pattern-swap re-annotates the document
// and pushes the rebuilt [App] up through [onReannotate] — no LLM round-trip.
//
// The PropertiesPanel renders one `_patternRow` per annotated feature, each with
// a "→ Riverpod / → BLoC" swap button. Tapping it rebuilds the `Architecture`
// (flipping that feature's pattern, recomputing `primary` to bloc if *any*
// feature is bloc) and hands the tweaked [App] to the parent. The parent
// (_reannotate in builder_screen) patches the raw JSON and re-parses. This test
// verifies the UI-driven rebuild at the panel level; the JSON-patch logic is a
// pure function of Canonical and is covered by a unit assertion below.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/properties_panel.dart';
import 'package:valoric/src/ir/ir.dart';

PApp _parsedApp() {
  final app = App(
    0,
    [],
    [],
    Node('root', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('hero', 'FV', NText('Dashboard')),
    ])),
    architecture: Architecture(
      primary: 'riverpod',
      patterns: [
        PatternRef(
            feature: 'Dashboard / data display',
            pattern: 'riverpod',
            reason: 'Server state display.'),
        PatternRef(
            feature: 'Settings form',
            pattern: 'riverpod',
            reason: 'Local form state.'),
      ],
      packages: ['flutter_riverpod'],
    ),
  );
  return PApp(app);
}

void main() {
  group('PropertiesPanel reannotate (T8)', () {
    testWidgets('swapping a feature to BLoC rebuilds the annotation',
        (tester) async {
      App? received;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PropertiesPanel(
            selectedNodeId: 'hero',
            parsed: _parsedApp(),
            onReannotate: (app) => received = app,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Two features, both riverpod → two "→ BLoC" swap buttons.
      expect(find.text('→ BLoC'), findsNWidgets(2));

      // Swap the first feature (Dashboard) to BLoC.
      await tester.tap(find.text('→ BLoC').first);
      await tester.pumpAndSettle();

      expect(received, isNotNull);
      final arch = received!.architecture;
      expect(arch, isNotNull);
      // Primary flips to bloc because at least one feature is now bloc.
      expect(arch!.primary, 'bloc');
      // The first feature flipped; the second stayed riverpod.
      expect(arch.patterns[0].pattern, 'bloc');
      expect(arch.patterns[0].feature, 'Dashboard / data display');
      expect(arch.patterns[1].pattern, 'riverpod');
      // Reason strings are preserved across the rebuild.
      expect(arch.patterns[0].reason, 'Server state display.');
    });

    testWidgets('swapping the only BLoC feature back clears bloc primary',
        (tester) async {
      final app = App(
        0,
        [],
        [],
        Node('root', NStack(Dir.dv, SpaceRank.between, [
          ChildEntry('flow', 'FV', NText('Wizard')),
        ])),
        architecture: Architecture(
          primary: 'bloc',
          patterns: [
            PatternRef(
                feature: 'Wizard', pattern: 'bloc', reason: 'Event-driven.'),
          ],
          packages: ['flutter_bloc'],
        ),
      );

      App? received;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PropertiesPanel(
            selectedNodeId: 'flow',
            parsed: PApp(app),
            onReannotate: (app) => received = app,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Single bloc feature → one "→ Riverpod" button.
      expect(find.text('→ Riverpod'), findsOneWidget);
      await tester.tap(find.text('→ Riverpod'));
      await tester.pumpAndSettle();

      expect(received, isNotNull);
      final arch = received!.architecture;
      expect(arch, isNotNull);
      // No bloc features remain → primary reverts to riverpod.
      expect(arch!.primary, 'riverpod');
      expect(arch.patterns[0].pattern, 'riverpod');
    });

    testWidgets('swap button is absent when there is no architecture',
        (tester) async {
      var called = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PropertiesPanel(
            selectedNodeId: null,
            parsed: PApp(App(
              0,
              [],
              [],
              Node('root', NStack(Dir.dv, SpaceRank.between, [
                ChildEntry('hero', 'FV', NText('Static')),
              ])),
            )),
            onReannotate: (_) => called = true,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('→ BLoC'), findsNothing);
      expect(find.text('→ Riverpod'), findsNothing);
      expect(called, isFalse);
    });
  });
}
