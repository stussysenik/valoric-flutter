import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('Validation pattern (derived cells + edges)', () {
    test('derived text cell feeds edge', () {
      // A validation pattern: a derived text cell (upper) feeds an NText
      // through an edge. When the source cell changes, the derived cell
      // recomputes and the edge fires.
      final json = '{"v":0,"cells":['
          '{"id":"name","ty":"str","init":"Ada"},'
          '{"id":"upper-name","ty":"str","from":{"fn":"upper","of":{"cell":"name"}}}'
          '],"edges":['
          '{"dst":"nametext","fn":"id-str","slot":"text","src":"upper-name"}'
          '],"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"nametext","k":"text","content":"","pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('parse refused: ${r.msg}');
        case PApp(app: final app):
          final rt = Eval.init(app);
          // Derived: upper of "Ada" = "ADA".
          final upperName = Eval.cellVal(rt, 'upper-name') as VStr;
          expect(upperName.value, equals('ADA'));
      }
    });

    test('edit input → derived cells recompute reactively', () {
      // The core validation pattern: editing a source cell re-derives all
      // dependent cells, which re-fire all dependent edges.
      final json = '{"v":0,"cells":['
          '{"id":"name","ty":"str","init":""},'
          '{"id":"upper-name","ty":"str","from":{"fn":"upper","of":{"cell":"name"}}}'
          '],"edges":['
          '{"dst":"nametext","fn":"id-str","slot":"text","src":"upper-name"}'
          '],"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"nameinput","k":"input","cell":"name","placeholder":"Name","pos":"01"},'
          '{"id":"nametext","k":"text","content":"","pos":"02"}'
          ']}}';
      final parsed = parseApp(json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('parse refused: ${r.msg}');
        case PApp(app: final app):
          var rt = Eval.init(app);
          // Initially empty.
          expect((Eval.cellVal(rt, 'upper-name') as VStr).value, equals(''));
          // Edit the input.
          final stepped = Eval.edit(rt, 'nameinput', 'Bob');
          switch (stepped) {
            case SOk(rt: final next):
              rt = next;
            case SRefusal(refusal: final r):
              fail('edit refused: ${r.msg}');
          }
          // Derived cell recomputes from the new value.
          expect((Eval.cellVal(rt, 'upper-name') as VStr).value,
              equals('BOB'));
      }
    });
  });
}
