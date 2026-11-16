// ignore_for_file: unnecessary_cast
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/eval/eval.dart';

void main() {
  // The wire document under test: an expenses list plus a derived total that
  // sums the amount field through the sum λ (payload form, `on`-keyed).
  const json = '''
{
  "v": 0,
  "cells": [
    {"id": "items", "ty": {"t": "list", "of": {"t": "rec", "fields": [
      {"name": "key", "ty": "str"},
      {"name": "label", "ty": "str"},
      {"name": "amount", "ty": "int"}
    ]}},
     "init": {"t":"list","of":{"t":"rec","fields":[
      {"name":"key","ty":"str"},{"name":"label","ty":"str"},{"name":"amount","ty":"int"}]},
      "items":[
        {"t":"rec","fields":[{"k":"key","v":"e1"},{"k":"label","v":"Coffee"},{"k":"amount","v":4}]},
        {"t":"rec","fields":[{"k":"key","v":"e2"},{"k":"label","v":"Book"},{"k":"amount","v":21}]}
      ]}},
    {"id": "total", "ty": "int",
     "from": {"fn": "sum", "of": {"cell": "items"}, "on": "amount"}}
  ],
  "edges": [],
  "root": {"id": "root", "k": "text", "content": "Expenses"}
}''';

  PApp parseOk() {
    final parsed = parseApp(json);
    expect(parsed, isA<PApp>(),
        reason: parsed is PRefusal ? (parsed as PRefusal).refusal.msg : '');
    return parsed as PApp;
  }

  group('FSum — the sum λ', () {
    test('payload wire form parses through gate 1', () {
      final app = parseOk().app;
      final total = app.cells.firstWhere((c) => c.id == 'total');
      expect(total.from, isA<XFn>());
      expect((total.from as XFn).fn, isA<FSum>());
    });

    test('derives the total at build', () {
      final rt = Eval.init(parseOk().app);
      expect(rt.cells['total'], const VInt(25));
    });

    test('total folds forward on append', () {
      final rt0 = Eval.init(parseOk().app);
      final stepped = Eval.pulse(
        rt0,
        [
          Write('items', VList(
            const TRec([
              Field('key', TStr()),
              Field('label', TStr()),
              Field('amount', TInt()),
            ]),
            [
              VRec({'key': VStr('e1'), 'label': VStr('Coffee'), 'amount': VInt(4)}),
              VRec({'key': VStr('e2'), 'label': VStr('Book'), 'amount': VInt(21)}),
              VRec({'key': VStr('e3'), 'label': VStr('Train'), 'amount': VInt(9)}),
            ],
          )),
        ],
      );
      expect(stepped, isA<SOk>());
      expect((stepped as SOk).rt.cells['total'], const VInt(34));
      expect(rt0.cells['total'], const VInt(25), reason: 'old snapshot untouched');
    });

    test('gate 2 refuses sum over a missing field', () {
      const bad = '{"v":0,"cells":[{"id":"items","ty":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"}]}},"init":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"}]},"items":[]}},{"id":"total","ty":"int","from":{"fn":"sum","of":{"cell":"items"},"on":"amount"}}],"edges":[],"root":{"id":"root","k":"text","content":"X"}}';
      final parsed = parseApp(bad);
      expect(parsed, isA<PRefusal>());
      expect((parsed as PRefusal).refusal.msg, contains('sum "amount" is absent'));
    });

    test('gate 2 refuses sum over a non-int field', () {
      const bad = '{"v":0,"cells":[{"id":"items","ty":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"},{"name":"label","ty":"str"}]}},"init":{"t":"list","of":{"t":"rec","fields":[{"name":"key","ty":"str"},{"name":"label","ty":"str"}]},"items":[]}},{"id":"total","ty":"int","from":{"fn":"sum","of":{"cell":"items"},"on":"label"}}],"edges":[],"root":{"id":"root","k":"text","content":"X"}}';
      final parsed = parseApp(bad);
      expect(parsed, isA<PRefusal>());
      expect((parsed as PRefusal).refusal.msg, contains('sum wants an int field'));
    });
  });
}
