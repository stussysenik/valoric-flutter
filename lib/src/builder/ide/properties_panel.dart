// The right inspector — the properties of the selected architecture node. This
// is the screenshot's right panel: the node's title, its "law" (the invariant
// it carries), the files that realize it, its graph relations, and — for the app
// root — the pubspec metadata (version, sdk, dependencies, assets). When nothing
// is selected it shows the project overview.
//
// It reads the same graph record the canvas paints and the tree lists, so the
// three surfaces always agree on what "selected" means.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'architecture_graph.dart';
import 'valoric_graph.dart';

class PropertiesPanel extends StatelessWidget {
  final String? selectedNodeId;

  const PropertiesPanel({super.key, required this.selectedNodeId});

  @override
  Widget build(BuildContext context) {
    final graph = valoricGraph;
    final node = selectedNodeId == null ? null : graph.node(selectedNodeId!);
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
                : _NodeDetails(node: node, fg: fg, fgMuted: fgMuted, border: border),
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

  const _NodeDetails({
    required this.node,
    required this.fg,
    required this.fgMuted,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    final graph = valoricGraph;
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
              Text(node.title,
                  style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(node.subtitle, style: TextStyle(color: fgMuted, fontSize: 12)),
            ],
          ),
        ),
        if (node.law.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SectionHeader('Law'),
          const SizedBox(height: 6),
          Text(node.law, style: TextStyle(color: fgMuted, fontSize: 12, height: 1.5)),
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

class _RelationRow extends StatelessWidget {
  final String nodeId;
  final String label;
  final Color fgMuted;
  const _RelationRow(this.nodeId, this.label, this.fgMuted);

  @override
  Widget build(BuildContext context) {
    final n = valoricGraph.node(nodeId);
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
