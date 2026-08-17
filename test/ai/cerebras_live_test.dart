// LIVE Cerebras generation test — network + CEREBRAS_API_KEY required.
//
// This is NOT part of the normal suite: it hits the real Cerebras API to verify
// the generation product produces well-formed, parseable apps from arbitrary
// prompts. Run on demand:
//
//   flutter test test/ai/cerebras_live_test.dart \
//     --dart-define=CEREBRAS_API_KEY=$CEREBRAS_API_KEY
//
// Each prompt is a deliberately different app idea so we exercise the composition
// playbook (dashboard, form, list, commerce, multi-screen) — not just one shape.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/cerebras_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ir/ir.dart' show PApp, PRefusal;
import 'package:valoric/src/ir/parse.dart';

void main() {
  final apiKey = const String.fromEnvironment('CEREBRAS_API_KEY');

  // Live tests require a key. Wrap the skip inside a test zone so the harness
  // reports "skipped" instead of "failed to load".
  if (apiKey.isEmpty) {
    test('live Cerebras suite (skipped — no CEREBRAS_API_KEY)', () {
      markTestSkipped('CEREBRAS_API_KEY not set — skipping live test.');
    });
    return;
  }

  // Model is overridable via --dart-define=MODEL=... so we can compare
  // candidates without editing code. The product default (llama3.1-8b) is not
  // available on every key, so this falls back to a known-good candidate.
  final model = const String.fromEnvironment('MODEL', defaultValue: 'gpt-oss-120b');
  final gen = CerebrasGenerator(apiKey: apiKey, model: model);

  final prompts = <String>[
    'A fitness tracker dashboard: weekly steps, calories burned, workout minutes, '
        'and a list of recent workouts with date and type.',
    'A contact form for a freelance designer: name, email, project budget slider, '
        'message textarea, and a send button that marks it submitted.',
    'A recipe card for garlic basil pasta: ingredients list, step-by-step '
        'instructions, prep/cook time, and a "save to favorites" toggle button.',
    'An e-commerce product page for wireless headphones: product image, name, '
        'price, color options, reviews list, and an add-to-cart button.',
    'A simple multi-screen app with Home and Settings tabs. Home shows a '
        'welcome message. Settings has a dark-mode toggle and a name input.',
  ];

  for (var i = 0; i < prompts.length; i++) {
    test('prompt $i generates a parseable app', () async {
      final prompt = prompts[i];
      final Generated g;
      try {
        g = await gen.generate(Prompt(prompt));
      } on Exception catch (e) {
        fail('prompt $i threw: $e');
      }

      expect(g.json, isNotEmpty, reason: 'prompt $i returned empty JSON');

      final parsed = parseApp(g.json);
      expect(
        parsed,
        isA<PApp>(),
        reason: 'prompt $i did not pass the parser gates: '
            '${parsed is PRefusal ? parsed.refusal.render() : ""}',
      );

      final app = (parsed as PApp).app;
      expect(app.cells, isNotEmpty, reason: 'prompt $i has no cells');
      expect(app.root.k, isNotNull, reason: 'prompt $i has no root kind');

      // Log the headline stats so a human can eyeball quality from the output.
      // ignore: avoid_print
      print('prompt $i OK — ${g.attempts} attempt(s), '
          '${app.cells.length} cells, ${g.json.length} bytes');
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
