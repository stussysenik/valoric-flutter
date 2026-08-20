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
import 'package:valoric/src/builder/templates.dart';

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

  Widget _harness(GenerationStatus status, PApp? parsed, String? refusal) {
    return MaterialApp(
      home: Scaffold(
        body: PreviewCanvas(
          device: DeviceFrame.desktop,
          onTry: null,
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
    expect(find.textContaining('Start building'), findsOneWidget);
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

  testWidgets('empty state shows template grid with 8 templates',
      (tester) async {
    await tester.pumpWidget(_harness(GenerationStatus.idle, null, null));
    await tester.pumpAndSettle();

    // Template grid section label.
    expect(find.text('TEMPLATES'), findsOneWidget);
    // All 8 templates are present.
    expect(find.text('Analytics Dashboard'), findsOneWidget);
    expect(find.text('Todo List'), findsOneWidget);
    expect(find.text('Product Store'), findsOneWidget);
    expect(find.text('Messaging'), findsOneWidget);
    expect(find.text('Landing Page'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Blog'), findsOneWidget);
  });

  testWidgets('tapping a template dispatches its prompt', (tester) async {
    String? dispatched;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PreviewCanvas(
            device: DeviceFrame.desktop,
            onTry: (prompt) => dispatched = prompt,
            status: GenerationStatus.idle,
            parsed: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Landing Page'));
    await tester.pump();

    expect(dispatched, isNotNull);
    expect(dispatched, contains('landing page'));
  });

  testWidgets('recent-projects strip appears when projects exist',
      (tester) async {
    final recents = [
      ProjectSummary(
        id: 'p1',
        name: 'My Dashboard',
        updatedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      ProjectSummary(
        id: 'p2',
        name: 'Todo App',
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PreviewCanvas(
            device: DeviceFrame.desktop,
            onTry: null,
            status: GenerationStatus.idle,
            parsed: null,
            recentProjects: recents,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Recent strip shows project names.
    expect(find.text('RECENT'), findsOneWidget);
    expect(find.text('My Dashboard'), findsOneWidget);
    expect(find.text('Todo App'), findsOneWidget);
    expect(find.textContaining('5m ago'), findsOneWidget);
    expect(find.textContaining('2h ago'), findsOneWidget);
  });

  testWidgets('recent-projects strip hidden when no projects', (tester) async {
    await tester.pumpWidget(_harness(GenerationStatus.idle, null, null));
    await tester.pumpAndSettle();

    // RECENT label should not appear.
    expect(find.text('RECENT'), findsNothing);
    // But TEMPLATES should still be there.
    expect(find.text('TEMPLATES'), findsOneWidget);
  });

  testWidgets('tapping a recent project dispatches its id', (tester) async {
    String? loadedId;
    final recents = [
      ProjectSummary(
        id: 'p42',
        name: 'My Dashboard',
        updatedAt: DateTime.now(),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PreviewCanvas(
            device: DeviceFrame.desktop,
            onTry: null,
            status: GenerationStatus.idle,
            parsed: null,
            recentProjects: recents,
            onLoadProject: (id) => loadedId = id,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Dashboard'));
    await tester.pump();

    expect(loadedId, 'p42');
  });
}
