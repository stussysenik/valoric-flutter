import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('ARetry eval', () {
    test('success on first try', () {
      final json = '{"v":0,"cells":['
          '{"id":"msg","ty":"str","init":"idle"}'
          '],"edges":[],'
          '"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"claim","k":"button","label":"Claim",'
          '"act":{"a":"retry","inner":{"a":"set","cell":"msg","to":"claimed"},"maxAttempts":3,"baseDelayMs":1000},"pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('parse refused: ${r.msg}');
        case PApp(app: final app):
          final rt = Eval.init(app);
          final stepped = Eval.press(rt, 'claim');
          expect(stepped, isA<SOk>());
          final next = (stepped as SOk).rt;
          final msg = Eval.cellVal(next, 'msg') as VStr;
          expect(msg.value, equals('claimed'));
      }
    });

    test('retry with set succeeds and updates cell', () {
      final json = '{"v":0,"cells":['
          '{"id":"msg","ty":"str","init":"idle"}'
          '],"edges":[],'
          '"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"claim","k":"button","label":"Claim",'
          '"act":{"a":"retry","inner":{"a":"set","cell":"msg","to":"claimed"},"maxAttempts":3,"baseDelayMs":1000},"pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('parse refused: ${r.msg}');
        case PApp(app: final app):
          var rt = Eval.init(app);
          // Press claim.
          final stepped = Eval.press(rt, 'claim');
          expect(stepped, isA<SOk>());
          rt = (stepped as SOk).rt;
          expect((Eval.cellVal(rt, 'msg') as VStr).value, equals('claimed'));
          // Reset and press again.
          final stepped2 =
              Eval.pulse(rt, [Write('msg', const VStr('idle'))]);
          switch (stepped2) {
            case SOk(rt: final next):
              rt = next;
            case SRefusal(refusal: final r):
              fail('pulse refused: ${r.msg}');
          }
          final stepped3 = Eval.press(rt, 'claim');
          expect(stepped3, isA<SOk>());
          rt = (stepped3 as SOk).rt;
          expect((Eval.cellVal(rt, 'msg') as VStr).value, equals('claimed'));
      }
    });
  });
}
