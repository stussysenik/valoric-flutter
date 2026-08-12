// Preview motion proof: a regenerate crossfades (AnimatedSwitcher present), the
// loading stage shows while a new document is in flight, and the first generation
// mounts its app with no prior document to transition from. Documents come from
// the real MockGenerator so the IR is always grammar-valid.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/builder/preview_canvas.dart';

void main() {
  Widget _harness(GenerationStatus status, PApp? parsed, String? refusal) {
    return MaterialApp(
      home: Scaffold(
        body: PreviewCanvas(
          device: DeviceFrame.desktop,
          onDeviceChanged: (_) {},
          status: status,
          parsed: parsed,
          refusalText: refusal,
        ),
      ),
    );
  }

  testWidgets('loading stage shows while generating with no document',
      (tester) async {
    await tester.pumpWidget(
        _harness(GenerationStatus.generating, null, null));
    await tester.pump();

    expect(find.text('Generating…'), findsOneWidget);
  });

  testWidgets('before any document there is no AnimatedSwitcher yet',
      (tester) async {
    await tester.pumpWidget(_harness(GenerationStatus.idle, null, null));

    // The empty state invites a tap-to-try, not a blank slate.
    expect(find.text('Try one, or write your own.'), findsOneWidget);
    expect(find.byType(AnimatedSwitcher), findsNothing);
  });

  testWidgets('with a document, the stage is driven by an AnimatedSwitcher',
      (tester) async {
    final json = await const MockGenerator().generate(Prompt('a landing page'));
    final parsedApp = parseApp(json.json) as PApp;

    await tester.pumpWidget(_harness(GenerationStatus.ready, parsedApp, null));
    await tester.pumpAndSettle();

    expect(find.byType(AnimatedSwitcher), findsOneWidget);

    // Mid-regenerate the switcher shows the loading stage.
    await tester.pumpWidget(
        _harness(GenerationStatus.generating, parsedApp, null));
    await tester.pump();

    expect(find.byType(AnimatedSwitcher), findsOneWidget);
    expect(find.text('Generating…'), findsOneWidget);
  });
}
