// The root navigation scaffold — the tree that rules every view.
//
// Builder-first. Every visitor — signed in or not — lands on the workspace:
// a sidebar, a slim header, and the editor as the default content. Marketing
// is a selectable destination ("Home"), not a gate. The destinations map:
//
//   home     → marketing + showcase (the "Home" destination)
//   projects → project list + quick actions
//   generate → the builder, direct (default content)
//   history → generation history
//   store    → template / library marketplace
//   settings → preferences + account (sign out lives here)
//   docs     → product documentation
//
// The header owns account sign-in: a "Sign in" leaf opens an AlertDialog that
// binds a name + email to [SaasWorkspaceStore]. Sign-out lives in Settings, and
// signing out stays in the workspace (never redirects to marketing).

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import 'builder_screen.dart';
import 'marketing_scaffold.dart';
import 'nav_sidebar.dart';
import 'project_store.dart';
import 'saas/pricing_screen.dart';
import 'saas/workspace_dashboard.dart';
import 'saas/workspace_store_stub.dart' if (dart.library.html) 'saas/workspace_store.dart';
import 'settings_screen.dart';
import 'docs_screen.dart';
import 'store_screen.dart';

/// The root scaffold — owns the sidebar's selected destination and renders the
/// matching content. A pure projection: it holds no business logic beyond
/// navigation state.
class RootScaffold extends StatefulWidget {
  final SaasWorkspaceStore saasStore;
  final ProjectStore projectStore;
  final Generator generator;

  const RootScaffold({
    super.key,
    required this.saasStore,
    required this.projectStore,
    required this.generator,
  });

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> {
  // Builder-first: the editor is the default content for everyone.
  NavDestination _destination = NavDestination.generate;

  @override
  void initState() {
    super.initState();
    widget.saasStore.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    widget.saasStore.removeListener(_onStoreChange);
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  void _onNavigate(NavDestination dest) {
    setState(() => _destination = dest);
  }

  void _showSignIn() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign in'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                widget.saasStore.signIn(
                  name: nameCtrl.text,
                  email: emailCtrl.text,
                );
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Sign in'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = widget.saasStore.isSignedIn;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ────────────────────────────────────────────────────
          // Product name (a link back to the editor) + account sign-in.
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Row(
              children: [
                // Product name — a link back to the editor. Tapping it from
                // any destination returns to the default content.
                TextButton(
                  onPressed: () => _onNavigate(NavDestination.generate),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                  ),
                  child: const Text(
                    'Valoric',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const Spacer(),
                if (signedIn)
                  Text(
                    widget.saasStore.account?.name ?? 'Account',
                    style: const TextStyle(fontSize: 13),
                  )
                else
                  TextButton.icon(
                    onPressed: _showSignIn,
                    icon: const Icon(Icons.login, size: 16),
                    label: const Text('Sign in'),
                    style: TextButton.styleFrom(minimumSize: Size.zero),
                  ),
              ],
            ),
          ),
          // ── Sidebar + content ─────────────────────────────────────────
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NavSidebar(
                  activeDestination: _destination,
                  onNavigate: _onNavigate,
                ),
                Expanded(
                  child: _contentFor(_destination),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contentFor(NavDestination dest) {
    switch (dest) {
      case NavDestination.home:
        return MarketingScaffold(
          generator: widget.generator,
          saasStore: widget.saasStore,
          onStartBuilding: () => _onNavigate(NavDestination.generate),
          onShowPricing: () => openPricingPage(context, widget.generator),
        );
      case NavDestination.projects:
        return WorkspaceDashboard(
          key: ValueKey('ws_${widget.saasStore.activeOrganization?.id}_$dest'),
          saasStore: widget.saasStore,
          projectStore: widget.projectStore,
          generator: widget.generator,
        );
      case NavDestination.generate:
      case NavDestination.history:
        return BuilderScreen(
          key: ValueKey('builder_$dest'),
          generator: widget.generator,
          hideSignIn: true,
        );
      case NavDestination.store:
        return const StoreScreen();
      case NavDestination.settings:
        return SettingsScreen(saasStore: widget.saasStore);
      case NavDestination.docs:
        return const DocsScreen();
    }
  }
}
