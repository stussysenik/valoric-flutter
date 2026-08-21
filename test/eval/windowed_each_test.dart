import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

/// 5 list items, each with a key and name field.
List<Map<String, dynamic>> _buildItems() => [
      {
        't': 'rec',
        'fields': [
          {'k': 'key', 'v': 'i0'},
          {'k': 'name', 'v': 'a'},
        ]
      },
      {
        't': 'rec',
        'fields': [
          {'k': 'key', 'v': 'i1'},
          {'k': 'name', 'v': 'b'},
        ]
      },
      {
        't': 'rec',
        'fields': [
          {'k': 'key', 'v': 'i2'},
          {'k': 'name', 'v': 'c'},
        ]
      },
      {
        't': 'rec',
        'fields': [
          {'k': 'key', 'v': 'i3'},
          {'k': 'name', 'v': 'd'},
        ]
      },
      {
        't': 'rec',
        'fields': [
          {'k': 'key', 'v': 'i4'},
          {'k': 'name', 'v': 'e'},
        ]
      },
    ];

Map<String, dynamic> _listInit() => {
      't': 'list',
      'of': {
        't': 'rec',
        'fields': [
          {'name': 'key', 'ty': 'str'},
          {'name': 'name', 'ty': 'str'},
        ]
      },
      'items': _buildItems(),
    };

App _app({Expr? offset, Expr? limit}) {
  final hasWindow = offset != null && limit != null;

  // Build cells as a sorted list of maps.
  final cells = <Map<String, dynamic>>[
    {
      'id': 'items',
      'ty': {
        't': 'list',
        'of': {
          't': 'rec',
          'fields': [
            {'name': 'key', 'ty': 'str'},
            {'name': 'name', 'ty': 'str'},
          ]
        }
      },
      'init': _listInit(),
    },
  ];

  if (hasWindow) {
    final offVal = offset is XLit && offset.value is VInt
        ? (offset.value as VInt).value
        : 0;
    final limVal = limit is XLit && limit.value is VInt
        ? (limit.value as VInt).value
        : 2;
    cells.add({'id': 'lim', 'ty': 'int', 'init': limVal});
    cells.add({'id': 'off', 'ty': 'int', 'init': offVal});
  }

  // Sort cells by id for canonical order.
  cells.sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));

  // Build root with canonical key order: id, k, kids, limit, offset, src.
  final root = <String, dynamic>{
    'id': 'root',
    'k': 'each',
    'kids': [
      {'id': 'rowtext', 'k': 'text', 'content': 'x', 'pos': '01'},
    ],
    'src': 'items',
  };

  if (hasWindow) {
    // limit must come before offset in canonical order
    root['limit'] = {'cell': 'lim'};
    root['offset'] = {'cell': 'off'};
  }

  // Sort root keys.
  final sortedRoot = Map.fromEntries(
    root.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
  );

  final doc = {
    'v': 0,
    'cells': cells,
    'edges': [
      {'dst': 'rowtext', 'fn': 'id-str', 'slot': 'text', 'src': '.name'},
    ],
    'root': sortedRoot,
  };

  final json = jsonEncode(doc);
  final parsed = parseApp(json);
  switch (parsed) {
    case PRefusal(refusal: final r):
      fail('parse refused: gate ${r.gate} at "${r.path}": ${r.msg}');
    case PApp(app: final app):
      return app;
  }
}

void main() {
  group('windowed NEach', () {
    test('full list when null offset/limit', () {
      final app = _app();
      final rt = Eval.init(app);
      final folded = Eval.fold(rt, {});
      final root = folded.root.k as NStack;
      expect(root.kids, hasLength(5));
    });

    test('offset 2, limit 2 → 2 items', () {
      final app = _app(offset: XLit(VInt(2)), limit: XLit(VInt(2)));
      final rt = Eval.init(app);
      final folded = Eval.fold(rt, {});
      final root = folded.root.k as NStack;
      expect(root.kids, hasLength(2));
    });

    test('change offset via cell write', () {
      final app = _app(offset: XLit(VInt(0)), limit: XLit(VInt(2)));
      var rt = Eval.init(app);
      var folded = Eval.fold(rt, {});
      expect((folded.root.k as NStack).kids, hasLength(2));

      // Change offset from 0 to 3.
      final stepped = Eval.pulse(rt, [Write('off', VInt(3))]);
      switch (stepped) {
        case SOk(rt: final next):
          rt = next;
        case SRefusal():
          fail('pulse refused');
      }
      folded = Eval.fold(rt, {});
      expect((folded.root.k as NStack).kids, hasLength(2));
    });
  });
}
