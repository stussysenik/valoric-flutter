import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/eval/eval.dart';

void main() {
  test('todos.json parses to an App and initializes a runtime', () {
    final bytes = File('/Users/s3nik/Desktop/valoric/kernel/corpus/todos.json')
        .readAsStringSync();
    final parsed = parseApp(bytes);
    switch (parsed) {
      case PRefusal(refusal: final r):
        fail('parse refused: gate ${r.gate} at "${r.path}": ${r.msg}');
      case PApp(app: final app):
        final rt = Eval.init(app);
        expect(rt, isNotNull);

        // The seeded app has an empty todos list. Sanity-check the runtime is
        // alive by pressing the (empty-draft) add button and getting a Stepped
        // back rather than a crash.
        final stepped = Eval.press(rt, 'add');
        expect(stepped, isNotNull);
    }
  });
}
