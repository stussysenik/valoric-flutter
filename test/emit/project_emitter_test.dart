import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/emit/project_emitter.dart';
import 'package:valoric/src/ir/ir.dart';

App _emptyApp() {
  return App(
    0,
    [],
    [],
    Node('root', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('hero', 'FV', NText('Hello')),
    ])),
  );
}

App _appWithArch() {
  return App(
    0,
    [Cell('items', TList(TRec([Field('key', TStr()), Field('title', TStr())])),
        init: VList(TRec([Field('key', TStr()), Field('title', TStr())]), []))],
    [],
    Node('root', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('hero', 'FV', NText('Dashboard')),
      ChildEntry('list', 'V0', NEach('items', [
        ChildEntry('row', 'FV', NText('Title')),
      ])),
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

void main() {
  group('ProjectEmitter', () {
    test('emits a non-empty project', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      expect(files, isNotEmpty);
    });

    test('always emits pubspec.yaml', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      expect(files.containsKey('pubspec.yaml'), isTrue);
    });

    test('always emits lib/main.dart', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      expect(files.containsKey('lib/main.dart'), isTrue);
    });

    test('always emits core/app.dart and core/theme.dart', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      expect(files.containsKey('lib/core/app.dart'), isTrue);
      expect(files.containsKey('lib/core/theme.dart'), isTrue);
    });

    test('pubspec includes riverpod by default', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      final pubspec = files['pubspec.yaml']!;
      expect(pubspec, contains('flutter_riverpod'));
    });

    test('pubspec includes bloc when architecture uses bloc', () {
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
            PatternRef(
                feature: 'Multi-step flow',
                pattern: 'bloc',
                reason: 'Event-driven.'),
          ],
          packages: ['flutter_riverpod', 'flutter_bloc'],
        ),
      );
      final files = ProjectEmitter(app).emit();
      final pubspec = files['pubspec.yaml']!;
      expect(pubspec, contains('flutter_bloc'));
      expect(pubspec, contains('bloc'));
      expect(pubspec, contains('equatable'));
    });

    test('emits BLoC feature files when bloc pattern present', () {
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
            PatternRef(
                feature: 'Multi-step flow',
                pattern: 'bloc',
                reason: 'Event-driven.'),
          ],
          packages: ['flutter_bloc'],
        ),
      );
      final files = ProjectEmitter(app).emit();
      final blocFiles = files.keys.where((k) => k.contains('/bloc/')).toList();
      expect(blocFiles, isNotEmpty);
      expect(files.keys.any((k) => k.endsWith('_bloc.dart')), isTrue);
      expect(files.keys.any((k) => k.endsWith('_event.dart')), isTrue);
      expect(files.keys.any((k) => k.endsWith('_state.dart')), isTrue);
    });

    test('emits Riverpod feature files when riverpod pattern present', () {
      final files = ProjectEmitter(_appWithArch()).emit();
      final providerFiles =
          files.keys.where((k) => k.contains('/providers/')).toList();
      expect(providerFiles, isNotEmpty);
    });

    test('emits typed models for list cells', () {
      final files = ProjectEmitter(_appWithArch()).emit();
      final modelFiles =
          files.keys.where((k) => k.startsWith('lib/data/models/')).toList();
      expect(modelFiles, isNotEmpty);
    });

    test('main.dart is self-contained', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      final main = files['lib/main.dart']!;
      expect(main, contains('GeneratedApp'));
      expect(main, contains('runApp'));
      expect(main, contains('package:flutter/material.dart'));
    });

    test('pubspec declares flutter once, so pub get can parse it', () {
      final pubspec = ProjectEmitter(_emptyApp()).emit()['pubspec.yaml']!;
      expect(
        pubspec.contains(RegExp(r'^  flutter:\s*$', multiLine: true)),
        isTrue,
      );
      expect(
        pubspec.contains(RegExp(r'^  flutter: sdk: flutter$', multiLine: true)),
        isFalse,
      );
    });

    test('model filenames are valid Dart identifiers', () {
      final files = ProjectEmitter(_appWithArch()).emit();
      final models = files.keys.where((k) => k.startsWith('lib/data/models/'));
      for (final path in models) {
        expect(path, isNot(contains(r'$')));
      }
    });

    test('a list model declares key once, not twice', () {
      final files = ProjectEmitter(_appWithArch()).emit();
      final model = files.entries
          .firstWhere((e) => e.key.startsWith('lib/data/models/'));
      final declarations =
          RegExp(r'final String key;').allMatches(model.value).length;
      expect(declarations, 1);
    });

    test('dollar signs in text are escaped, not interpolated', () {
      final app = App(
        0,
        [],
        [],
        Node('root', NStack(Dir.dv, SpaceRank.between, [
          ChildEntry('price', 'FV', NText('Price: \$189')),
        ])),
      );
      final source = ProjectEmitter(app).emit()['lib/core/app.dart']!;
      expect(source, contains(r'Price: \$189'));
      expect(source, isNot(contains(r'Price: $189')));
    });

    test('returns a map of path → contents', () {
      final files = ProjectEmitter(_emptyApp()).emit();
      for (final entry in files.entries) {
        expect(entry.key, isNotEmpty);
        expect(entry.value, isNotEmpty);
      }
    });
  });
}
