import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';

void main() {
  group('Support dashboard mock app', () {
    test('generates, parses, and evaluates', () {
      const gen = MockGenerator();
      final json = jsonEncode(gen.supportDashboard);

      // Parse the generated JSON.
      final parsed = parseApp(json);
      expect(parsed, isA<PApp>(),
          reason: parsed is PRefusal
              ? (parsed as PRefusal).refusal.msg
              : '');

      final pApp = parsed as PApp;

      // Evaluate: init should succeed.
      final rt = Eval.init(pApp.app);
      expect(rt, isNotNull);

      // Verify the live cell starts at zero items.
      final tickets = Eval.cellVal(rt, 'tickets') as VList;
      expect(tickets.items, isEmpty);

      // Verify the derived count is zero.
      final count = Eval.cellVal(rt, 'ticket-count') as VInt;
      expect(count.value, equals(0));

      // Verify the router starts on 'queue'.
      final view = Eval.cellVal(rt, 'view') as VStr;
      expect(view.value, equals('queue'));

      // Verify the role is 'admin'.
      final role = Eval.cellVal(rt, 'role') as VStr;
      expect(role.value, equals('admin'));

      // Verify the offset starts at 0.
      final offset = Eval.cellVal(rt, 'offset') as VInt;
      expect(offset.value, equals(0));
    });

    test('live cell accepts writes and triggers recompute', () {
      const gen = MockGenerator();
      final json = jsonEncode(gen.supportDashboard);
      final parsed = parseApp(json);
      final pApp = parsed as PApp;
      var rt = Eval.init(pApp.app);

      // Simulate external data arriving via Write to the live cell.
      final recTy = pApp.app.cells
          .firstWhere((c) => c.id == 'tickets')
          .ty as TList;
      final newVal = VList(recTy.of, [
        VRec({'key': const VStr('t1'), 'title': const VStr('Login issue'), 'claimed': const VBool(false)}),
        VRec({'key': const VStr('t2'), 'title': const VStr('Bug report'), 'claimed': const VBool(false)}),
      ]);
      final stepped = Eval.pulse(rt, [Write('tickets', newVal)]);
      expect(stepped, isA<SOk>());
      rt = (stepped as SOk).rt;

      // Count updated.
      final count = Eval.cellVal(rt, 'ticket-count') as VInt;
      expect(count.value, equals(2));
    });
  });
}
