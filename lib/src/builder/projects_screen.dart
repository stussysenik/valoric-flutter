// Projects Screen — the hub. Every generated app is a project, and this is
// where you land to see them all, create new ones, and jump back in.
//
// Design: A clean list/grid with rich project cards showing the generated app
// preview, cell/node count, last activity, and quick actions. Sort by recent.
// Empty state is an invitation, not an error.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../ir/parse.dart';
import '../ir/ir.dart' show PApp, PRefusal;
import 'builder_screen.dart';
import 'design_tokens.dart';
import 'motion.dart';
import 'project_store.dart';
import 'saas/workspace_store_stub.dart' if (dart.library.html) 'saas/workspace_store.dart';

/// The projects hub — list, create, open, delete.
class ProjectsScreen extends StatefulWidget {
  final Generator generator;
  final ProjectStore store;
  final SaasWorkspaceStore? saasStore;

  const ProjectsScreen({
    super.key,
    required this.generator,
    required this.store,
    this.saasStore,
  });


  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String _query = '';
  _SortMode _sort = _SortMode.recent;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChange);
    super.dispose();
  }

  void _onStoreChange() {
    if (mounted) setState(() {});
  }

  List<Project> get _filtered {
    var projects = widget.store.projects.toList();
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      projects = projects
          .where((p) =>
              p.displayName.toLowerCase().contains(q) ||
              p.prompt.toLowerCase().contains(q))
          .toList();
    }
    switch (_sort) {
      case _SortMode.recent:
        projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case _SortMode.name:
        projects.sort((a, b) => a.displayName.compareTo(b.displayName));
      case _SortMode.oldest:
        projects.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    }
    return projects;
  }

  void _createProject() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _NewProjectScreen(
          generator: widget.generator,
          store: widget.store,
        ),
      ),
    );
  }

  void _openProject(Project project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BuilderScreen(
          generator: widget.generator,
          initialRawJson: project.rawJson,
          initialPrompt: project.prompt,
          projectStore: widget.store,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final projects = _filtered;

    return Column(
      children: [
        _ProjectsHeader(
          query: _query,
          onQueryChanged: (q) => setState(() => _query = q),
          sort: _sort,
          onSortChanged: (s) => setState(() => _sort = s),
          onCreate: _createProject,
          projectCount: projects.length,
        ),
        Expanded(
          child: projects.isEmpty
              ? _EmptyProjects(
                  hasQuery: _query.isNotEmpty,
                  onCreate: _createProject,
                  onClearQuery:
                      _query.isEmpty ? null : () => setState(() => _query = ''),
                )
              : _ProjectGrid(
                  projects: projects,
                  onOpen: _openProject,
                  onDelete: (id) => widget.store.remove(id),
                ),
        ),
      ],
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _ProjectsHeader extends StatelessWidget {
  final String query;
  final ValueChanged<String> onQueryChanged;
  final _SortMode sort;
  final ValueChanged<_SortMode> onSortChanged;
  final VoidCallback onCreate;
  final int projectCount;

  const _ProjectsHeader({
    required this.query,
    required this.onQueryChanged,
    required this.sort,
    required this.onSortChanged,
    required this.onCreate,
    required this.projectCount,
  });

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgMuted = ValoricColors.fgMutedOf(context);
    final border = ValoricColors.borderOf(context);
    final accent = ValoricColors.accentOf(context);
    final panelRaised = ValoricColors.panelRaisedOf(context);

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      child: Column(
        children: [
          // Title row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Text(
                  'Projects',
                  style: TextStyle(
                    color: fg,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: panelRaised,
                    borderRadius: BorderRadius.circular(ValoricRadius.pill),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    '$projectCount',
                    style: TextStyle(
                      color: fgMuted,
                      fontSize: ValoricType.caption,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                // Create button
                SpringPress(
                  onTap: onCreate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(ValoricRadius.sm),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, size: 15, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          'New Project',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Search + sort row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                // Search
                Expanded(
                  child: Container(
                    height: 32,
                    decoration: BoxDecoration(
                      color: panelRaised,
                      borderRadius: BorderRadius.circular(ValoricRadius.sm),
                      border: Border.all(color: border),
                    ),
                    child: TextField(
                      onChanged: onQueryChanged,
                      style: TextStyle(color: fg, fontSize: ValoricType.caption),
                      decoration: InputDecoration(
                        hintText: 'Search projects…',
                        hintStyle: TextStyle(
                          color: ValoricColors.fgFaintOf(context),
                          fontSize: ValoricType.caption,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          size: 16,
                          color: ValoricColors.fgFaintOf(context),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 32,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Sort dropdown
                _SortButton(
                  current: sort,
                  onChanged: onSortChanged,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  final _SortMode current;
  final ValueChanged<_SortMode> onChanged;

  const _SortButton({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgMuted = ValoricColors.fgMutedOf(context);
    final border = ValoricColors.borderOf(context);
    final panelRaised = ValoricColors.panelRaisedOf(context);

    return PopupMenuButton<_SortMode>(
      onSelected: onChanged,
      offset: const Offset(0, 36),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ValoricRadius.md),
        side: BorderSide(color: border),
      ),
      color: panelRaised,
      itemBuilder: (context) => [
        _sortItem(_SortMode.recent, 'Most recent', Icons.schedule),
        _sortItem(_SortMode.name, 'Name (A-Z)', Icons.sort_by_alpha),
        _sortItem(_SortMode.oldest, 'Oldest first', Icons.history),
      ],
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: panelRaised,
          borderRadius: BorderRadius.circular(ValoricRadius.sm),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sort, size: 14, color: fgMuted),
            const SizedBox(width: 6),
            Text(
              current.label,
              style: TextStyle(color: fg, fontSize: ValoricType.caption),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 14, color: fgMuted),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<_SortMode> _sortItem(
      _SortMode mode, String label, IconData icon) {
    final isSelected = mode == current;
    return PopupMenuItem(
      value: mode,
      child: Builder(
        builder: (context) => Row(
          children: [
            Icon(icon, size: 14,
                color: isSelected
                    ? ValoricColors.accentOf(context)
                    : ValoricColors.fgMutedOf(context)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: ValoricType.caption,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? ValoricColors.accentOf(context)
                    : ValoricColors.fgOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Project Grid ────────────────────────────────────────────────────────────

class _ProjectGrid extends StatelessWidget {
  final List<Project> projects;
  final void Function(Project) onOpen;
  final void Function(String id) onDelete;

  const _ProjectGrid({
    required this.projects,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 900
            ? 3
            : constraints.maxWidth > 600
                ? 2
                : 1;
        return GridView.builder(
          padding: const EdgeInsets.all(20),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          itemCount: projects.length,
          itemBuilder: (context, i) {
            return Entrance(
              delay: Duration(milliseconds: i * 40),
              child: _ProjectCard(
                project: projects[i],
                onOpen: () => onOpen(projects[i]),
                onDelete: () => onDelete(projects[i].id),
              ),
            );
          },
        );
      },
    );
  }
}

// ── Project Card ────────────────────────────────────────────────────────────

class _ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.project,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgFaint = ValoricColors.fgFaintOf(context);
    final border = ValoricColors.borderOf(context);
    final accent = ValoricColors.accentOf(context);

    return SpringPress(
      onTap: onOpen,
      child: Container(
        decoration: BoxDecoration(
          color: ValoricColors.panelOf(context),
          borderRadius: BorderRadius.circular(ValoricRadius.lg),
          border: Border.all(color: border),
          boxShadow: ValoricElevation.card(Theme.of(context).brightness),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Preview / color bar
            Container(
              height: 4,
              color: accent.withValues(alpha: 0.6),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + actions row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            project.displayName,
                            style: TextStyle(
                              color: fg,
                              fontSize: ValoricType.body,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Status badge
                        _StatusBadge(status: project.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Prompt preview
                    Expanded(
                      child: Text(
                        project.prompt,
                        style: TextStyle(
                          color: fgFaint,
                          fontSize: ValoricType.caption,
                          height: ValoricType.relaxed,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Meta row
                    Row(
                      children: [
                        Icon(Icons.data_object_outlined,
                            size: 12, color: fgFaint),
                        const SizedBox(width: 4),
                        Text(
                          project.summary,
                          style: TextStyle(
                            color: fgFaint,
                            fontSize: ValoricType.micro,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatDate(project.updatedAt),
                          style: TextStyle(
                            color: fgFaint,
                            fontSize: ValoricType.micro,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.month}/${dt.day}';
  }
}

class _StatusBadge extends StatelessWidget {
  final GenerationStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label, icon) = switch (status) {
      GenerationStatus.ready => (
          ValoricColors.successOf(context),
          'Ready',
          Icons.check_circle_outline,
        ),
      GenerationStatus.refused => (
          ValoricColors.warningOf(context),
          'Refused',
          Icons.warning_amber_outlined,
        ),
      GenerationStatus.error => (
          ValoricColors.errorOf(context),
          'Error',
          Icons.error_outline,
        ),
      GenerationStatus.generating => (
          ValoricColors.accentOf(context),
          'Generating',
          Icons.autorenew,
        ),
      _ => (
          ValoricColors.fgFaintOf(context),
          'Unknown',
          Icons.help_outline,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(ValoricRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: ValoricType.micro,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty State ─────────────────────────────────────────────────────────────

class _EmptyProjects extends StatelessWidget {
  final bool hasQuery;
  final VoidCallback onCreate;
  final VoidCallback? onClearQuery;

  const _EmptyProjects({
    required this.hasQuery,
    required this.onCreate,
    this.onClearQuery,
  });

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgFaint = ValoricColors.fgFaintOf(context);
    final accent = ValoricColors.accentOf(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasQuery ? Icons.search_off : Icons.auto_awesome_outlined,
            size: 40,
            color: fgFaint.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            hasQuery ? 'No projects match' : 'Generate your first app',
            style: TextStyle(
              color: fg,
              fontSize: ValoricType.title,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasQuery
                ? 'Try a different search term.'
                : 'Describe what you want to build and watch it come to life.',
            style: TextStyle(color: fgFaint, fontSize: ValoricType.body),
          ),
          const SizedBox(height: 20),
          if (hasQuery && onClearQuery != null)
            SpringPress(
              onTap: onClearQuery,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: ValoricColors.panelRaisedOf(context),
                  borderRadius: BorderRadius.circular(ValoricRadius.sm),
                  border: Border.all(color: ValoricColors.borderOf(context)),
                ),
                child: Text(
                  'Clear search',
                  style: TextStyle(color: fg, fontSize: ValoricType.caption),
                ),
              ),
            )
          else
            SpringPress(
              onTap: onCreate,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(ValoricRadius.sm),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 15, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'New Project',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: ValoricType.body,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── New Project Screen ──────────────────────────────────────────────────────

class _NewProjectScreen extends StatefulWidget {
  final Generator generator;
  final ProjectStore store;

  const _NewProjectScreen({
    required this.generator,
    required this.store,
  });

  @override
  State<_NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<_NewProjectScreen> {
  final _controller = TextEditingController();
  bool _generating = false;
  String? _error;

  static const _examples = [
    ('Landing page', 'A landing page for a note-taking app called Fleet'),
    ('Analytics', 'An analytics dashboard with charts and KPI cards'),
    ('Kanban', 'A kanban board for project tracking with columns'),
    ('E-commerce', 'An ecommerce store with product cards and a cart'),
  ];

  @override
  void initState() {
    super.initState();
    _controller.text = _examples[0].$2;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final generated = await widget.generator.generate(Prompt(text));
      final parsed = parseApp(generated.json);
      if (!mounted) return;
      switch (parsed) {
        case PApp(app: _):
          widget.store.create(
            name: '',
            prompt: text,
            rawJson: generated.json,
          );
          if (mounted) Navigator.of(context).pop();
        case PRefusal(refusal: final r):
          setState(() {
            _generating = false;
            _error = 'Gate ${r.gate} at "${r.path}": ${r.msg}';
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgMuted = ValoricColors.fgMutedOf(context);
    final fgFaint = ValoricColors.fgFaintOf(context);
    final border = ValoricColors.borderOf(context);
    final panelRaised = ValoricColors.panelRaisedOf(context);
    final accent = ValoricColors.accentOf(context);

    return Scaffold(
      backgroundColor: ValoricColors.bgOf(context),
      body: Column(
        children: [
          // Top bar
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                SpringPress(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.arrow_back, size: 18, color: fgMuted),
                ),
                const SizedBox(width: 12),
                Text(
                  'New Project',
                  style: TextStyle(
                    color: fg,
                    fontSize: ValoricType.subtitle,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SpringPress(
                  onTap: _generating ? null : _generate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: _generating
                          ? accent.withValues(alpha: 0.5)
                          : accent,
                      borderRadius: BorderRadius.circular(ValoricRadius.sm),
                    ),
                    child: _generating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Generate',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: ValoricType.caption,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
          // Prompt input area
          Expanded(
            child: Center(
              child: SizedBox(
                width: 600,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Describe your app',
                        style: TextStyle(
                          color: fg,
                          fontSize: ValoricType.headline,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Be specific — mention the data model, screens, and '
                        'interactions. Detailed prompts produce richer apps.',
                        style: TextStyle(
                          color: fgMuted,
                          fontSize: ValoricType.body,
                          height: ValoricType.relaxed,
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Prompt field
                      Container(
                        decoration: BoxDecoration(
                          color: panelRaised,
                          borderRadius:
                              BorderRadius.circular(ValoricRadius.md),
                          border: Border.all(color: border),
                        ),
                        child: TextField(
                          controller: _controller,
                          maxLines: 6,
                          style: TextStyle(
                            color: fg,
                            fontSize: ValoricType.body,
                            height: ValoricType.relaxed,
                          ),
                          decoration: InputDecoration(
                            hintText: 'A project management tool with…',
                            hintStyle: TextStyle(
                              color: fgFaint.withValues(alpha: 0.5),
                              fontSize: ValoricType.body,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      // Examples
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _examples.map((ex) {
                          return SpringPress(
                            onTap: () =>
                                _controller.text = ex.$2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: panelRaised,
                                borderRadius:
                                    BorderRadius.circular(ValoricRadius.pill),
                                border: Border.all(color: border),
                              ),
                              child: Text(
                                ex.$1,
                                style: TextStyle(
                                  color: fgMuted,
                                  fontSize: ValoricType.micro,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      // Error
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ValoricColors.errorSubtleOf(context),
                            borderRadius:
                                BorderRadius.circular(ValoricRadius.sm),
                            border: Border.all(
                                color: ValoricColors.errorOf(context)
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline,
                                  size: 14,
                                  color: ValoricColors.errorOf(context)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: ValoricColors.errorOf(context),
                                    fontSize: ValoricType.caption,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sort Mode ───────────────────────────────────────────────────────────────

enum _SortMode {
  recent('Recent'),
  name('Name'),
  oldest('Oldest');

  final String label;
  const _SortMode(this.label);
}
