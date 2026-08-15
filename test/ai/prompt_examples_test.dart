// The system prompt's contract test: every example document embedded in
// [kPromptExamples] must pass BOTH parser gates. The prompt teaches the model
// the shape of a good app from these — so a document that fails a gate would
// teach the model an invalid shape, and the self-correction loop would burn
// retries recovering from a lesson that was wrong to begin with. This test
// makes that impossible: edit a document, and this goes red.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/prompt_examples.dart';
import 'package:valoric/src/ir/ir.dart' show PApp, PRefusal;
import 'package:valoric/src/ir/parse.dart';

void main() {
  test('every embedded example document passes both parser gates', () {
    expect(
      kPromptExamples,
      isNotEmpty,
      reason: 'the prompt must embed at least one example document',
    );
    for (var i = 0; i < kPromptExamples.length; i++) {
      final parsed = parseApp(kPromptExamples[i]);
      expect(
        parsed,
        isA<PApp>(),
        reason: 'example $i failed: '
            '${parsed is PRefusal ? parsed.refusal.render() : ""}',
      );
    }
  });

  test('every embedded example is non-trivial (has cells and a node tree)', () {
    for (var i = 0; i < kPromptExamples.length; i++) {
      final app = (parseApp(kPromptExamples[i]) as PApp).app;
      expect(app.cells, isNotEmpty,
          reason: 'example $i has no cells — too trivial to teach from');
      expect(app.root.k, isNotNull);
    }
  });
}
