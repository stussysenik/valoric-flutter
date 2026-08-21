import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('ARetry action', () {
    test('valid retry parses', () {
      // ARetry wrapping an ASet, with explicit maxAttempts and baseDelayMs.
      final json = '{"v":0,"cells":['
          '{"id":"msg","ty":"str","init":"idle"}'
          '],"edges":[],'
          '"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"go","k":"button","label":"Go",'
          '"act":{"a":"retry","inner":{"a":"set","cell":"msg","to":"claimed"},"maxAttempts":3,"baseDelayMs":1000},"pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>(),
          reason: parsed is PRefusal
              ? (parsed as PRefusal).refusal.msg
              : '');
      final app = (parsed as PApp).app;
      final stack = app.root.k as NStack;
      final goBtn = stack.kids.firstWhere((k) => k.id == 'go');
      final act = (goBtn.k as NButton).act;
      expect(act, isA<ARetry>());
      final retry = act as ARetry;
      expect(retry.maxAttempts, 3);
      expect(retry.baseDelayMs, 1000);
      expect(retry.inner, isA<ASet>());
    });

    test('maxAttempts=0 refuses at gate 1', () {
      final json = '{"v":0,"cells":['
          '{"id":"msg","ty":"str","init":""}'
          '],"edges":[],'
          '"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"btn","k":"button","label":"Go",'
          '"act":{"a":"retry","inner":{"a":"set","cell":"msg","to":"hi"},"maxAttempts":0},"pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      final r = (parsed as PRefusal).refusal;
      expect(r.gate, Gate.g1Shape);
      expect(r.msg, contains('maxAttempts'));
    });

    test('negative delay refuses at gate 1', () {
      final json = '{"v":0,"cells":['
          '{"id":"msg","ty":"str","init":""}'
          '],"edges":[],'
          '"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"btn","k":"button","label":"Go",'
          '"act":{"a":"retry","inner":{"a":"set","cell":"msg","to":"hi"},"maxAttempts":3,"baseDelayMs":-1},"pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      final r = (parsed as PRefusal).refusal;
      expect(r.gate, Gate.g1Shape);
      expect(r.msg, contains('baseDelayMs'));
    });
  });
}
