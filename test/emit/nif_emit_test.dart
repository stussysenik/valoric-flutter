import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/emit/emit.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

App _app({bool initialShow = true}) {
  final json = '{"v":0,"cells":['
      '{"id":"show","ty":"bool","init":${initialShow.toString()}},'
      '{"id":"count","ty":"int","init":42}'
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
  group('NIf emit', () {
    testWidgets('visible when true', (tester) async {
      final app = _app(initialShow: true);
      await tester.pumpWidget(MaterialApp(home: ValoricApp(app: app)));
      await tester.pumpAndSettle();

      // The edge feeds counttext from count=42 → slot shows "42".
      expect(find.text('42'), findsAtLeastNWidgets(1));
    });

    testWidgets('hidden when false', (tester) async {
      final app = _app(initialShow: false);
      await tester.pumpWidget(MaterialApp(home: ValoricApp(app: app)));
      await tester.pumpAndSettle();

      // When predicate is false, the NIf renders SizedBox.shrink() —
      // the counttext node is not in the tree at all.
      expect(find.text('42'), findsNothing);
      expect(find.text('placeholder'), findsNothing);
    });

    testWidgets('toggles visibility on cell write', (tester) async {
      final app = _app(initialShow: true);
      await tester.pumpWidget(MaterialApp(home: ValoricApp(app: app)));
      await tester.pumpAndSettle();
      expect(find.text('42'), findsAtLeastNWidgets(1));

      // Toggle off: pulse the runtime directly through a controlled app.
      final rt = Eval.init(app);
      final stepped = Eval.pulse(rt, [Write('show', VBool(false))]);
      switch (stepped) {
        case SOk(rt: final next):
          await tester.pumpWidget(MaterialApp(
            home: ValoricApp(app: app, rt: next),
          ));
          await tester.pumpAndSettle();
          expect(find.text('42'), findsNothing);
        case SRefusal():
          fail('pulse refused');
      }
    });
  });
}
