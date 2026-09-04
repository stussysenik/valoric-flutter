// The command palette — "a system to pull out what you need." A super-app has
// too many nodes, files, routes, and ledger steps to scroll through, so this is
// the single search-and-jump surface: Ctrl/Cmd+K (or the top-bar glyph) opens a
// modal that indexes every navigable thing and filters it as you type. Enter runs
// the target's jump — select a node, teleport to a route, reopen a ledger step.
//
// The target list is built once per open from live state (graph, parsed routes,
// interaction ledger), so it always reflects the current document — there is no
// second index to drift from the truth.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../eval/eval.dart';
import '../../eval/history.dart';
import '../../ir/ir.dart';
import '../app_theme.dart';
import 'architecture_graph.dart';

/// The kind of thing a palette row jumps to — drives the icon + color.
enum PaletteCategory { node, file, route, history }

class PaletteTarget {
  final String title;
  final String subtitle;
  final PaletteCategory category;
  final IconData icon;
  final VoidCallback run;

  const PaletteTarget({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.run,
  });
}

/// All the navigable targets in the current session, derived from live state.
/// [onSelectNode] highlights across the three surfaces; [onTeleport] jumps the
/// router; [onJumpHistory] rewires the ledger. Built fresh on each open.
List<PaletteTarget> buildTargets({
  required ArchitectureGraph graph,
  required PApp? parsed,
  required Rt? rt,
  required RtHistory? history,
  required void Function(String nodeId) onSelectNode,
  required void Function(String viewId) onTeleport,
  required void Function(int index) onJumpHistory,
}) {
  final out = <PaletteTarget>[];

  // Every architecture node + the files that realize it.
  for (final n in graph.nodes) {
    out.add(PaletteTarget(
      title: n.title,
      subtitle: '${n.col.title} · ${n.subtitle}',
      category: PaletteCategory.node,
      icon: Icons.adjust,
      run: () => onSelectNode(n.id),
    ));
    for (final f in n.files) {
      out.add(PaletteTarget(
        title: f.split('/').last,
        subtitle: '${n.col.title} · $f',
        category: PaletteCategory.file,
        icon: Icons.data_object_outlined,
        run: () => onSelectNode(n.id),
      ));
    }
  }

  // Every route the parsed app's routers expose — teleport targets.
  if (parsed != null) {
    final seen = <String>{};
    void walk(NodeKind k) {
      switch (k) {
        case NScreen(kids: final kids):
          for (final c in kids) {
            if (seen.add(c.id)) {
              out.add(PaletteTarget(
                title: c.id,
                subtitle: 'route · ${Ir.firstText(c.k) ?? c.id}',
                category: PaletteCategory.route,
                icon: Icons.alt_route,
                run: () => onTeleport(c.id),
              ));
            }
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(parsed.app.root.k);
  }

  // Every step of the interaction ledger — time-travel targets.
  final h = history;
  if (h != null) {
    for (var i = 0; i < h.steps.length; i++) {
      out.add(PaletteTarget(
        title: h.steps[i].label,
        subtitle: 'ledger step ${i + 1} of ${h.steps.length}',
        category: PaletteCategory.history,
        icon: Icons.history_toggle_off,
        run: () => onJumpHistory(i),
      ));
    }
  }

  return out;
}

/// The modal shell. Owns the query, the filtered list, and keyboard nav
/// (arrows + Enter). Pure UI — the work is in [buildTargets].
class CommandPalette extends StatefulWidget {
  final List<PaletteTarget> targets;
  const CommandPalette({super.key, required this.targets});

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  int _cursor = 0;
  List<PaletteTarget> _results = const [];

  @override
  void initState() {
    super.initState();
    _results = widget.targets;
    // Auto-focus the field on open so the first keystroke lands there.
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    final query = q.trim().toLowerCase();
    setState(() {
      _results = query.isEmpty
          ? widget.targets
          : widget.targets
              .where((t) =>
                  t.title.toLowerCase().contains(query) ||
                  t.subtitle.toLowerCase().contains(query))
              .toList();
      _cursor = _results.isEmpty ? 0 : _cursor.clamp(0, _results.length - 1);
    });
  }

  void _run(int i) {
    if (i < 0 || i >= _results.length) return;
    Navigator.of(context).pop();
    _results[i].run();
  }

  void _onKey(KeyEvent e) {
    if (e is! KeyDownEvent) return;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        setState(() => _cursor =
            _results.isEmpty ? 0 : (_cursor + 1) % _results.length);
      case LogicalKeyboardKey.arrowUp:
        setState(() => _cursor = _results.isEmpty
            ? 0
            : (_cursor - 1 + _results.length) % _results.length);
      case LogicalKeyboardKey.enter:
        _run(_cursor);
      case LogicalKeyboardKey.escape:
        Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          margin: const EdgeInsets.only(top: 80),
          width: 520,
          constraints: const BoxConstraints(maxHeight: 440),
          decoration: BoxDecoration(
            color: BuilderTheme.panelBgOf(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 30,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _searchField(fg, fgMuted),
              const Divider(height: 1),
              Flexible(child: _list(fg, fgMuted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchField(Color fg, Color fgMuted) {
    return KeyboardListener(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: fgMuted),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: _onChanged,
                style: TextStyle(color: fg, fontSize: 14),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Jump to node, file, route, or ledger step…',
                  hintStyle: TextStyle(color: fgMuted, fontSize: 14),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: fgMuted.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text('ESC',
                  style: TextStyle(
                      color: fgMuted, fontSize: 10, fontFamily: 'monospace')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(Color fg, Color fgMuted) {
    if (_results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text('no matches',
            style: TextStyle(color: fgMuted, fontSize: 13)),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: _results.length,
      itemBuilder: (context, i) {
        final t = _results[i];
        final selected = i == _cursor;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Material(
            color: selected
                ? BuilderTheme.accent.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              onTap: () => _run(i),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    Icon(t.icon, size: 15, color: _catColor(t.category)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: fg,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          Text(t.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  TextStyle(color: fgMuted, fontSize: 11)),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(Icons.keyboard_return,
                          size: 14, color: BuilderTheme.accent),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _catColor(PaletteCategory c) => switch (c) {
        PaletteCategory.node => ArchColumn.gui.color,
        PaletteCategory.file => ArchColumn.patterns.color,
        PaletteCategory.route => BuilderTheme.accent,
        PaletteCategory.history => ArchColumn.kernel.color,
      };
}
