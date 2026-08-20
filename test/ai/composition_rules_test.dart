import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/composition_rules.dart';
import 'package:valoric/src/canonical/json_value.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('CompositionRules.analyze', () {
    test('defaults to Riverpod for generic prompts', () {
      final arch = CompositionRules.analyze('Build me a nice app');
      expect(arch.primary, StatePattern.riverpod);
      expect(arch.features, isNotEmpty);
      expect(arch.allPackages, contains('flutter_riverpod'));
    });

    test('escalates to BLoC for multi-step flows', () {
      final arch = CompositionRules.analyze(
          'A multi-step onboarding wizard with progress indicators');
      expect(arch.primary, StatePattern.bloc);
      expect(arch.features.any((f) => f.feature == 'Multi-step flow'), isTrue);
      expect(arch.allPackages, contains('flutter_bloc'));
    });

    test('escalates to BLoC for real-time features', () {
      final arch = CompositionRules.analyze(
          'A real-time chat app with live sync and typing indicators');
      expect(arch.primary, StatePattern.bloc);
      expect(
          arch.features.any((f) => f.feature == 'Real-time sync'), isTrue);
    });

    test('escalates to BLoC for undo/redo', () {
      final arch = CompositionRules.analyze(
          'A document editor with undo and redo history');
      expect(arch.primary, StatePattern.bloc);
      expect(arch.features.any((f) => f.feature == 'Undo/redo'), isTrue);
    });

    test('uses Riverpod for dashboards', () {
      final arch = CompositionRules.analyze(
          'A dashboard with KPIs, charts, and activity feed');
      expect(arch.features.any((f) => f.pattern == StatePattern.riverpod),
          isTrue);
      expect(
          arch.features.any((f) => f.feature == 'Dashboard / data display'),
          isTrue);
    });

    test('uses Riverpod for forms', () {
      final arch = CompositionRules.analyze(
          'A signup form with validation and submit');
      expect(
          arch.features.any((f) => f.feature == 'Form'), isTrue);
      expect(
          arch.features.firstWhere((f) => f.feature == 'Form').pattern,
          StatePattern.riverpod);
    });

    test('adds go_router for navigation', () {
      final arch = CompositionRules.analyze(
          'An app with tabs, sidebar navigation, and routing between screens');
      expect(arch.allPackages, contains('go_router'));
    });

    test('adds dio for API features', () {
      final arch = CompositionRules.analyze(
          'A CRUD app that fetches data from a REST API');
      expect(arch.allPackages, contains('dio'));
    });

    test('deduplicates packages', () {
      final arch = CompositionRules.analyze(
          'A chat app with forms, real-time sync, and API fetching');
      final seen = <String>{};
      for (final p in arch.allPackages) {
        expect(seen.add(p), isTrue, reason: 'duplicate package: $p');
      }
    });

    test('multiple features detected', () {
      final arch = CompositionRules.analyze(
          'Dashboard with KPIs, a settings form, and REST API data fetching');
      expect(arch.features.length, greaterThanOrEqualTo(2));
    });

    test('each feature has a reason', () {
      final arch = CompositionRules.analyze(
          'Multi-step checkout with real-time inventory and order history');
      for (final f in arch.features) {
        expect(f.reason, isNotEmpty,
            reason: '${f.feature} must explain its pattern choice');
      }
    });

    test('JSON roundtrip', () {
      final arch = CompositionRules.analyze(
          'A dashboard with forms and API fetching');
      final json = arch.toJson();
      expect(json['primary'], isNotNull);
      expect(json['features'], isA<List>());
      expect(json['packages'], isA<List>());
    });
  });

  group('CompositionRules.validate', () {
    test('empty features is invalid', () {
      final issues = CompositionRules.validate(
          const AppArchitecture(features: [], allPackages: [], primary: StatePattern.riverpod));
      expect(issues, isNotEmpty);
    });

    test('duplicate packages flagged', () {
      final arch = CompositionRules.analyze('A dashboard');
      final withDup = AppArchitecture(
        features: arch.features,
        allPackages: [...arch.allPackages, 'flutter_riverpod'],
        primary: arch.primary,
      );
      final issues = CompositionRules.validate(withDup);
      expect(issues.any((i) => i.contains('Duplicate')), isTrue);
    });

    test('valid architecture has no issues', () {
      final arch = CompositionRules.analyze('A simple dashboard');
      final issues = CompositionRules.validate(arch);
      expect(issues, isEmpty);
    });
  });

  group('CompositionRules.systemPromptSection', () {
    test('returns non-empty prompt text', () {
      final section = CompositionRules.systemPromptSection();
      expect(section, contains('Riverpod'));
      expect(section, contains('BLoC'));
      expect(section, contains('flutter_riverpod'));
    });

    test('includes selection signals', () {
      final section = CompositionRules.systemPromptSection();
      expect(section, contains('multi-step'));
      expect(section, contains('dashboard'));
      expect(section, contains('form'));
    });

    test('specifies architecture JSON shape', () {
      final section = CompositionRules.systemPromptSection();
      expect(section, contains('"architecture"'));
      expect(section, contains('"primary"'));
      expect(section, contains('"patterns"'));
      expect(section, contains('"packages"'));
    });
  });

  group('CompositionRules.toIrArchitecture', () {
    test('maps primary pattern name to the IR algebra', () {
      final decision = CompositionRules.analyze('A simple dashboard');
      final ir = CompositionRules.toIrArchitecture(decision);
      expect(ir.primary, decision.primary.name);
      expect(ir.primary, 'riverpod');
    });

    test('maps every feature to a PatternRef with canonical names', () {
      final decision = CompositionRules.analyze(
          'A multi-step wizard with a dashboard and API fetching');
      final ir = CompositionRules.toIrArchitecture(decision);
      expect(ir.patterns.length, decision.features.length);
      for (final ref in ir.patterns) {
        expect({'riverpod', 'bloc'}, contains(ref.pattern),
            reason: '${ref.feature} pattern must be a canonical name');
        expect(ref.reason, isNotEmpty);
      }
    });

    test('BLoC prompt yields bloc primary + flutter_bloc package', () {
      final ir = CompositionRules.toIrArchitecture(
          CompositionRules.analyze('real-time chat with live sync'));
      expect(ir.primary, 'bloc');
      expect(ir.packages, contains('flutter_bloc'));
    });

    test('carries the full package list', () {
      final decision = CompositionRules.analyze(
          'A dashboard with forms and REST API data fetching');
      final ir = CompositionRules.toIrArchitecture(decision);
      expect(ir.packages, decision.allPackages);
    });

    test('serializes through toJsonValue without losing data', () {
      final ir = CompositionRules.toIrArchitecture(
          CompositionRules.analyze('multi-step checkout flow'));
      final json = ir.toJsonValue();
      expect(json['primary'], isNotNull);
      final patterns = json['patterns'] as JArray;
      expect(patterns.items.length, greaterThanOrEqualTo(1));
    });
  });

  group('StatePattern', () {
    test('riverpod packages', () {
      expect(StatePattern.riverpod.packages, contains('flutter_riverpod'));
      expect(StatePattern.riverpod.packages, contains('hooks_riverpod'));
    });

    test('bloc packages', () {
      expect(StatePattern.bloc.packages, contains('flutter_bloc'));
      expect(StatePattern.bloc.packages, contains('bloc'));
      expect(StatePattern.bloc.packages, contains('equatable'));
    });

    test('labels', () {
      expect(StatePattern.riverpod.label, 'Riverpod');
      expect(StatePattern.bloc.label, 'BLoC');
    });
  });
}
