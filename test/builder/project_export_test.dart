import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/project_export.dart';
import 'package:valoric/src/ir/ir.dart';

App _emptyApp() {
  return App(
    0,
    [],
    [],
    Node('root', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('hero', 'FV', NText('My App')),
    ])),
  );
}

App _appWithArch() {
  return App(
    0,
    [
      Cell('items', TList(TRec([Field('key', TStr()), Field('title', TStr())])),
          init: VList(TRec([Field('key', TStr()), Field('title', TStr())]), []))
    ],
    [],
    Node('root', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('hero', 'FV', NText('Dashboard')),
    ])),
    architecture: Architecture(
      primary: 'riverpod',
      patterns: [
        PatternRef(
            feature: 'Dashboard / data display',
            pattern: 'riverpod',
            reason: 'Server state display.'),
      ],
      packages: ['flutter_riverpod', 'hooks_riverpod'],
    ),
  );
}

void _expectZipContains(List<int> zip, String path) {
  final archive = ZipDecoder().decodeBytes(zip);
  final names = archive.files.map((f) => f.name).toList();
  expect(names, contains(path));
}

void main() {
  group('ProjectExport.buildZip', () {
    test('produces non-empty zip bytes with a valid PK header', () {
      final zip = ProjectExport.buildZip(_emptyApp());
      expect(zip, isNotEmpty);
      expect(zip[0], 0x50); // "PK" local file header signature
      expect(zip[1], 0x4B);
    });

    test('zip contains pubspec.yaml, main.dart, core/app.dart', () {
      final zip = ProjectExport.buildZip(_emptyApp());
      _expectZipContains(zip, 'pubspec.yaml');
      _expectZipContains(zip, 'lib/main.dart');
      _expectZipContains(zip, 'lib/core/app.dart');
    });

    test('annotated app zip contains a feature provider + models', () {
      final zip = ProjectExport.buildZip(_appWithArch());
      final archive = ZipDecoder().decodeBytes(zip);
      final names = archive.files.map((f) => f.name).toList();
      expect(names.any((n) => n.contains('/providers/')), isTrue);
      expect(names.any((n) => n.startsWith('lib/data/models/')), isTrue);
    });

    test('BLoC app zip contains bloc/event/state files', () {
      final app = App(
        0,
        [],
        [],
        Node('root', NStack(Dir.dv, SpaceRank.between, [
          ChildEntry('flow', 'FV', NText('Wizard')),
        ])),
        architecture: Architecture(
          primary: 'bloc',
          patterns: [
            PatternRef(feature: 'Wizard', pattern: 'bloc', reason: 'Event-driven.'),
          ],
          packages: ['flutter_bloc'],
        ),
      );
      final zip = ProjectExport.buildZip(app);
      final archive = ZipDecoder().decodeBytes(zip);
      final names = archive.files.map((f) => f.name).toList();
      expect(names.any((n) => n.endsWith('_bloc.dart')), isTrue);
      expect(names.any((n) => n.endsWith('_event.dart')), isTrue);
    });
  });
}
