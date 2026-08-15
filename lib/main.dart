// Valoric for Flutter — the builder is the product surface.
//
// A prompt becomes a live, interactive app: a natural-language sentence goes
// into the left rail, the LLM returns Valoric IR JSON, the two-gate parser is
// the judge, and a passing document renders live in the center via the kernel.
// The generator is injected and selected at launch:
//   --dart-define=VALORIC_GENERATOR=cerebras  → live Cerebras client
//   (nothing, or =mock)                       → offline mock, the default
// so the builder runs with no network out of the box. The Cerebras key comes
// from --dart-define=CEREBRAS_API_KEY=... (never hardcoded).
//
// The B2B surface (sign in → workspace dashboard → builder) wraps the builder.
// Sign in provisions a workspace on the free tier; the dashboard is where teams
// manage projects, seats, hosting, and plans. Everything is local-first — the
// whole surface works offline.

import 'package:flutter/material.dart';

import 'src/builder/app_theme.dart';
import 'src/builder/builder_screen.dart';
import 'src/builder/project_store.dart';
import 'src/builder/saas/onboarding_screen.dart';
import 'src/builder/saas/workspace_dashboard.dart';
import 'src/builder/saas/workspace_store.dart';

void main() {
  runApp(const ValoricRoot());
}

class ValoricRoot extends StatefulWidget {
  const ValoricRoot({super.key});

  @override
  State<ValoricRoot> createState() => _ValoricRootState();
}

class _ValoricRootState extends State<ValoricRoot> {
  final _saasStore = SaasWorkspaceStore();
  final _projectStore = ProjectStore();

  @override
  void initState() {
    super.initState();
    _saasStore.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    _saasStore.removeListener(_onStoreChange);
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const generator = String.fromEnvironment('VALORIC_GENERATOR');
    final cerebrasKey = switch (generator) {
      'cerebras' => const String.fromEnvironment('CEREBRAS_API_KEY'),
      _ => '',
    };
    final gen = resolveGenerator(cerebrasKey: cerebrasKey.isEmpty ? null : cerebrasKey);

    return MaterialApp(
      title: 'Valoric',
      debugShowCheckedModeBanner: false,
      theme: BuilderTheme.light,
      home: _saasStore.isSignedIn
          ? WorkspaceDashboard(
              key: ValueKey('ws_${_saasStore.activeOrganization?.id}'),
              saasStore: _saasStore,
              projectStore: _projectStore,
              generator: gen,
            )
          : OnboardingScreen(
              key: const ValueKey('onboarding'),
              store: _saasStore,
              onComplete: _onStoreChange,
            ),
    );
  }
}
