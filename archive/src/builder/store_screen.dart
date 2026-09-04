// The Store screen — a marketplace for templates, JS libraries, CSS frameworks,
// and full demo projects. Users browse, preview, select a target platform, and
// import into their current project.
//
// Architecture:
//   - Tabs: Templates / JS Libraries / CSS Frameworks / Demo Projects
//   - Platform selector: Web / iOS / Android / macOS / Windows / Linux
//   - Each entry: card with name, description, tags, preview, import button
//   - Import: adds to current project (template replaces IR, JS/CSS embed in export)
//
// The store is offline-first — all catalog data is local. The platform selector
// affects which export targets the project can build for.

import 'package:flutter/material.dart';

import '../ir/ir.dart';
import '../ir/parse.dart';
import 'app_theme.dart';
import 'store_data.dart';

/// The target platform for building/exporting.
enum ExportTarget { web, ios, android, macos, windows, linux }

extension ExportTargetLabel on ExportTarget {
  String get label => switch (this) {
        ExportTarget.web => 'Web',
        ExportTarget.ios => 'iOS',
        ExportTarget.android => 'Android',
        ExportTarget.macos => 'macOS',
        ExportTarget.windows => 'Windows',
        ExportTarget.linux => 'Linux',
      };

  IconData get icon => switch (this) {
        ExportTarget.web => Icons.language,
        ExportTarget.ios => Icons.phone_iphone,
        ExportTarget.android => Icons.android,
        ExportTarget.macos => Icons.laptop_mac,
        ExportTarget.windows => Icons.desktop_windows,
        ExportTarget.linux => Icons.computer,
      };

  String get description => switch (this) {
        ExportTarget.web => 'HTML/CSS/JS — runs anywhere, exports as self-contained .html',
        ExportTarget.ios => 'Native iOS app — SwiftUI render target, App Store ready',
        ExportTarget.android => 'Native Android app — Compose render target, Play Store ready',
        ExportTarget.macos => 'Native macOS app — AppKit/SwiftUI, sandboxed',
        ExportTarget.windows => 'Native Windows app — WinUI render target',
        ExportTarget.linux => 'Native Linux app — GTK render target',
      };
}

/// The Store screen — marketplace UI.
class StoreScreen extends StatefulWidget {
  /// Callback when a template is imported (the new IR JSON).
  final ValueChanged<String>? onImportTemplate;

  /// Callback when a JS/CSS asset is imported.
  final ValueChanged<ImportedAsset>? onImportAsset;

  const StoreScreen({super.key, this.onImportTemplate, this.onImportAsset});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  ExportTarget _target = ExportTarget.web;
  String _searchQuery = '';
  StoreCategory _selectedCategory = StoreCategory.template;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedCategory = switch (_tabController.index) {
            0 => StoreCategory.template,
            1 => StoreCategory.jsLib,
            2 => StoreCategory.cssLib,
            _ => StoreCategory.template,
          };
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<StoreEntry> get _filteredEntries {
    final inCategory =
        _searchQuery.isEmpty ? StoreCatalog.byCategory(_selectedCategory) : StoreCatalog.search(_searchQuery);
    if (_searchQuery.isEmpty) return inCategory;
    return inCategory
        .where((e) =>
            e.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            e.description
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            e.tags.any(
                (t) => t.toLowerCase().contains(_searchQuery.toLowerCase())))
        .toList();
  }

  void _import(StoreEntry entry) {
    if (entry.category == StoreCategory.template && entry.irJson != null) {
      widget.onImportTemplate?.call(entry.irJson!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported template: ${entry.name}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } else if (entry.assetContent != null) {
      final asset = ImportedAsset(
        id: 'asset-${DateTime.now().microsecondsSinceEpoch}',
        name: entry.name,
        source: 'store',
        content: entry.assetContent!,
        importedAt: DateTime.now(),
      );
      widget.onImportAsset?.call(asset);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported ${entry.categoryLabel}: ${entry.name}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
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
          _header(fg, fgMuted, fgFaint, border),
          _targetSelector(fg, fgMuted, fgFaint, border, panelRaised),
          _searchBar(fg, fgMuted, fgFaint, border),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _StoreList(
                  entries: _filteredEntries,
                  category: StoreCategory.template,
                  onImport: _import,
                ),
                _StoreList(
                  entries: _filteredEntries,
                  category: StoreCategory.jsLib,
                  onImport: _import,
                ),
                _StoreList(
                  entries: _filteredEntries,
                  category: StoreCategory.cssLib,
                  onImport: _import,
                ),
                _DemoProjectsList(
                  entries: StoreCatalog.byCategory(StoreCategory.template),
                  onImport: (e) => _import(e),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(
      Color fg, Color fgMuted, Color fgFaint, Color border) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          Icon(Icons.storefront_outlined, size: 20, color: fgMuted),
          const SizedBox(width: 10),
          Text(
            'Store',
            style: TextStyle(
              color: fg,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(width: 12),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: BuilderTheme.accent,
            unselectedLabelColor: fgMuted,
            indicatorColor: BuilderTheme.accent,
            labelStyle: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontSize: 13),
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(text: 'Templates'),
              Tab(text: 'JS Libraries'),
              Tab(text: 'CSS Frameworks'),
              Tab(text: 'Demo Projects'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _targetSelector(Color fg, Color fgMuted, Color fgFaint, Color border,
      Color panelRaised) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.devices_outlined, size: 14, color: fgMuted),
              const SizedBox(width: 6),
              Text(
                'Target platform',
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '— ${_target.description}',
                style: TextStyle(color: fgFaint, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: ExportTarget.values.map((tp) {
              final selected = tp == _target;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => setState(() => _target = tp),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? BuilderTheme.accent.withValues(alpha: 0.12)
                          : panelRaised,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: selected
                            ? BuilderTheme.accent.withValues(alpha: 0.5)
                            : border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(tp.icon,
                            size: 14,
                            color: selected ? BuilderTheme.accent : fgMuted),
                        const SizedBox(width: 5),
                        Text(
                          tp.label,
                          style: TextStyle(
                            color: selected ? BuilderTheme.accent : fg,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _searchBar(
      Color fg, Color fgMuted, Color fgFaint, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        style: TextStyle(color: fg, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Search templates, libraries, frameworks...',
          hintStyle: TextStyle(color: fgFaint.withValues(alpha: 0.5), fontSize: 13),
          prefixIcon:
              Icon(Icons.search, size: 16, color: fgFaint.withValues(alpha: 0.5)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: BuilderTheme.accent),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          isDense: true,
        ),
      ),
    );
  }
}

/// The scrollable list of store entries for a category.
class _StoreList extends StatelessWidget {
  final List<StoreEntry> entries;
  final StoreCategory category;
  final void Function(StoreEntry) onImport;

  const _StoreList({
    required this.entries,
    required this.category,
    required this.onImport,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 40, color: fgFaint),
            const SizedBox(height: 12),
            Text('No ${category.name} found',
                style: TextStyle(color: fgMuted, fontSize: 14)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final e = entries[i];
        return _StoreCard(
          entry: e,
          fg: fg,
          fgMuted: fgMuted,
          fgFaint: fgFaint,
          panelRaised: panelRaised,
          border: border,
          onImport: () => onImport(e),
        );
      },
    );
  }
}

/// The demo projects list — shows full importable apps.
class _DemoProjectsList extends StatelessWidget {
  final List<StoreEntry> entries;
  final void Function(StoreEntry) onImport;

  const _DemoProjectsList({required this.entries, required this.onImport});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BuilderTheme.accent.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: BuilderTheme.accent.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(Icons.celebration_outlined,
                  size: 18, color: BuilderTheme.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Demo projects — full, rich applications you can import and run '
                  'immediately. Each includes multiple screens, realistic data, '
                  'and full interactivity. Use them as starting points or learn '
                  'from their structure.',
                  style: TextStyle(fontSize: 12, color: fgMuted, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StoreCard(
                entry: e,
                fg: fg,
                fgMuted: fgMuted,
                fgFaint: fgFaint,
                panelRaised: panelRaised,
                border: border,
                onImport: () => onImport(e),
                isDemo: true,
              ),
            )),
      ],
    );
  }
}

/// A single store entry card.
class _StoreCard extends StatelessWidget {
  final StoreEntry entry;
  final Color fg;
  final Color fgMuted;
  final Color fgFaint;
  final Color panelRaised;
  final Color border;
  final VoidCallback onImport;
  final bool isDemo;

  const _StoreCard({
    required this.entry,
    required this.fg,
    required this.fgMuted,
    required this.fgFaint,
    required this.panelRaised,
    required this.border,
    required this.onImport,
    this.isDemo = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _showDetail(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: panelRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _catColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: _catColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      entry.categoryLabel,
                      style: TextStyle(
                          color: _catColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Spacer(),
                  if (entry.cdnUrl != null)
                    Tooltip(
                      message: 'CDN available',
                      child: Icon(Icons.cloud_outlined,
                          size: 14, color: fgFaint),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                entry.name,
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.description,
                style: TextStyle(
                  color: fgMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
                maxLines: isDemo ? 4 : 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: entry.tags
                    .map((t) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: fgFaint.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            t,
                            style:
                                TextStyle(color: fgFaint, fontSize: 10),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: onImport,
                    icon: Icon(
                        isDemo
                            ? Icons.rocket_launch_outlined
                            : Icons.file_download_outlined,
                        size: 14),
                    label: Text(isDemo ? 'Import Project' : 'Import'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => _showDetail(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    child: const Text('Preview'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color get _catColor => switch (entry.category) {
        StoreCategory.template => const Color(0xFF5C7CFF),
        StoreCategory.jsLib => const Color(0xFFF59E0B),
        StoreCategory.cssLib => const Color(0xFF10B981),
      };

  void _showDetail(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _StoreEntryDetail(entry: entry, onImport: onImport),
    );
  }
}

/// Detail dialog for a store entry — shows full preview.
class _StoreEntryDetail extends StatelessWidget {
  final StoreEntry entry;
  final VoidCallback onImport;

  const _StoreEntryDetail({required this.entry, required this.onImport});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);

    String? previewHtml;
    if (entry.irJson != null) {
      final parsed = parseApp(entry.irJson!);
      switch (parsed) {
        case PApp(app: final app):
          previewHtml = _buildPreviewHtml(app);
        case PRefusal():
          previewHtml = '<p>Invalid template</p>';
      }
    } else if (entry.assetContent != null) {
      previewHtml = '<pre style="white-space:pre-wrap;font-family:monospace;'
          'font-size:12px;padding:16px;margin:0;">${_escapeHtml(entry.assetContent!)}</pre>';
    }

    return Dialog(
      child: Container(
        width: 600,
        height: 500,
        decoration: BoxDecoration(
          color: BuilderTheme.panelBgOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: border)),
              ),
              child: Row(
                children: [
                  Text(
                    entry.name,
                    style: TextStyle(
                        color: fg,
                        fontSize: 16,
                        fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: fgMuted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                color: const Color(0xFFFAFAFA),
                child: previewHtml != null
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Text(previewHtml, style: const TextStyle(fontSize: 13)),
                      )
                    : Center(
                        child: Text('No preview available',
                            style: TextStyle(color: fgFaint)),
                      ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.description,
                      style: TextStyle(color: fgFaint, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () {
                      onImport();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.file_download_outlined, size: 16),
                    label: const Text('Import'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildPreviewHtml(App app) {
    // Simple text-based preview
    final buf = StringBuffer();
    buf.writeln('<div style="font-family:system-ui,sans-serif;">');
    void walk(NodeKind k, int depth) {
      final indent = '  ' * depth;
      switch (k) {
        case NText(content: final c):
          buf.writeln('$indent<p style="margin:4px 0;"><b>$c</b></p>');
        case NStack(kids: final kids) || NIf(kids: final kids):
          buf.writeln('$indent<div style="padding-left:${depth * 12}px;">');
          for (final kid in kids) {
            walk(kid.k, depth + 1);
          }
          buf.writeln('$indent</div>');
        case NGrid(kids: final kids):
          buf.writeln('$indent<div style="padding-left:${depth * 12}px;color:#5C7CFF;">');
          buf.writeln('$indent  [Grid with ${kids.length} items]');
          buf.writeln('$indent</div>');
        case NButton(label: final l):
          buf.writeln('$indent<button style="background:#5C7CFF;color:white;border:none;padding:4px 12px;border-radius:4px;">$l</button>');
        case NInput(placeholder: final p):
          buf.writeln('$indent<input placeholder="$p" style="padding:4px 8px;border:1px solid #ccc;border-radius:4px;" />');
        case NScreen(kids: final kids):
          buf.writeln('$indent<div style="border:2px dashed #5C7CFF;padding:8px;margin:4px 0;border-radius:6px;">');
          buf.writeln('$indent  <small style="color:#5C7CFF;">Screen</small>');
          for (final kid in kids) {
            walk(kid.k, depth + 1);
          }
          buf.writeln('$indent</div>');
        case NEach():
          buf.writeln('$indent<div style="color:#9CA3AF;">[List]</div>');
        case NImg():
          buf.writeln('$indent<div style="background:#F3F4F6;height:40px;border-radius:4px;"></div>');
        case NPath():
          buf.writeln('$indent<div style="color:#5C7CFF;">[Vector Path]</div>');
      }
    }

    walk(app.root.k, 0);
    buf.writeln('</div>');
    return buf.toString();
  }

  String _escapeHtml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
