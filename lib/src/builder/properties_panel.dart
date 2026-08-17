// Properties panel — readback for the selected node.
//
// Shows the selected node's type, id, and key fields (content, label, cell,
// placeholder). Read-only for now — the IR is immutable data, so edits go
// through the prompt (describe the change, regenerate). This panel answers
// "what is this node?" — the inspector counterpart to the component library.

import 'package:flutter/material.dart';

import '../ir/ir.dart';
import 'app_theme.dart';

class PropertiesPanel extends StatelessWidget {
  final String? selectedNodeId;
  final PApp? parsed;

  const PropertiesPanel({super.key, required this.selectedNodeId, required this.parsed});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    // Find the selected node in the IR tree.
    final node = selectedNodeId != null && parsed != null
        ? _findNode(parsed!.app.root.k, selectedNodeId!)
        : null;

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
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        'To edit: describe the change in the prompt and regenerate.',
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
              NScreen(kids: final kids):
          for (final c in kids) {
            walk(c.k, c.id);
          }
        case NText() || NButton() || NInput() || NImg() || NPath():
          break;
      }
    }

    walk(k, ''); // Root id is in the Node wrapper, not the kind.
    return found;
  }
}
