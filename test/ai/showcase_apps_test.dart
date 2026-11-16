// Showcase apps test — every demo document in showcase_apps.dart must parse,
// evaluate, and render without refusal. This is the gate that proves the
// FastHTML-caliber demos are real, working IR documents, not just data.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/showcase_apps.dart';
import 'package:valoric/src/emit/emit.dart';
import 'package:valoric/src/ir/ir.dart' show PApp;
import 'package:valoric/src/ir/parse.dart';

void main() {
  group('ShowcaseApps', () {
    for (final key in ShowcaseApps.keys) {
      test('"$key" generates valid JSON', () {
        final json = ShowcaseApps.generate(key);
        expect(json, isNotNull,
            reason: 'ShowcaseApps.generate("$key") returned null');
        final decoded = jsonDecode(json!);
        expect(decoded, isA<Map<String, dynamic>>());
      });

      test('"$key" parses without refusal', () {
        final json = ShowcaseApps.generate(key)!;
        final parsed = parseApp(json);
        expect(parsed, isA<PApp>(),
            reason: '"$key" failed to parse');
      });

      testWidgets('"$key" evaluates and renders a widget tree', (tester) async {
        final json = ShowcaseApps.generate(key)!;
        final parsed = parseApp(json);
        expect(parsed, isA<PApp>());

        final app = (parsed as PApp).app;

        // Use ValoricApp which provides proper Scaffold/SafeArea/Theme wrapping.
        // Set a large surface to avoid overflow in test environment.
        tester.view.physicalSize = const Size(1200, 2000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: ValoricApp(app: app, brightness: Brightness.light),
          ),
        ));
      });

      test('"$key" description exists', () {
        expect(ShowcaseApps.descriptions[key], isNotNull,
            reason: 'Missing description for "$key"');
        expect(ShowcaseApps.descriptions[key]!.isNotEmpty, isTrue);
      });
    }

    test('all showcase keys have unique descriptions', () {
      final descs = ShowcaseApps.descriptions.values.toList();
      final unique = descs.toSet();
      expect(unique.length, equals(descs.length),
          reason: 'Duplicate descriptions found');
    });

    test('unknown key returns null', () {
      expect(ShowcaseApps.generate('nonexistent-key-xyz'), isNull);
    });
  });
}
