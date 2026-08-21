// Properties panel — readback for the selected node plus a light architecture
// tweak surface (T8).
//
// Shows the selected node's type, id, and key fields (content, label, cell,
// placeholder). Node fields are read-only — the IR is immutable data, so node
// edits go through the prompt (describe the change, regenerate). But the
// architecture annotation (which state pattern backs each feature) is tweaked
// right here: swap Riverpod<->BLoC and the document is re-annotated and
// re-rendered, no prompt round-trip required. This panel answers
// "what is this node, and how is it wired?" — the inspector counterpart to the
// component library.

import 'package:flutter/material.dart';

import '../ir/ir.dart';
import 'app_theme.dart';

class PropertiesPanel extends StatefulWidget {
  final String? selectedNodeId;
  final PApp? parsed;
  final void Function(App)? onReannotate;

  const PropertiesPanel({
    super.key,
    required this.selectedNodeId,
    required this.parsed,
    this.onReannotate,
  });

  @override
  State<PropertiesPanel> createState() => _PropertiesPanelState();
}

class _PropertiesPanelState extends State<PropertiesPanel> {
  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);

    // Find the selected node in the IR tree.
    final node = widget.selectedNodeId != null && widget.parsed != null
        ? _findNode(widget.parsed!.app.root.k, widget.selectedNodeId!)
        : null;
    final arch = widget.parsed?.app.architecture;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border))),
          child: Row(
            children: [
              Icon(Icons.tune_outlined, size: 14, color: fgMuted),
              const SizedBox(width: 8),
              Text(
                'Properties',
                style: TextStyle(color: fgMuted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5),
              ),
            ],
          ),
        ),
        Expanded(
          child: node == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Select a node to see its properties.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: fgFaint.withValues(alpha: 0.5), fontSize: 11),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    _prop('Type', Ir.kindName(node.k), fg, fgMuted, border),
                    _prop('ID', node.id, fg, fgMuted, border),
                    ..._nodeProps(node.k, fg, fgMuted, border),
                    if (arch != null) ...[
                      const SizedBox(height: 16),
                      _architectureSection(arch, fg, fgMuted, border, fgFaint),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        'Node edits: describe the change in the prompt and regenerate.',
                        style: TextStyle(color: fgFaint, fontSize: 10),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  /// The architecture tweak surface — one row per feature, each with a swap
  /// button that toggles Riverpod<->BLoC. Tapping re-annotates the document and
  /// notifies the parent to re-render.
  Widget _architectureSection(
    Architecture arch,
    Color fg,
    Color fgMuted,
    Color border,
    Color fgFaint,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_tree_outlined, size: 13, color: fgMuted),
              const SizedBox(width: 6),
              Text(
                'ARCHITECTURE',
                style: TextStyle(
                  color: fgMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Primary: ${arch.primary}',
            style: TextStyle(color: fgFaint, fontSize: 10),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < arch.patterns.length; i++)
            _patternRow(arch, i, fg, fgMuted, border),
        ],
      ),
    );
  }

  Widget _patternRow(Architecture arch, int index, Color fg, Color fgMuted, Color border) {
    final p = arch.patterns[index];
    final isBloc = p.pattern == 'bloc';
    final (next, nextLabel) = isBloc ? ('riverpod', 'Riverpod') : ('bloc', 'BLoC');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isBloc ? BuilderTheme.accent : BuilderTheme.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.feature,
                    style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
                Text(p.pattern,
                    style: TextStyle(color: fgMuted, fontSize: 10)),
              ],
            ),
          ),
          SizedBox(
            height: 24,
            child: OutlinedButton(
              onPressed: () => _swapPattern(index, next),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                textStyle: const TextStyle(fontSize: 10),
                side: BorderSide(color: border),
              ),
              child: Text('→ $nextLabel'),
            ),
          ),
        ],
      ),
    );
  }

  /// Toggle feature [index] to [nextPattern], rebuild the annotation, and notify
  /// the parent. The parent re-parses and re-renders — no LLM round-trip.
  void _swapPattern(int index, String nextPattern) {
    final app = widget.parsed?.app;
    if (app == null) return;
    final arch = app.architecture;
    if (arch == null) return;

    final patterns = [
      for (var i = 0; i < arch.patterns.length; i++)
        i == index
            ? PatternRef(
                feature: arch.patterns[i].feature,
                pattern: nextPattern,
                reason: arch.patterns[i].reason,
              )
            : arch.patterns[i],
    ];
    final usesBloc = patterns.any((p) => p.pattern == 'bloc');
    final rebuilt = Architecture(
      primary: usesBloc ? 'bloc' : 'riverpod',
      patterns: patterns,
      packages: arch.packages,
    );
    widget.onReannotate?.call(Ir.withArchitecture(app, rebuilt));
  }

  List<Widget> _nodeProps(NodeKind k, Color fg, Color fgMuted, Color border) {
    switch (k) {
      case NText(content: final c):
        return [_prop('Content', c, fg, fgMuted, border)];
      case NButton(label: final l):
        return [_prop('Label', l, fg, fgMuted, border)];
      case NInput(cell: final cell, placeholder: final p):
        return [
          _prop('Cell', cell, fg, fgMuted, border),
          _prop('Placeholder', p, fg, fgMuted, border),
        ];
      case NImg(src: final s, alt: final a):
        return [
          _prop('Source', s, fg, fgMuted, border),
          _prop('Alt', a, fg, fgMuted, border),
        ];
      case NStack(dir: final d, gap: final g):
        return [
          _prop('Direction', d.name, fg, fgMuted, border),
          _prop('Gap', g.name, fg, fgMuted, border),
        ];
      case NGrid(cols: final c, gap: final g):
        return [
          _prop('Columns', c.name, fg, fgMuted, border),
          _prop('Gap', g.name, fg, fgMuted, border),
        ];
      case NScreen(at: final a):
        return [_prop('Route cell', a, fg, fgMuted, border)];
      case NEach(src: final s):
        return [_prop('Source cell', s, fg, fgMuted, border)];
      case NPath():
        return [_prop('Path', '${k.cmds.length} commands', fg, fgMuted, border)];
      case NIf(predicate: final pred, kids: final kids):
        return [
          _prop('Predicate', pred, fg, fgMuted, border),
          _prop('Kids', '${kids.length} child(ren)', fg, fgMuted, border),
        ];
    }
  }

  Widget _prop(String label, String value, Color fg, Color fgMuted, Color border) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: fgMuted, fontSize: 10, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: border),
            ),
            child: Text(
              value,
              style: TextStyle(color: fg, fontSize: 11),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Finds a node by id in the IR tree.
  Node? _findNode(NodeKind k, String id) {
    // Walk the tree looking for a matching id.
    Node? found;
    void walk(NodeKind node, String nodeId) {
      if (found != null) return;
      if (nodeId == id) {
        found = Node(nodeId, node);
        return;
      }
      switch (node) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k, c.id);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(k, ''); // Root id is in the Node wrapper, not the kind.
    return found;
  }
}
