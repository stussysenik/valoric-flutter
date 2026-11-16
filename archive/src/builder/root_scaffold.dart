// Root navigation scaffold — the tree that rules every view.
//
// The default landing is the editor (BuilderScreen), framed by a slim header.
// Marketing is a selectable destination in the sidebar. The header carries
// the project switcher, settings link, and sign-in button.
//
// Destinations:
//   marketing → full marketing + showcase scaffold
//   home      → project list + quick actions
//   projects  → the active project's decision → builder pipeline
//   generate  → the builder, direct (default)
//   store     → template / library marketplace
//   settings  → preferences + account
//   docs      → product documentation

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import 'app_theme.dart';
import 'builder_screen.dart';
import 'history_screen.dart';
import 'marketing_scaffold.dart';
import 'nav_sidebar.dart';
import 'projects_screen.dart';
import 'project_store.dart';
import 'showcase_screen.dart';
import 'saas/pricing_screen.dart';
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

  /// Prompt carried in from a landing-page deep link (/app/?prompt=...);
  /// seeds the builder's prompt rail on first open.
  final String? initialPrompt;

  const RootScaffold({
    super.key,
    required this.saasStore,
    required this.projectStore,
    required this.generator,
    this.initialPrompt,
  });

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> {
  NavDestination _destination = NavDestination.generate;
  String? _currentProjectId;

  /// The deep-linked prompt from the landing page. Consumed by the builder
  /// until a real project is opened; then that project's own prompt wins.
  String? get _initialPrompt =>
      _currentProjectId == null ? widget.initialPrompt : null;

  @override
  void initState() {
    super.initState();
    widget.saasStore.addListener(_onStoreChange);
    widget.projectStore.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    widget.saasStore.removeListener(_onStoreChange);
    widget.projectStore.removeListener(_onStoreChange);
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  void _onNavigate(NavDestination dest) {
    setState(() => _destination = dest);
  }

  void _onSelectProject(String? projectId) {
    setState(() => _currentProjectId = projectId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _Header(
            saasStore: widget.saasStore,
            projectStore: widget.projectStore,
            currentProjectId: _currentProjectId,
            onSelectProject: _onSelectProject,
            onNavigate: _onNavigate,
          ),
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
      case NavDestination.showcase:
        return const ShowcaseScreen();
      case NavDestination.marketing:
        return MarketingScaffold(
          generator: widget.generator,
          saasStore: widget.saasStore,
          onStartBuilding: () => _onNavigate(NavDestination.generate),
          onShowPricing: () => openPricingPage(context, widget.generator),
        );
      case NavDestination.home:
      case NavDestination.projects:
        return ProjectsScreen(
          key: ValueKey('projects_${widget.saasStore.activeOrganization?.id}_$dest'),
          generator: widget.generator,
          store: widget.projectStore,
          saasStore: widget.saasStore,
        );
      case NavDestination.generate:
        final project = _currentProjectId != null
            ? widget.projectStore.findById(_currentProjectId!)
            : null;
        return BuilderScreen(
          key: ValueKey('builder_${_currentProjectId ?? 'empty'}'),
          generator: widget.generator,
          initialRawJson: project?.rawJson,
          initialPrompt: project?.prompt ?? _initialPrompt,
          projectStore: widget.projectStore,
        );
      case NavDestination.history:
        return HistoryScreen(
          key: ValueKey('history_${_currentProjectId ?? 'empty'}'),
          history: null,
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

/// Slim header bar — product-name home link, project switcher, settings, sign-in.
class _Header extends StatelessWidget {
  final SaasWorkspaceStore saasStore;
  final ProjectStore projectStore;
  final String? currentProjectId;
  final ValueChanged<String?> onSelectProject;
  final ValueChanged<NavDestination> onNavigate;

  const _Header({
    required this.saasStore,
    required this.projectStore,
    required this.currentProjectId,
    required this.onSelectProject,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    final currentProject = currentProjectId != null
        ? projectStore.findById(currentProjectId!)
        : null;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: BuilderTheme.panelBgOf(context),
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          // Product-name home link
          InkWell(
            onTap: () => onNavigate(NavDestination.generate),
            borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.hexagon_outlined,
                      size: 16, color: BuilderTheme.accent),
                  const SizedBox(width: 6),
                  Text(
                    'Valoric',
                    style: TextStyle(
                      color: fg,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Project switcher
          _ProjectSwitcher(
            projectStore: projectStore,
            currentProject: currentProject,
            onSelect: onSelectProject,
          ),
          const Spacer(),
          // Settings
          IconButton(
            icon: Icon(Icons.settings_outlined, size: 16, color: fgMuted),
            tooltip: 'Settings',
            onPressed: () => onNavigate(NavDestination.settings),
          ),
          // Sign-in (when unsigned)
          if (!saasStore.isSignedIn)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                height: 28,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: panelRaised,
                    foregroundColor: fg,
                    textStyle: const TextStyle(fontSize: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(BuilderTheme.radiusControl),
                    ),
                  ),
                  onPressed: () => _showSignInDialog(context),
                  child: const Text('Sign in'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showSignInDialog(BuildContext context) {
    final emailController = TextEditingController();
    final nameController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign in'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final email = emailController.text.trim();
              final name = nameController.text.trim();
              if (email.isNotEmpty && name.isNotEmpty) {
                saasStore.signIn(email: email, name: name);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
  }
}

/// Project switcher dropdown — lists saved projects, "New project" to clear.
class _ProjectSwitcher extends StatelessWidget {
  final ProjectStore projectStore;
  final Project? currentProject;
  final ValueChanged<String?> onSelect;

  const _ProjectSwitcher({
    required this.projectStore,
    required this.currentProject,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    final projects = projectStore.projects;

    return PopupMenuButton<String?>(
      tooltip: 'Switch project',
      onSelected: onSelect,
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
        side: BorderSide(color: border),
      ),
      color: BuilderTheme.panelBgOf(context),
      itemBuilder: (ctx) => [
        PopupMenuItem<String?>(
          value: null,
          child: Row(
            children: [
              Icon(Icons.add, size: 14, color: BuilderTheme.accent),
              const SizedBox(width: 8),
              Text('New project',
                  style: TextStyle(color: fg, fontSize: 12)),
            ],
          ),
        ),
        if (projects.isNotEmpty)
          const PopupMenuDivider(),
        for (final p in projects)
          PopupMenuItem<String?>(
            value: p.id,
            child: SizedBox(
              width: 220,
              child: Row(
                children: [
                  Icon(
                    p.id == currentProject?.id
                        ? Icons.check_circle
                        : Icons.description_outlined,
                    size: 14,
                    color: p.id == currentProject?.id
                        ? BuilderTheme.accent
                        : fgMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p.displayName,
                      style: TextStyle(
                        color: fg,
                        fontSize: 12,
                        fontWeight: p.id == currentProject?.id
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
          border: Border.all(color: border),
          color: panelRaised,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_open, size: 13, color: fgMuted),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                currentProject?.displayName ?? 'New project',
                style: TextStyle(color: fg, fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 16, color: fgMuted),
          ],
        ),
      ),
    );
  }
}
