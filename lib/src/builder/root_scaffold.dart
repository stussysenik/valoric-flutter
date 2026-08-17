// The root navigation scaffold — the tree that rules every view.
//
// Valoric's navigation is a single tree with two top-level branches:
//
//   • Unsigned  → the full marketing + showcase scaffold. A hero with an
//                 embedded MiniBuilder, scroll-driven section navigation,
//                 live app gallery, pricing, and CTAs. A "Start building" CTA
//                 drops into the builder; a "Sign in" leaf routes to B2B
//                 onboarding.
//   • Signed in → the B2B workspace. The sidebar's [NavDestination] enum is the
//                 source of truth for what the content area shows.
//
// The destinations map cleanly:
//   home     → project list + quick actions
//   projects → the active project's decision → builder pipeline
//   generate → the builder, direct (no project ceremony)
//   store    → template / library marketplace
//   settings → preferences + account
//   docs     → product documentation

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
  NavDestination _destination = NavDestination.home;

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

  @override
  Widget build(BuildContext context) {
    // Unsigned users see the full marketing + showcase scaffold.
    if (!widget.saasStore.isSignedIn) {
      return MarketingScaffold(
        generator: widget.generator,
        saasStore: widget.saasStore,
        onStartBuilding: () => _onNavigate(NavDestination.generate),
        onShowPricing: () => openPricingPage(context, widget.generator),
      );
    }

    // Signed-in users see the B2B workspace tree.
    return Scaffold(
      body: Row(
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
    );
  }

  Widget _contentFor(NavDestination dest) {
    switch (dest) {
      case NavDestination.home:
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
