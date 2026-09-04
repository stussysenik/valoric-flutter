// Proves the design-system seam is whole: every [DesignMode] resolves to a
// concrete [BuilderDesignSystem], and each can build its widget surface without
// throwing — across both brightnesses. This is the expandability guard: adding a
// fifth mode that forgets a builder fails here, and a broken Carbon render fails
// here. The wizard + chrome consume the system through [DesignModeScope], so a
// mode that builds clean is a mode that restyles the product.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/design/design_system.dart';

void main() {
  for (final mode in DesignMode.values) {
    for (final brightness in Brightness.values) {
      testWidgets('$mode / $brightness builds its full surface', (tester) async {
        final ds = DesignModeScope.designSystemFor(mode, brightness);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ds.buildRoot(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ds.buildHeading('Heading'),
                    const SizedBox(height: 8),
                    ds.buildBody('Body text'),
                    const SizedBox(height: 8),
                    ds.buildFaint('Faint text'),
                    const SizedBox(height: 8),
                    ds.buildStatusPill(label: 'ok', color: Colors.green),
                    const SizedBox(height: 8),
                    ds.buildPrimaryButton(label: 'Primary', onPressed: () {}),
                    const SizedBox(height: 8),
                    ds.buildSecondaryButton(label: 'Secondary', onPressed: () {}),
                    const SizedBox(height: 8),
                    ds.buildCard(child: const Text('card body')),
                    const SizedBox(height: 8),
                    ds.buildTextInput(
                      controller: TextEditingController(),
                      hint: 'hint',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // Every builder produced a widget and the tree pumped with no errors.
        expect(find.text('Heading'), findsOneWidget);
        expect(find.text('Primary'), findsOneWidget);
        expect(find.text('card body'), findsOneWidget);
      });
    }
  }
}
