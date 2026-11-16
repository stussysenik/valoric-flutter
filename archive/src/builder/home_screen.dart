// The home screen — the entry point for managing multiple projects.
//
// A [Project] is a prompt + generated IR + metadata. The home screen lists
// all projects, lets you create new ones, open existing ones, and delete them.
// It replaces the old single-app flow with a multi-project workspace.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../builder/project_store.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'app_theme.dart';
import 'builder_screen.dart';

/// The home screen: a list of projects with create/open/delete actions.
class HomeScreen extends StatefulWidget {
  final Generator generator;
  final ProjectStore store;

  const HomeScreen({
    super.key,
    required this.generator,
    required this.store,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
        builder: (_) => BuilderScreen(generator: widget.generator),
      ),
    );
  }

  void _deleteProject(String id) {
    widget.store.remove(id);
  }

  @override
  Widget build(BuildContext context) {
    final projects = widget.store.projects;
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Scaffold(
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
                Text(
                  'Valoric',
                  style: TextStyle(
                    color: fg,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _createProject,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('New Project'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: projects.isEmpty
                ? _EmptyHome(
                    fgMuted: fgMuted,
                    fgFaint: fgFaint,
                    onCreate: _createProject,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: projects.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final p = projects[i];
                      return _ProjectCard(
                        project: p,
                        fg: fg,
                        fgMuted: fgMuted,
                        fgFaint: fgFaint,
                        panelRaised: panelRaised,
                        border: border,
                        onOpen: () => _openProject(p),
                        onDelete: () => _deleteProject(p.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  final Color fgMuted;
  final Color fgFaint;
  final VoidCallback onCreate;

  const _EmptyHome({
    required this.fgMuted,
    required this.fgFaint,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.folder_outlined, size: 48, color: fgFaint),
          const SizedBox(height: 16),
          Text(
            'No projects yet',
            style: TextStyle(
              color: fgMuted,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first project to generate an app from a prompt.',
            style: TextStyle(color: fgFaint, fontSize: 13),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Project'),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  final Color fg;
  final Color fgMuted;
  final Color fgFaint;
  final Color panelRaised;
  final Color border;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.project,
    required this.fg,
    required this.fgMuted,
    required this.fgFaint,
    required this.panelRaised,
    required this.border,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: panelRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.displayName,
                      style: TextStyle(
                        color: fg,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      project.summary,
                      style: TextStyle(
                        color: fgFaint,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(project.updatedAt),
                      style: TextStyle(
                        color: fgFaint,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: Icon(Icons.delete_outline, size: 18, color: fgFaint),
                onPressed: onDelete,
                tooltip: 'Delete project',
              ),
            ],
          ),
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
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

/// The new-project screen: enter a prompt and generate an app.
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

  static const _starterPrompt =
      'A project management tool with a kanban board, team directory, '
      'time tracking, analytics dashboard, tab navigation, realistic seed '
      'data, search, filters, and interactive actions.';

  @override
  void initState() {
    super.initState();
    _controller.text = _starterPrompt;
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
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Scaffold(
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
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.arrow_back, size: 16, color: fgMuted),
                  label: Text('Projects',
                      style: TextStyle(color: fgMuted, fontSize: 13)),
                ),
                const Spacer(),
                Text(
                  'New Project',
                  style: TextStyle(
                    color: fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 100,
                  child: FilledButton(
                    onPressed: _generating ? null : _generate,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      textStyle: const TextStyle(fontSize: 13),
                    ),
                    child: _generating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Generate'),
                  ),
                ),
              ],
            ),
          ),
          // Prompt input
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Describe the app you want to build',
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Be specific — mention the data model, screens, interactions, '
                    'and any features you need. Longer, more detailed prompts '
                    'produce richer apps.',
                    style: TextStyle(color: fgFaint, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: panelRaised,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: TextField(
                        controller: _controller,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: TextStyle(color: fg, fontSize: 13, height: 1.5),
                        decoration: InputDecoration(
                          hintText: 'Describe your app in plain language…',
                          hintStyle: TextStyle(
                              color: fgFaint.withValues(alpha: 0.5),
                              fontSize: 13,
                              height: 1.5),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: BuilderTheme.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: BuilderTheme.red.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        _error!,
                        style: TextStyle(
                            color: BuilderTheme.red, fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
