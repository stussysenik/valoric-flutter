import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/eval/history.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

/// A two-screen app: queue and detail. Claim a ticket on the queue screen,
/// navigate to detail, undo — history spans screen boundaries.
App _crossScreenApp() {
  final recFields = [
    {'name': 'key', 'ty': 'str'},
    {'name': 'claimed', 'ty': 'bool'},
  ];
  final recTy = {'t': 'rec', 'fields': recFields};

  Map<String, dynamic> rec(String key, bool claimed) => {
        't': 'rec',
        'fields': [
          {'k': 'key', 'v': key},
          {'k': 'claimed', 'v': claimed},
        ],
      };

  Map<String, dynamic> node(String id, String k, Map<String, dynamic> extra) =>
      {'id': id, 'k': k, ...extra};

  List<Map<String, dynamic>> pos(List<Map<String, dynamic>> kids) {
    final p = Ir.spread(kids.length);
    return [
      for (var i = 0; i < kids.length; i++) {...kids[i], 'pos': p[i]}
    ];
  }

  final doc = {
    'v': 0,
    'cells': [
      {'id': 'view', 'ty': 'str', 'init': 'queue'},
      {
        'id': 'tickets',
        'ty': {'t': 'list', 'of': recTy},
        'init': {
          't': 'list',
          'of': recTy,
          'items': [rec('t1', false)],
        },
      },
    ],
    'edges': [
      {
        'src': '.claimed',
        'dst': 'claimmark',
        'fn': 'show-bool',
        'slot': 'text',
      },
    ],
    'root': node('root', 'stack', {
      'dir': 'v',
      'gap': 'between-groups',
      'kids': pos([
        node('tabs', 'stack', {
          'dir': 'h',
          'gap': 'micro',
          'kids': pos([
            node('q-tab', 'button', {
              'label': 'Queue',
              'act': {'a': 'set', 'cell': 'view', 'to': 'queue'},
            }),
            node('d-tab', 'button', {
              'label': 'Detail',
              'act': {'a': 'set', 'cell': 'view', 'to': 'detail'},
            }),
          ]),
        }),
        node('body', 'screen', {
          'at': 'view',
          'kids': pos([
            node('queue', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'kids': pos([
                node('list', 'each', {
                  'src': 'tickets',
                  'kids': pos([
                    node('row', 'stack', {
                      'dir': 'h',
                      'gap': 'micro',
                      'kids': pos([
                        node('claimmark', 'text', {'content': ''}),
                        node('claim', 'button', {
                          'label': 'Claim',
                          'act': {
                            'a': 'toggle',
                            'path': {
                              'root': 'tickets',
                              'steps': [
                                {'k': 'row', 'v': ''},
                                {'k': 'field', 'v': 'claimed'},
                              ],
                            },
                          },
                        }),
                      ]),
                    }),
                  ]),
                }),
              ]),
            }),
            node('detail', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'kids': pos([
                node('info', 'text', {'content': 'Select a ticket.'}),
              ]),
            }),
          ]),
        }),
      ]),
    }),
  };

  final json = jsonEncode(doc);
  final parsed = parseApp(json);
  switch (parsed) {
    case PRefusal(refusal: final r):
      fail('parse refused: ${r.msg}');
    case PApp(app: final app):
      return app;
  }
}

void main() {
  group('Cross-screen undo', () {
    test('undo spans screen boundaries', () {
      final app = _crossScreenApp();
      final rt = Eval.init(app);

      // Verify initial state: ticket t1 is unclaimed.
      final tickets = Eval.cellVal(rt, 'tickets') as VList;
      final t1 = tickets.items.first as VRec;
      expect((t1.fields['claimed'] as VBool).value, isFalse);

      // Claim ticket t1 (toggle on path: row t1 → field claimed).
      final stepped1 = Eval.press(rt, 'claim__t1');
      expect(stepped1, isA<SOk>());
      final rt2 = (stepped1 as SOk).rt;

      // Verify t1 is now claimed.
      final tickets2 = Eval.cellVal(rt2, 'tickets') as VList;
      final claimedField2 = (tickets2.items.first as VRec).fields['claimed'] as VBool;
      expect(claimedField2.value, isTrue);

      // Navigate to detail screen.
      final stepped2 = Eval.press(rt2, 'd-tab');
      expect(stepped2, isA<SOk>());
      final rt3 = (stepped2 as SOk).rt;
      expect((Eval.cellVal(rt3, 'view') as VStr).value, equals('detail'));

      // Build history.
      var history = RtHistory.initial(rt);
      history = history.push('Claim ticket t1', rt2,
          event: const DevPressed('claim__t1', 'Claim'));
      history = history.push('Navigate to detail', rt3,
          event: const DevTeleported('detail'));

      // Undo the navigation.
      history = history.undo();
      expect((Eval.cellVal(history.current, 'view') as VStr).value,
          equals('queue'));
      final tAfterNavUndo =
          (Eval.cellVal(history.current, 'tickets') as VList).items.first as VRec;
      expect((tAfterNavUndo.fields['claimed'] as VBool).value, isTrue);

      // Undo the claim.
      history = history.undo();
      expect((Eval.cellVal(history.current, 'view') as VStr).value,
          equals('queue'));
      final tAfterClaimUndo =
          (Eval.cellVal(history.current, 'tickets') as VList).items.first as VRec;
      expect((tAfterClaimUndo.fields['claimed'] as VBool).value, isFalse);
    });
  });
}
