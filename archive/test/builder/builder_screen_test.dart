// The builder screen's proof: the product surface actually works end to end.
// A prompt entered into the real rail, tapped through the real button, produces
// a live preview of the generated app — offline, via the injected mock. The
// refusal path is driven by a fake generator that always returns a document the
// parser refuses, proving the surface shows *why* instead of a blank screen.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/builder/builder_screen.dart';
import 'package:valoric/src/builder/preview_canvas.dart';
import 'package:valoric/src/builder/realtime_hud.dart';

/// A generator whose document always fails Gate 1 (invalid measure token),
/// so the screen's refusal surface is exercised deterministically.
class _RefusingGenerator implements Generator {
  @override
  Future<Generated> generate(Prompt prompt) async {
    const badJson = '{"v":1,"cells":[],"edges":[],"root":{"id":"r","kind":"stack","pad":"NOT_A_MEASURE","children":[]}}';
    return Generated(badJson, attempts: 1);
  }
}

void main() {
  // The builder is a desktop-first surface: 320px prompt rail + up to a 1280px
  // desktop preview frame + 300px inspector. Test at a realistic wide-desktop
  // viewport so the layout is exercised as the user actually sees it.
  const desktopViewport = Size(1920, 1080);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = desktopViewport;
    binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
    // The HUD's live pulse is an infinite animation — it would hang every
    // pumpAndSettle. Hold it still under test (the status + count still mount).
    RealtimeHud.debugDisablePulse = true;
  });

  tearDown(() {
    RealtimeHud.debugDisablePulse = false;
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize;
    binding.platformDispatcher.views.first.resetDevicePixelRatio;
  });

  // Drag mode is the default surface; the prompt rail lives in Advanced mode.
  // Switch into Advanced before exercising the generate/refusal paths.
  Future<void> _enableAdvanced(WidgetTester tester) async {
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
  }

  testWidgets('prompt → Run renders the live preview (mock)', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: MockGenerator())),
      ),
    );
    await tester.pumpAndSettle();
    await _enableAdvanced(tester);

    // Enter a prompt in the chat input and tap the send button.
    await tester.enterText(find.byType(TextField), 'a landing page');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));

    // The mock returns synchronously-ish; settle the async generate + rebuild.
    await tester.pump(); // start generating
    await tester.pumpAndSettle();

    // Status flipped to "Generated" in the top bar, and the preview
    // (default center tab) mounted a real app.
    expect(find.text('Generated'), findsOneWidget);
    expect(find.text('No document yet.'), findsNothing);
  });

  testWidgets('tapping an example prompt fills the rail and generates', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: MockGenerator())),
      ),
    );
    await tester.pumpAndSettle();
    await _enableAdvanced(tester);

    // The empty state shows template cards — one per document type.
    expect(find.text('Analytics Dashboard'), findsOneWidget);

    // Tapping "Analytics Dashboard" drops its prompt into the rail and runs it.
    await tester.tap(find.text('Analytics Dashboard'));
    await tester.pump(); // start generating
    await tester.pumpAndSettle();

    // The prompt rail now holds the dashboard prompt (it also landed in
    // history, so assert the rail's TextField value, not a rendered count),
    // and the preview rendered.
    final rail = tester.widget<TextField>(find.byType(TextField));
    expect(rail.controller!.text, contains('analytics dashboard'));
    expect(find.text('Generated'), findsOneWidget);
  });

  testWidgets('generation populates the architecture annotation (D4)',
      (tester) async {
    // The MockGenerator emits IR with NO architecture key. The builder must
    // populate it from the composition algorithm at generation time, so every
    // export carries a real, prompt-derived architecture.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: MockGenerator())),
      ),
    );
    await tester.pumpAndSettle();
    await _enableAdvanced(tester);

    await tester.enterText(
        find.byType(TextField), 'a multi-step onboarding wizard');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Generated'), findsOneWidget);

    // The preview canvas holds the parsed app — its annotation must now be
    // non-null and reflect the prompt (multi-step → BLoC).
    final canvas = tester.widget<PreviewCanvas>(find.byType(PreviewCanvas));
    final arch = canvas.parsed?.app.architecture;
    expect(arch, isNotNull);
    expect(arch!.patterns, isNotEmpty);
    expect(
        arch.patterns.any((p) =>
            p.feature == 'Multi-step flow' && p.pattern == 'bloc'),
        isTrue);
  });

  testWidgets('a refused document surfaces the refusal, not a blank', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: _RefusingGenerator())),
      ),
    );
    await tester.pumpAndSettle();
    await _enableAdvanced(tester);

    await tester.enterText(find.byType(TextField), 'anything');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();
    await tester.pumpAndSettle();

    // The refusal surfaces in two honest places: the top-bar status indicator
    // reads "Refused", and the preview's refusal view shows the gate/path/msg
    // banner ("Generation refused"). The JSON view still shows the raw document.
    expect(find.text('Refused'), findsOneWidget);
    expect(find.textContaining('Generation refused'), findsAtLeastNWidgets(1));
  });
}
