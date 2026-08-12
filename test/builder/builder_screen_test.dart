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
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize;
    binding.platformDispatcher.views.first.resetDevicePixelRatio;
  });

  testWidgets('prompt → Generate renders the live preview (mock)', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: MockGenerator())),
      ),
    );
    await tester.pumpAndSettle();

    // Enter a prompt and tap Generate.
    await tester.enterText(find.byType(TextField), 'a landing page');
    await tester.ensureVisible(find.text('Generate'));
    await tester.tap(find.text('Generate'));

    // The mock returns synchronously-ish; settle the async generate + rebuild.
    await tester.pump(); // start generating
    await tester.pumpAndSettle();

    // Status flipped to "Passed both gates" in both top bar and inspector, and preview mounted a real app.
    expect(find.text('Passed both gates'), findsNWidgets(2));
    expect(find.text('No document yet.'), findsNothing);
  });

  testWidgets('tapping an example prompt fills the rail and generates', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: MockGenerator())),
      ),
    );
    await tester.pumpAndSettle();

    // The empty state shows example chips — one per document type.
    expect(find.text('Dashboard'), findsOneWidget);

    // Tapping "Dashboard" drops its prompt into the rail and runs it.
    await tester.ensureVisible(find.text('Dashboard'));
    await tester.tap(find.text('Dashboard'));
    await tester.pump(); // start generating
    await tester.pumpAndSettle();

    // The prompt rail now holds the dashboard prompt (it also landed in
    // history, so assert the rail's TextField value, not a rendered count),
    // and the preview rendered.
    final rail = tester.widget<TextField>(find.byType(TextField));
    expect(rail.controller!.text, 'an analytics dashboard');
    expect(find.text('Passed both gates'), findsNWidgets(2));
  });

  testWidgets('a refused document surfaces the refusal, not a blank', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: _RefusingGenerator())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'anything');
    await tester.ensureVisible(find.text('Generate'));
    await tester.tap(find.text('Generate'));
    await tester.pump();
    await tester.pumpAndSettle();

    // The refusal surfaces in two honest places: the inspector status row and
    // the canonical top-bar status indicator — both read "Refused", so two
    // matches is correct, not duplication. The refusal view also shows the
    // gate/path/msg, and the JSON view still shows the raw document.
    expect(find.text('Refused'), findsNWidgets(2));
    expect(find.textContaining('Generation refused'), findsOneWidget);
  });
}
