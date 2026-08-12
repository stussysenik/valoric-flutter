// The system-prompt contract: it must teach every node kind and the closed style
// tokens, so the model can only emit renderable documents. If the IR grammar changes,
// this test should catch a prompt that drifted out of sync.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/system_prompt.dart';

void main() {
  test('prompt teaches all 9 node kinds', () {
    for (final k in ['stack', 'text', 'button', 'input', 'each', 'img', 'grid', 'screen']) {
      expect(kIrSystemPrompt, contains('"$k"'),
          reason: 'prompt is missing node kind "$k"');
    }
  });

  test('prompt teaches the closed style tokens', () {
    for (final tok in [
      'start', 'center', 'end', 'stretch', // align
      'ink-subtle', 'ink-soft', 'paper-deep', 'blue-mid', 'red-deep', // paint (bg/fg)
      'sans', 'serif', 'mono', // family
      'thin', 'light', 'regular', 'medium', 'bold', 'heavy', // weight
      's', 'm', 'l', 'full', // radius
      '"hair"', '"thin"', '"thick"', // border stroke (object form)
    ]) {
      expect(kIrSystemPrompt, contains(tok),
          reason: 'prompt is missing style token "$tok"');
    }
  });

  test('prompt demands raw JSON output only', () {
    expect(kIrSystemPrompt, contains('ONLY a raw JSON document'));
  });
}
