// The left sidebar — the project's own source as a file tree. This is the
// "Search files…" tree from the screenshot: every lib/src artifact the graph
// represents, grouped by directory, with a Dart glyph per file. Selecting a
// file highlights its graph node and inspector entry; the selection is owned by
// the parent so the three projections stay in sync.
//
// The tree reads the same node list the graph paints, so a file always maps to
// exactly one node — there is no second source of truth to drift.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'graph_scope.dart';

/// A file entry in the tree. [nodeId] links it to the graph node it realizes;
/// null for directory headers, which are grouping rows not graph nodes.
class FileEntry {
  final String name;
  final String path;
  final String? nodeId;
  final bool isDir;
  const FileEntry(this.name, this.path, {this.nodeId, this.isDir = false});
}

class FileTree extends StatelessWidget {
  final String? selectedNodeId;
  final ValueChanged<String?> onSelectNode;

  const FileTree({
    super.key,
    required this.selectedNodeId,
    required this.onSelectNode,
  });

  /// Build the tree from the graph: group each node's files under a node row,
  /// then add the files that aren't claimed by any node as "Other".
  List<FileEntry> _buildEntries(BuildContext context) {
    final graph = GraphScope.of(context);
    final claimed = <String, String>{}; // path -> nodeId
    final nodeRows = <String, ({String title, String? nodeId, List<String> files})>{};
    for (final n in graph.nodes) {
      if (n.files.isNotEmpty) {
        nodeRows[n.id] = (title: n.title, nodeId: n.id, files: n.files);
        for (final f in n.files) {
          claimed[f] = n.id;
        }
      }
    }
    final entries = <FileEntry>[];
    final seen = <String>{};
    for (final n in graph.nodes) {
      if (!nodeRows.containsKey(n.id)) continue;
      final row = nodeRows[n.id]!;
      final key = 'node:${n.id}';
      if (seen.contains(key)) continue;
      seen.add(key);
      entries.add(FileEntry(row.title, n.id, nodeId: n.id, isDir: true));
      for (final f in row.files) {
        entries.add(FileEntry(_basename(f), f, nodeId: n.id));
      }
    }
    return entries;
  }

  String _basename(String p) => p.split('/').last;

  IconData _iconFor(String name) {
    if (name.endsWith('.dart')) return Icons.data_object_outlined;
    if (name.endsWith('.json')) return Icons.data_object;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final entries = _buildEntries(context);
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      width: 232,
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search box — the "Search files…" field.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: BuilderTheme.panelRaisedOf(context),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 15, color: fgMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Search files…',
                      style: TextStyle(color: fgMuted, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              'VALORIC',
              style: TextStyle(
                color: fgMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                final selected = e.nodeId != null && e.nodeId == selectedNodeId;
                return _FileRow(
                  entry: e,
                  icon: _iconFor(e.name),
                  selected: selected,
                  fg: fg,
                  fgMuted: fgMuted,
                  onTap: e.isDir
                      ? null
                      : () => onSelectNode(e.nodeId),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  final FileEntry entry;
  final IconData icon;
  final bool selected;
  final Color fg;
  final Color fgMuted;
  final VoidCallback? onTap;

  const _FileRow({
    required this.entry,
    required this.icon,
    required this.selected,
    required this.fg,
    required this.fgMuted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDir = entry.isDir;
    final indent = isDir ? 8.0 : 24.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: selected ? BuilderTheme.accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            padding: EdgeInsets.only(left: indent, right: 8, top: 5, bottom: 5),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: isDir ? 13 : 14,
                  color: selected
                      ? BuilderTheme.accent
                      : (isDir ? BuilderTheme.accent : fgMuted),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? BuilderTheme.accent
                          : (isDir ? fg : fgMuted),
                      fontSize: isDir ? 11.5 : 12,
                      fontWeight: isDir ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
