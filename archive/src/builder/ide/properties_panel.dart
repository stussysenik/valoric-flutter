// The right inspector — the editable properties of the selected architecture
// node. Title, subtitle, and the node's "law" (its invariant) are live text
// fields: editing one pushes a new graph up through [GraphScope], which rebinds
// the canvas, the file tree, the status bar, and the command palette in lockstep
// — the "one model, many views" invariant holds for edits, not just reads.
//
// Structural fields (the files that realize a node, its graph relations, its
// column/rank) stay read-only here; they're the graph's skeleton, not copy.
//
// The project overview (no selection) is the pubspec metadata — version, sdk,
// dependencies, assets.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'architecture_graph.dart';
import 'graph_scope.dart';

class PropertiesPanel extends StatefulWidget {
  final String? selectedNodeId;

  const PropertiesPanel({super.key, required this.selectedNodeId});

  @override
  State<PropertiesPanel> createState() => _PropertiesPanelState();
}

class _PropertiesPanelState extends State<PropertiesPanel> {
  // Edit drafts. Re-seeded whenever the selected node *identity* changes (not on
  // every keystroke) so switching nodes doesn't carry over stale text.
  // Which node id the drafts are currently seeded from. Tracked so an in-place
  // edit (which rebinds the scope) does NOT re-seed and clobber the text being
  // typed — only a real selection change re-seeds.
  String? _seededId;
  late TextEditingController _title;
  late TextEditingController _subtitle;
  late TextEditingController _law;

  @override
  void initState() {
    super.initState();
    // Controllers start empty — the scope can't be read in initState (the
    // element isn't registered as a dependency yet). didChangeDependencies seeds
    // them; it runs once right after initState and again whenever the scope or
    // the selection changes.
    _title = TextEditingController();
    _subtitle = TextEditingController();
    _law = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.selectedNodeId == _seededId) return;
    _seededId = widget.selectedNodeId;
    _seedFromSelection();
  }

  @override
  void didUpdateWidget(PropertiesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Selection identity changed — re-seed. (If it didn't, the keystroke-driven
    // scope rebind already no-op'd above, preserving the in-progress edit.)
    if (widget.selectedNodeId != oldWidget.selectedNodeId) {
      _seededId = widget.selectedNodeId;
      _seedFromSelection();
    }
  }

  void _seedFromSelection() {
    final id = widget.selectedNodeId;
    if (id == null) return;
    final node = GraphScope.of(context).node(id);
    _title.text = node?.title ?? '';
    _subtitle.text = node?.subtitle ?? '';
    _law.text = node?.law ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _law.dispose();
    super.dispose();
  }

  // Push an edited node back into the shared graph. The scope rebinds; every
  // projection repaints. We commit on every change so the canvas live-previews
  // the rename — cheap, and the ledger is the undo path if it ever matters.
  void _commit(ArchNode Function(ArchNode) edit) {
    final id = widget.selectedNodeId;
    if (id == null) return;
    final node = GraphScope.of(context).node(id);
    if (node == null) return;
    GraphScope.update(context, GraphScope.of(context).withNode(edit(node)));
  }

  @override
  Widget build(BuildContext context) {
    final graph = GraphScope.of(context);
    final node =
        widget.selectedNodeId == null ? null : graph.node(widget.selectedNodeId!);
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      width: 268,
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Icon(Icons.tune, size: 15, color: BuilderTheme.accent),
                const SizedBox(width: 8),
                Text(
                  'Properties',
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: node == null
                ? _ProjectOverview(fg: fg, fgMuted: fgMuted)
                : _NodeDetails(
                    node: node,
                    fg: fg,
                    fgMuted: fgMuted,
                    border: border,
                    title: _title,
                    subtitle: _subtitle,
                    law: _law,
                    onTitle: (v) => _commit((n) => n.copyWith(title: v)),
                    onSubtitle: (v) => _commit((n) => n.copyWith(subtitle: v)),
                    onLaw: (v) => _commit((n) => n.copyWith(law: v)),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NodeDetails extends StatelessWidget {
  final ArchNode node;
  final Color fg;
  final Color fgMuted;
  final Color border;
  final TextEditingController title;
  final TextEditingController subtitle;
  final TextEditingController law;
  final ValueChanged<String> onTitle;
  final ValueChanged<String> onSubtitle;
  final ValueChanged<String> onLaw;

  const _NodeDetails({
    required this.node,
    required this.fg,
    required this.fgMuted,
    required this.border,
    required this.title,
    required this.subtitle,
    required this.law,
    required this.onTitle,
    required this.onSubtitle,
    required this.onLaw,
  });

  @override
  Widget build(BuildContext context) {
    final graph = GraphScope.of(context);
    final inbound = graph.edges.where((e) => e.to == node.id).toList();
    final outbound = graph.edges.where((e) => e.from == node.id).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Title + column color pill.
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: BuilderTheme.panelRaisedOf(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: node.col.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  node.col.title,
                  style: TextStyle(
                    color: node.col.color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _Editable(
                controller: title,
                onChanged: onTitle,
                style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              _Editable(
                controller: subtitle,
                onChanged: onSubtitle,
                style: TextStyle(color: fgMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        if (node.law.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SectionHeader('Law'),
          const SizedBox(height: 6),
          _Editable(
            controller: law,
            onChanged: onLaw,
            style: TextStyle(color: fgMuted, fontSize: 12, height: 1.5),
            maxLines: 4,
          ),
        ],
        if (node.files.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionHeader('Files'),
          const SizedBox(height: 6),
          for (final f in node.files)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.data_object_outlined, size: 13, color: fgMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      f.split('/').last,
                      style: TextStyle(color: fg, fontSize: 12, fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (inbound.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionHeader('Reads from'),
          const SizedBox(height: 6),
          for (final e in inbound) _RelationRow(e.from, e.label, fgMuted),
        ],
        if (outbound.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionHeader('Feeds'),
          const SizedBox(height: 6),
          for (final e in outbound) _RelationRow(e.to, e.label, fgMuted),
        ],
      ],
    );
  }
}

// A TextField that looks like body text until you focus it — no border, no
// chrome, inherits the inspector's colour. On blur it looks identical to the
// read-only text it replaced, so the surface stays calm; the edit is in the
// focus ring + caret. Commits on every change so the canvas live-previews.
class _Editable extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final TextStyle style;
  final int maxLines;

  const _Editable({
    required this.controller,
    required this.onChanged,
    required this.style,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLines: maxLines,
      style: style,
      decoration: const InputDecoration(
        isDense: true,
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}

class _RelationRow extends StatelessWidget {
  final String nodeId;
  final String label;
  final Color fgMuted;
  const _RelationRow(this.nodeId, this.label, this.fgMuted);

  @override
  Widget build(BuildContext context) {
    final n = GraphScope.of(context).node(nodeId);
    if (n == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: n.col.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(color: fgMuted, fontSize: 12),
                children: [
                  TextSpan(
                      text: n.title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: label.isEmpty ? '' : '  $label'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: BuilderTheme.fgFaintOf(context),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      ),
    );
  }
}

/// Project overview when no node is selected — the screenshot's default right
/// panel: name, version, sdk, dependencies, assets.
class _ProjectOverview extends StatelessWidget {
  final Color fg;
  final Color fgMuted;
  const _ProjectOverview({required this.fg, required this.fgMuted});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: BuilderTheme.panelRaisedOf(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: BuilderTheme.borderOf(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('valoric',
                  style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('the open-source substrate',
                  style: TextStyle(color: fgMuted, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _kv('version', '0.1.0'),
        const SizedBox(height: 12),
        _SectionHeader('SDK'),
        const SizedBox(height: 6),
        _kv('sdk', '^3.9.0'),
        _kv('flutter', '^3.41.0'),
        const SizedBox(height: 16),
        _SectionHeader('Dependencies'),
        const SizedBox(height: 6),
        _kv('crypto', '^3.0.6'),
        _kv('http', '^1.6.0'),
        _kv('shadcn_ui', '^0.56.1'),
        _kv('mix', '^2.1.0'),
        const SizedBox(height: 16),
        _SectionHeader('Assets'),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.data_object, size: 13, color: fgMuted),
            const SizedBox(width: 6),
            Text('todos.json',
                style: TextStyle(color: fg, fontSize: 12, fontFamily: 'monospace')),
          ],
        ),
      ],
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: Text(k, style: TextStyle(color: fgMuted, fontSize: 12)),
            ),
            Expanded(
              child: Text(v,
                  style: TextStyle(
                      color: fg, fontSize: 12, fontFamily: 'monospace')),
            ),
          ],
        ),
      );
}
