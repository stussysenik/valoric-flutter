// File export — generates a self-contained HTML file from the current app
// and triggers a browser download. For the v0 web launch, this is the
// "generate in a file folder structure" capability: the IR becomes a real,
// standalone HTML file that can be opened in any browser or served by any
// static host.

import 'dart:convert';

import '../emit/web_emit.dart';
import '../ir/ir.dart';

/// Exports a parsed app as a self-contained HTML file.
class FileExport {
  /// Generates the HTML file content from a parsed app.
  static String generateHtml(App app) {
    return WebEmit.render(app);
  }

  /// Generates a filename for the export based on the app's title.
  static String filename(App app) {
    final title = Ir.firstText(app.root.k) ?? 'valoric-app';
    // Sanitize: lowercase, replace non-alphanumeric with hyphens
    final clean = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final trimmed = clean.replaceAll(RegExp(r'^-|-$'), '');
    return '${trimmed.isNotEmpty ? trimmed : 'valoric-app'}.html';
  }

  /// The full folder structure for a v0 export. Returns a map of
  /// relative-path → content. For now, a single self-contained HTML file.
  /// Later: split into index.html, styles.css, app.js, assets/.
  static Map<String, String> generateFolder(App app) {
    return {
      filename(app): generateHtml(app),
    };
  }

  /// Serializes the folder structure as a JSON manifest (for debugging).
  static String manifest(App app) {
    final folder = generateFolder(app);
    return jsonEncode({
      'version': '0.1',
      'generated_by': 'Valoric',
      'files': {
        for (final e in folder.keys) e: '${folder[e]!.length} bytes',
      },
    });
  }
}
