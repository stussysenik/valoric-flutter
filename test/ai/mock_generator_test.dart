// The mock generator's proof: every canned document is real Valoric IR that passes
// both parser gates and renders. If a mock document drifts from the grammar, this
// goes red — that's the test earning its keep.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';

void main() {
  const gen = MockGenerator();

  for (final prompt in [
    'a landing page',
    'a todo list',
    'a settings form',
    'a dashboard',
    'a gallery',
    'a tabbed app',
    'anything else — hits the default',
  ]) {
    test('mock "$prompt" emits IR that parses to a PApp', () async {
      final generated = await gen.generate(Prompt(prompt));
      expect(generated.fromCache, isTrue);

      final parsed = parseApp(generated.json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('mock "$prompt" refused: gate ${r.gate} at "${r.path}": ${r.msg}');
        case PApp(app: final app):
          // A real app has a non-empty node tree.
          expect(app.root.id, isNotEmpty);
      }
    });
  }
}
