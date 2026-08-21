import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('NLive cell eval', () {
    test('initial zero', () {
      final json = '{"v":0,"cells":['
          '{"id":"tickets","ty":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"}]}},'
          '"live":{"uri":"wss://stream.example/tickets"}}'
          '],"edges":[],'
          '"root":{"id":"root","k":"text","content":"Live"}}';
      final parsed = parseApp(json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('parse refused: ${r.msg}');
        case PApp(app: final app):
          final rt = Eval.init(app);
          final tickets = Eval.cellVal(rt, 'tickets') as VList;
          expect(tickets.items, isEmpty);
      }
    });

    test('Write updates cell and triggers derived recompute', () {
      final json = '{"v":0,"cells":['
          '{"id":"tickets","ty":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"}]}},'
          '"live":{"uri":"wss://stream.example/tickets"}},'
          '{"id":"count","ty":"int","from":{"fn":"count","of":{"cell":"tickets"}}}'
          '],"edges":['
          '{"dst":"counttext","fn":"show-int","slot":"text","src":"count"}'
          '],"root":{"id":"root","k":"stack","dir":"v","gap":"within-group","kids":['
          '{"id":"counttext","k":"text","content":"0","pos":"01"}'
          ']}}';
      final parsed = parseApp(json);
      switch (parsed) {
        case PRefusal(refusal: final r):
          fail('parse refused: ${r.msg}');
        case PApp(app: final app):
          var rt = Eval.init(app);
          expect((Eval.cellVal(rt, 'count') as VInt).value, equals(0));
          // Use the cell's element type from the parsed app for the write.
          final cellTy = app.cells.firstWhere((c) => c.id == 'tickets').ty as TList;
          final newVal = VList(cellTy.of, [
            VRec({'key': const VStr('t1')}),
            VRec({'key': const VStr('t2')}),
          ]);
          final stepped = Eval.pulse(rt, [Write('tickets', newVal)]);
          switch (stepped) {
            case SOk(rt: final next):
              rt = next;
              expect((Eval.cellVal(rt, 'count') as VInt).value, equals(2));
            case SRefusal(refusal: final r):
              fail('pulse refused: ${r.msg}');
          }
      }
    });
  });
}
