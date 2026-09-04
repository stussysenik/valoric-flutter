// Open-editor-workflow: the editor is the default landing surface, marketing
// is a destination (not the entry point), and the empty state is a template
// gallery with a recent-projects strip. These tests prove the navigation
// contract from the spec.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/builder/chat_ai_panel.dart';
import 'package:valoric/src/builder/preview_canvas.dart';
import 'package:valoric/src/builder/project_store.dart';
import 'package:valoric/src/builder/root_scaffold.dart';
import 'package:valoric/src/builder/saas/workspace_store_stub.dart'
    if (dart.library.html) 'package:valoric/src/builder/saas/workspace_store.dart';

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

  Widget _appWithStore(SaasWorkspaceStore store) {
    return MaterialApp(
      home: RootScaffold(
        saasStore: store,
        projectStore: ProjectStore(),
        generator: const MockGenerator(),
      ),
    );
  }

  // A finder for text that lives inside the preview canvas — avoids collisions
  // with same-label widgets elsewhere (e.g. the sidebar "Settings" nav item).
  Finder _inCanvas(String text) => find.descendant(
        of: find.byType(PreviewCanvas),
        matching: find.text(text),
      );

  group('Editor is default landing surface', () {
    testWidgets('unsigned user sees the builder editor on first load',
        (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // The editor's top bar shows "Drag" and "Advanced" mode chips
      expect(find.text('Drag'), findsOneWidget);
      expect(find.text('Advanced'), findsOneWidget);
      // In Drag mode the body is the DragCanvas (the palette), switch to
      // Advanced to see the preview canvas + template gallery.
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.byType(PreviewCanvas), findsOneWidget);
    });

    testWidgets('signed-in user sees the builder editor on first load',
        (tester) async {
      final store = SaasWorkspaceStore();
      store.signIn(email: 'ada@example.com', name: 'Ada');
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // Still the editor, not the dashboard
      expect(find.text('Drag'), findsOneWidget);
      // Switch to Advanced to confirm preview canvas mounts
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.byType(PreviewCanvas), findsOneWidget);
      // Sign-in button is gone (user is signed in)
      expect(find.text('Sign in'), findsNothing);
    });
  });

  group('Marketing is a destination, not the entry point', () {
    testWidgets('marketing is reachable from the sidebar', (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // Default is the editor — switch to Advanced to see the preview canvas
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.byType(PreviewCanvas), findsOneWidget);

      // Select marketing from sidebar
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      // Marketing scaffold renders — it has a "Start building" CTA
      expect(find.textContaining('Start building'), findsOneWidget);
      // Editor no longer showing
      expect(find.byType(PreviewCanvas), findsNothing);
    });
  });

  group('Empty state is a template gallery', () {
    testWidgets('template gallery shows 8 templates on first run',
        (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // Switch to Advanced to see the preview canvas + template gallery
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();

      // The template grid renders the 8 spec templates. Scope each name
      // to PreviewCanvas so they don't collide with sidebar nav items
      // (e.g. the "Settings" destination in the sidebar).
      expect(_inCanvas('Analytics Dashboard'), findsOneWidget);
      expect(_inCanvas('Todo List'), findsOneWidget);
      expect(_inCanvas('Messaging'), findsOneWidget);
      expect(_inCanvas('Product Store'), findsOneWidget);
      expect(_inCanvas('Landing Page'), findsOneWidget);
      expect(_inCanvas('Settings'), findsOneWidget);
      expect(_inCanvas('Portfolio'), findsOneWidget);
      expect(_inCanvas('Blog'), findsOneWidget);
    });

    testWidgets('tapping a template fills the prompt and generates',
        (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // Switch to Advanced to expose the prompt rail
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();

      // Tap the "Messaging" template card (scoped to PreviewCanvas so
      // the tap lands on the template card, not a same-label elsewhere).
      await tester.tap(_inCanvas('Messaging'));
      await tester.pumpAndSettle();

      // The prompt rail's TextField (inside the ChatAIPanel) now holds
      // the chat prompt. Scope to ChatAIPanel to avoid matching TextFields
      // in other panels (e.g. Properties).
      final promptField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(ChatAIPanel),
          matching: find.byType(TextField),
        ),
      );
      expect(promptField.controller!.text.toLowerCase(), contains('chat'));
      // Generation ran — status shows "Generated"
      expect(find.text('Generated'), findsOneWidget);
    });
  });

  group('Prior generations surface on first run', () {
    testWidgets('recent-projects strip appears when prior generations exist',
        (tester) async {
      final store = SaasWorkspaceStore();
      final projectStore = ProjectStore();
      // Seed a prior project
      projectStore.create(
        name: 'My Chat App',
        prompt: 'a chat app',
        rawJson:
            '{"v":0,"cells":[],"edges":[],"root":{"id":"r","k":"stack","dir":"v","gap":"within","kids":[]}}',
        status: GenerationStatus.ready,
      );

      await tester.pumpWidget(MaterialApp(
        home: RootScaffold(
          saasStore: store,
          projectStore: projectStore,
          generator: const MockGenerator(),
        ),
      ));
      await tester.pumpAndSettle();

      // Switch to Advanced to see the preview canvas + recent strip
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();

      // The recent-projects strip is visible above the template gallery
      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('My Chat App'), findsOneWidget);
    });

    testWidgets('recent strip is hidden when no prior projects', (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // Switch to Advanced to see the preview canvas
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();

      // No recent-projects strip when the store is empty
      expect(find.text('RECENT'), findsNothing);
      // But the template gallery is still there
      expect(find.text('TEMPLATES'), findsOneWidget);
    });
  });

  group('Header carries project switcher + marketing link', () {
    testWidgets('project switcher is in the header', (tester) async {
      final store = SaasWorkspaceStore();
      await tester.pumpWidget(_appWithStore(store));
      await tester.pumpAndSettle();

      // Header shows "New project" (the default switcher label)
      expect(find.text('New project'), findsOneWidget);
    });

    testWidgets('tapping project switcher lists saved projects',
        (tester) async {
      final store = SaasWorkspaceStore();
      final projectStore = ProjectStore();
      projectStore.create(
        name: 'Project Alpha',
        prompt: 'alpha',
        rawJson:
            '{"v":0,"cells":[],"edges":[],"root":{"id":"r","k":"stack","dir":"v","gap":"within","kids":[]}}',
        status: GenerationStatus.ready,
      );

      await tester.pumpWidget(MaterialApp(
        home: RootScaffold(
          saasStore: store,
          projectStore: projectStore,
          generator: const MockGenerator(),
        ),
      ));
      await tester.pumpAndSettle();

      // Tap the project switcher to open the dropdown
      await tester.tap(find.text('New project'));
      await tester.pumpAndSettle();

      // The dropdown lists the saved project
      expect(find.text('Project Alpha'), findsOneWidget);
    });
  });
}
