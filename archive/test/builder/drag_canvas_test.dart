// Drag canvas proof: the primary build surface works end to end. Dropping a
// component produces valid IR (parses without refusal), repeated drops never
// collide on id, the empty stage shows real copy, and drag mode is the default.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/builder_screen.dart';
import 'package:valoric/src/builder/drag_canvas.dart';
import 'package:valoric/src/ai/mock_generator.dart';

void main() {
  const viewport = Size(1440, 900);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = viewport;
    binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
  });

  tearDown(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize;
    binding.platformDispatcher.views.first.resetDevicePixelRatio;
  });

  Widget _canvas() => const MaterialApp(
        home: Scaffold(body: DragCanvas()),
      );

  // Drag the palette tile with [label] onto the canvas drop zone.
  Future<void> _drop(WidgetTester tester, String label) async {
    final tile = find.text(label);
    expect(tile, findsOneWidget);
    final drag = await tester.startGesture(tester.getCenter(tile));
    await tester.pump(const Duration(milliseconds: 300));
    // Move to the canvas (right side of the screen) and drop.
    await drag.moveTo(const Offset(1100, 500));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
  }

  testWidgets('empty stage shows real copy, not a fake success',
      (tester) async {
    await tester.pumpWidget(_canvas());
    await tester.pumpAndSettle();

    expect(find.text('Build by dragging'), findsOneWidget);
    expect(find.text('Drag a component from the left into this canvas.'),
        findsOneWidget);
    // No lorem/placeholder artifacts.
    expect(find.textContaining('lorem'), findsNothing);
  });

  testWidgets('dropping a component renders the live app', (tester) async {
    await tester.pumpWidget(_canvas());
    await tester.pumpAndSettle();

    await _drop(tester, 'Text');

    // The dropped text node's content is now in the live preview.
    expect(find.text('Your text here'), findsOneWidget);
    // Empty-stage copy is gone once content exists.
    expect(find.text('Build by dragging'), findsNothing);
  });

  testWidgets('dropped IR is valid — parses without refusal', (tester) async {
    await tester.pumpWidget(_canvas());
    await tester.pumpAndSettle();

    await _drop(tester, 'Button');

    // "Button" appears twice: once in the palette tile (size 12) and once
    // rendered by the emit target in the live preview (size 14). Two proves
    // the IR re-evaluated and rendered — a refusal would surface the refusal
    // view instead and the preview count would stay at one.
    expect(find.text('Button'), findsNWidgets(2));
    expect(find.textContaining('refused'), findsNothing);
  });

  testWidgets('repeated drops never collide on id', (tester) async {
    await tester.pumpWidget(_canvas());
    await tester.pumpAndSettle();

    await _drop(tester, 'Text');
    await _drop(tester, 'Button');
    await _drop(tester, 'Image');

    // Distinct nodes rendered — no drop was lost to an id collision. "Button"
    // is twice (palette tile + preview); the others are preview-only.
    expect(find.text('Your text here'), findsOneWidget);
    expect(find.text('Button'), findsNWidgets(2));
    // No layout overflow after multiple drops.
    expect(tester.takeException(), isNull);
  });

  testWidgets('drag mode is the BuilderScreen default', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BuilderScreen(generator: MockGenerator())),
      ),
    );
    await tester.pumpAndSettle();

    // The drag canvas's empty stage is shown by default, not the IDE's
    // prompt rail (which holds the "Run" send button).
    expect(find.text('Build by dragging'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsNothing);
  });
}
