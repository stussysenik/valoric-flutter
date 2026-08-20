import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/corpus/todos_corpus.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  test('todos.json parses to an App and initializes a runtime', () {
    final parsed = parseApp(kTodosCorpus);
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

  group('architecture annotation (T3)', () {
    test('document without architecture parses with null annotation', () {
      final json = '{"v":0,"cells":[],"edges":[],"root":'
          '{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":[]}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>());
      final app = (parsed as PApp).app;
      expect(app.architecture, isNull);
    });

    test('document with architecture preserves it through the parser', () {
      final json = '{"v":0,"cells":[],"edges":[],"root":'
          '{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":[]},'
          '"architecture":{"primary":"riverpod","patterns":['
          '{"feature":"App state","pattern":"riverpod","reason":"Default."}],'
          '"packages":["flutter_riverpod"]}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>());
      final arch = (parsed as PApp).app.architecture;
      expect(arch, isNotNull);
      expect(arch!.primary, 'riverpod');
      expect(arch.patterns, hasLength(1));
      expect(arch.patterns.first.feature, 'App state');
      expect(arch.packages, contains('flutter_riverpod'));
    });

    test('BLoC primary + pattern parse correctly', () {
      final json = '{"v":0,"cells":[],"edges":[],"root":'
          '{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":[]},'
          '"architecture":{"primary":"bloc","patterns":['
          '{"feature":"Wizard","pattern":"bloc","reason":"Event-driven."}],'
          '"packages":["flutter_bloc"]}}';
      final arch = (parseApp(json) as PApp).app.architecture!;
      expect(arch.primary, 'bloc');
      expect(arch.patterns.first.pattern, 'bloc');
    });

    test('invalid primary is refused at gate 1', () {
      final json = '{"v":0,"cells":[],"edges":[],"root":'
          '{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":[]},'
          '"architecture":{"primary":"redux","patterns":[],"packages":[]}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      final r = (parsed as PRefusal).refusal;
      expect(r.gate, Gate.g1Shape);
      expect(r.msg, contains('riverpod'));
    });

    test('invalid pattern spelling is refused at gate 1', () {
      final json = '{"v":0,"cells":[],"edges":[],"root":'
          '{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":[]},'
          '"architecture":{"primary":"riverpod","patterns":['
          '{"feature":"X","pattern":"mobx","reason":""}],'
          '"packages":[]}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      expect((parsed as PRefusal).refusal.gate, Gate.g1Shape);
    });
  });
}
