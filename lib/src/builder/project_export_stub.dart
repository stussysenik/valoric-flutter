// Non-web stub for the project download. On VM/mobile/desktop there is no
// browser to download into, so this is a no-op. The conditional import in
// project_export.dart selects this when dart.library.io is available.

import '../ir/ir.dart';
import 'project_export.dart';

/// Creates the platform-appropriate project downloader. Non-web target: no-op.
ProjectDownloader createProjectDownloader() => const _StubProjectDownloader();

/// Abstraction over "hand the user a zip" so the pure [ProjectExport] logic
/// stays platform-free and testable.
abstract class ProjectDownloader {
  const ProjectDownloader();
  void downloadZip(App app, {String? filename});
}

class _StubProjectDownloader implements ProjectDownloader {
  const _StubProjectDownloader();

  @override
  void downloadZip(App app, {String? filename}) {
    // No-op off-web: there is no browser to hand a zip to. buildZip() is the
    // portable surface and is exercised directly in tests.
  }
}
