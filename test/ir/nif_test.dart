import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('NIf node kind', () {
    test('valid NIf parses', () {
      // Keys in canonical (sorted) order; ids are lowercase [a-z][a-z0-9-]{0,63}
      final json = '{"v":0,"cells":['
          '{"id":"showpanel","ty":"bool","init":true},'
          '{"id":"paneltitle","ty":"str","init":"Hello"}'
          '],"edges":['
          '{"dst":"paneltext","fn":"id-str","slot":"text","src":"paneltitle"}'
          '],"root":{'
          '"id":"root","k":"if","kids":['
          '{"id":"paneltext","k":"text","content":"Panel content","pos":"01"}'
          '],"predicate":"showpanel"}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>(),
          reason: parsed is PRefusal
              ? (parsed as PRefusal).refusal.msg
              : '');
      final app = (parsed as PApp).app;
      final root = app.root.k;
      expect(root, isA<NIf>());
      final nif = root as NIf;
      expect(nif.predicate, 'showpanel');
      expect(nif.kids, hasLength(1));
      expect(nif.kids.first.k, isA<NText>());
    });

    test('non-bool predicate refuses at gate 2', () {
      final json = '{"v":0,"cells":['
          '{"id":"notbool","ty":"str","init":"yes"}'
          '],"edges":[],'
          '"root":{"id":"root","k":"if","kids":['
          '{"id":"t","k":"text","content":"Hi","pos":"01"}'
          '],"predicate":"notbool"}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      final r = (parsed as PRefusal).refusal;
      expect(r.gate, Gate.g2Graph);
      expect(r.msg, contains('bool'));
    });

    test('NIf as child parses', () {
      final json = '{"v":0,"cells":['
          '{"id":"show","ty":"bool","init":false},'
          '{"id":"msg","ty":"str","init":"Secret"}'
          '],"edges":['
          '{"dst":"secrettext","fn":"id-str","slot":"text","src":"msg"}'
          '],"root":{"dir":"v","gap":"within-group","id":"root","k":"stack","kids":['
          '{"id":"branch","k":"if","kids":['
          '{"id":"secrettext","k":"text","content":"Hidden","pos":"01"}'
          '],"pos":"01","predicate":"show"}'
          ']}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>(),
          reason: parsed is PRefusal
              ? (parsed as PRefusal).refusal.msg
              : '');
      final app = (parsed as PApp).app;
      final stack = app.root.k as NStack;
      expect(stack.kids, hasLength(1));
      expect(stack.kids.first.k, isA<NIf>());
    });
  });
}
