// Proof that every enhanced mock template emits real Valoric IR that passes
// both parser gates. The base MockGenerator has this test; the
// EnhancedMockGenerator (17 templates + composed apps) did not — a gap that
// let IR drift from the grammar. If a template drifts, this goes red.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';

void main() {
  const gen = EnhancedMockGenerator();

  // Each prompt triggers one focused template via _focused(concept).
  final focused = <String, String>{
    'a landing page': 'landing',
    'a dashboard': 'dashboard',
    'a kanban board': 'kanban',
    'a team directory': 'team',
    'a project portfolio': 'projects',
    'a task list': 'tasks',
    'a blog cms': 'blog',
    'an ecommerce store': 'ecommerce',
    'a calendar': 'calendar',
    'a messaging app': 'messaging',
    'a crm': 'contacts',
    'a finance tracker': 'finance',
    'a social feed': 'social',
    'a photo gallery': 'gallery',
    'a poll': 'poll',
    'a time tracker': 'time-tracking',
    'a random default': 'landing',
  };

  for (final entry in focused.entries) {
    test('enhanced "${entry.key}" (${entry.value}) emits IR that parses to PApp',
        () async {
      final generated = await gen.generate(Prompt(entry.key));
      expect(generated.fromCache, isTrue);

      final parsed = parseApp(generated.json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('enhanced "${entry.key}" refused: gate ${r.gate} at "${r.path}": ${r.msg}');
        case PApp(app: final app):
          expect(app.root.id, isNotEmpty);
      }
    });
  }

  // Composed apps: multiple concepts combine into a multi-screen app.
  for (final prompt in [
    'tasks and dashboard',
    'blog and gallery',
    'calendar and tasks',
  ]) {
    test('enhanced composed "$prompt" emits IR that parses to PApp',
        () async {
      final generated = await gen.generate(Prompt(prompt));
      expect(generated.fromCache, isTrue);

      final parsed = parseApp(generated.json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('enhanced composed "$prompt" refused: gate ${r.gate} at "${r.path}": ${r.msg}');
        case PApp(app: final app):
          expect(app.root.id, isNotEmpty);
      }
    });
  }
}
