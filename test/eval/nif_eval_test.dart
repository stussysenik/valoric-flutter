import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

App _app() {
  // An if node showing content only when predicate is true.
  // Keys in canonical order; ids lowercase.
  final json = '{"v":0,"cells":['
      '{"id":"show","ty":"bool","init":true},'
      '{"id":"count","ty":"int","init":42},'
      '{"id":"label","ty":"str","init":"visible"}'
      '],"edges":['
      '{"dst":"counttext","fn":"show-int","slot":"text","src":"count"}'
      '],"root":{"id":"root","k":"if","kids":['
      '{"id":"counttext","k":"text","content":"placeholder","pos":"01"}'
      '],"predicate":"show"}}';
  final parsed = parseApp(json);
  switch (parsed) {
    case PRefusal(refusal: final r):
      fail('parse refused: ${r.msg}');
    case PApp(app: final app):
      return app;
  }
}

void main() {
  group('NIf eval', () {
    test('true renders kids', () {
      final app = _app();
      final rt = Eval.init(app);
      // Predicate cell "show" is true — folded doc should have the kids.
      // NIf folds to NStack (exhaustive fold), so check the folded output.
      final folded = Eval.fold(rt, {});
      final root = folded.root.k;
      // When true, NIf folds to an NStack with the kids.
      expect(root, isA<NStack>());
      expect((root as NStack).kids, hasLength(1));
    });

    test('false renders nothing', () {
      final app = _app();
      var rt = Eval.init(app);
      // Set predicate to false.
      final stepped = Eval.pulse(rt, [Write('show', VBool(false))]);
      switch (stepped) {
        case SRefusal(refusal: final r):
          fail('pulse refused: ${r.msg}');
        case SOk(rt: final next):
          rt = next;
      }
      final folded = Eval.fold(rt, {});
      // NIf with false predicate folds to empty NStack.
      final root = folded.root.k;
      expect(root, isA<NStack>());
      expect((root as NStack).kids, isEmpty);
    });

    test('toggle updates', () {
      final app = _app();
      var rt = Eval.init(app);

      // Start: true → renders kids
      var folded = Eval.fold(rt, {});
      expect((folded.root.k as NStack).kids, hasLength(1));

      // Toggle to false
      var stepped = Eval.pulse(rt, [Write('show', VBool(false))]);
      switch (stepped) {
        case SOk(rt: final next):
          rt = next;
        case SRefusal():
          fail('pulse refused');
      }
      folded = Eval.fold(rt, {});
      expect((folded.root.k as NStack).kids, isEmpty);

      // Toggle back to true
      stepped = Eval.pulse(rt, [Write('show', VBool(true))]);
      switch (stepped) {
        case SOk(rt: final next):
          rt = next;
        case SRefusal():
          fail('pulse refused');
      }
      folded = Eval.fold(rt, {});
      expect((folded.root.k as NStack).kids, hasLength(1));
    });
  });
}
