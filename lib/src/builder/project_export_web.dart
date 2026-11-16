// Web implementation of the project download — hands the browser a zip Blob
// via an anchor click. Only imported on web targets (see project_export.dart);
// the VM gets project_export_stub.dart instead.

// ignore: deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';

import '../ir/ir.dart';
import 'project_export.dart';

/// Creates the platform-appropriate project downloader. Web target: real
/// browser download. Non-web target: no-op stub.
ProjectDownloader createProjectDownloader() => const _WebProjectDownloader();

/// Abstraction over "hand the user a zip" so the pure [ProjectExport] logic
/// stays platform-free and testable.
abstract class ProjectDownloader {
  const ProjectDownloader();
  void downloadZip(App app, {String? filename});
}

class _WebProjectDownloader implements ProjectDownloader {
  const _WebProjectDownloader();

  @override
  void downloadZip(App app, {String? filename}) {
    final zipData = ProjectExport.buildZip(app);
    if (zipData.isEmpty) return;
    final name = (filename ?? _defaultFilename(app))
        .replaceAll(RegExp(r'\.zip$'), '');
    final blob = html.Blob([Uint8List.fromList(zipData)], 'application/zip');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..download = '$name.zip'
      ..style.display = 'none';
    html.document.body!.append(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
  }

  static String _defaultFilename(App app) {
    final title = _firstText(app.root) ?? 'valoric-app';
    final clean = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final trimmed = clean.replaceAll(RegExp(r'^-|-$'), '');
    return '${trimmed.isNotEmpty ? trimmed : 'valoric-app'}.zip';
  }

  static String? _firstText(Node node) => _firstTextKind(node.k);

  static String? _firstTextKind(NodeKind k) {
    switch (k) {
      case NText(content: final c):
        return c;
      case NStack(kids: final kids) ||
            NEach(kids: final kids) ||
            NGrid(kids: final kids) ||
            NScreen(kids: final kids) || NIf(kids: final kids):
        for (final child in kids) {
          final t = _firstTextKind(child.k);
          if (t != null) return t;
        }
        return null;
      case NButton() || NInput() || NImg() || NPath():
        return null;
    }
  }
}
