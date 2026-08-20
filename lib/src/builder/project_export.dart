// Project export — assembles a complete, runnable Flutter project from the
// parsed app and triggers a browser download as a zip.
//
// Where [FileExport] emits a self-contained HTML file (the v0 web deliverable),
// this class emits a multi-file architecture-aware Flutter project via
// [ProjectEmitter]: lib/ (core/, data/models/, features/), pubspec.yaml, with
// Riverpod or BLoC wired per the app's `architecture` annotation. The user
// downloads a zip, opens it in VS Code, and runs `flutter run`.
//
// [buildZip] is pure (no platform APIs) and fully testable on the VM. The
// actual browser download is web-only and lives behind a conditional import so
// this library compiles on every target.

import 'package:archive/archive.dart';

import '../emit/project_emitter.dart';
import '../ir/ir.dart';

import 'project_export_web.dart' if (dart.library.io) 'project_export_stub.dart';

/// Assembles and downloads a generated Flutter project as a zip.
class ProjectExport {
  /// Builds the zip bytes for [app]'s project. Pure — no download, fully
  /// testable. Uses [ProjectEmitter] to produce the file tree, then deflate-
  /// compresses each entry into an in-memory zip.
  static List<int> buildZip(App app) {
    final files = ProjectEmitter(app).emit();
    final archive = Archive();
    for (final entry in files.entries) {
      archive.addFile(ArchiveFile.string(entry.key, entry.value));
    }
    final zipData = ZipEncoder().encode(archive);
    return zipData ?? <int>[];
  }

  /// Builds the zip and triggers a browser download. Web-only — on non-web
  /// platforms this is a no-op (there is no browser to download into).
  static void downloadZip(App app, {String? filename}) {
    createProjectDownloader().downloadZip(app, filename: filename);
  }
}
