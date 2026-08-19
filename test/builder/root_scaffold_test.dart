// The navigation tree's proof: every view is reachable, no dead ends.
//
// [RootScaffold] is the tree that rules every view. Everyone sees the sidebar
// + header + editor by default. Marketing is a selectable destination.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/mock_generator.dart';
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

  testWidgets('default: sidebar + header visible, editor is default content',
      (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    expect(find.text('EXPLORE'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Documentation'), findsOneWidget);
    // Header shows product name + sign-in
    expect(find.text('Valoric'), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('default: sign-in button opens sign-in dialog',
      (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('sidebar destinations switch content', (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Store'));
    await tester.pumpAndSettle();
    expect(find.text('Templates'), findsOneWidget);

    await tester.tap(find.text('Documentation'));
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('marketing destination shows marketing scaffold',
      (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Generate a working app'), findsOneWidget);
    expect(find.text('Start building — free'), findsOneWidget);
  });

  testWidgets('marketing: Start building switches to the editor',
      (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start building — free'));
    await tester.pumpAndSettle();

    // Back to editor — sidebar visible, marketing CTA gone
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Start building — free'), findsNothing);
  });

  testWidgets('header: product name link returns to editor',
      (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    // Go to settings
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);

    // Tap product name in header → back to editor
    await tester.tap(find.text('Valoric').first);
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsNothing);
  });

  testWidgets('signed-out: sign-in then sign-out keeps workspace',
      (tester) async {
    final store = SaasWorkspaceStore();
    await tester.pumpWidget(_appWithStore(store));
    await tester.pumpAndSettle();

    // Sign in via header dialog — scope fields to the dialog so the builder's
    // prompt input (mounted behind it) doesn't shift the indices.
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogFields.at(0), 'Ada');
    await tester.enterText(dialogFields.at(1), 'ada@team.io');
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    // Sign-in button gone, workspace still visible
    expect(find.text('Sign in'), findsNothing);
    expect(find.text('Generate'), findsOneWidget);

    // Go to settings → sign out
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    // Still in workspace (no marketing redirect), sign-in reappears in header
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
