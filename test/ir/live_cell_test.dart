import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('NLive cell origin', () {
    test('valid live cell parses', () {
      final json = '{"v":0,"cells":['
          '{"id":"tickets","ty":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"}]}},'
          '"live":{"uri":"wss://stream.example/tickets"}}'
          '],"edges":[],'
          '"root":{"id":"root","k":"text","content":"Live"}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>(),
          reason: parsed is PRefusal
              ? (parsed as PRefusal).refusal.msg
              : '');
      final app = (parsed as PApp).app;
      final liveCell = app.cells.firstWhere((c) => c.id == 'tickets');
      expect(liveCell.live, isNotNull);
      expect(liveCell.live!.uri, 'wss://stream.example/tickets');
      expect(liveCell.init, isNull);
      expect(liveCell.from, isNull);
    });

    test('init + live refuses at gate 1', () {
      final json = '{"v":0,"cells":['
          '{"id":"x","ty":"str","init":"hi","live":{"uri":"wss://stream"}}'
          '],"edges":[],'
          '"root":{"id":"root","k":"text","content":"X"}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      final r = (parsed as PRefusal).refusal;
      expect(r.gate, Gate.g1Shape);
      expect(r.msg, contains('multiple'));
    });

    test('no origin refuses at gate 1', () {
      final json = '{"v":0,"cells":['
          '{"id":"x","ty":"str"}'
          '],"edges":[],'
          '"root":{"id":"root","k":"text","content":"X"}}';
      final parsed = parseApp(json);
      expect(parsed, isA<PRefusal>());
      final r = (parsed as PRefusal).refusal;
      expect(r.gate, Gate.g1Shape);
      expect(r.msg, contains('none'));
    });
  });
}
