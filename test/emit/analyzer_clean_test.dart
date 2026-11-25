// The gate behind the word "verified". A user who pays for a generation gets
// a project, not a screenshot — every emitted project must resolve its
// dependencies and analyze clean before we say export works.
@Tags(['slow'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/templates.dart';
import 'package:valoric/src/emit/project_emitter.dart';

void main() {
  test('every gallery template emits a project that analyzes clean', () async {
    final root = await Directory.systemTemp.createTemp('valoric-verify-');
    addTearDown(() => root.delete(recursive: true));

    for (final t in templateGallery) {
      final dir = Directory('${root.path}/${t.id}')..createSync(recursive: true);
      final files = ProjectEmitter(t.appBuilder()).emit();
      files.forEach((path, contents) {
        File('${dir.path}/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync(contents);
      });

      final pub = await Process.run(
        'flutter',
        ['pub', 'get'],
        workingDirectory: dir.path,
      );
      expect(pub.exitCode, 0,
          reason: '${t.id}: pub get failed\n${pub.stdout}\n${pub.stderr}');

      final res = await Process.run(
        'flutter',
        ['analyze', '--no-fatal-infos', '--no-fatal-warnings'],
        workingDirectory: dir.path,
      );
      expect(res.exitCode, 0,
          reason: '${t.id}: analyze failed\n${res.stdout}\n${res.stderr}');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
