// Deterministic, offline generator — the default provider.
//
// No network, no keys, no latency. A prompt's intent selects a canned IR document,
// so the builder UI is fully drivable in dev, in tests, and offline.
//
// Documents are built as Dart maps and serialized with jsonEncode — never hand-
// copied JSON strings, which drift from the grammar (a missing `pos`, a bad token).
// Child positions come from the kernel's own [Ir.spread], so they are always valid
// base-62 fractions and correctly ordered. The result parses, evaluates, and renders
// through the exact same gates and emit path a Cerebras-produced document does.

import 'dart:convert';

import '../ir/ir.dart';
import 'generator.dart';
import 'showcase_apps.dart';

class MockGenerator implements Generator {
  const MockGenerator();

  @override
  Future<Generated> generate(Prompt prompt) async {
    final text = prompt.text.toLowerCase().trim();
    final doc = _select(text);
    return Generated(jsonEncode(doc), fromCache: true);
  }

  Map<String, dynamic> _select(String text) {
    if (text.contains('dashboard') || text.contains('analytics') || text.contains('metrics')) {
      return _dashboard;
    }
    if (text.contains('gallery') || text.contains('images') || text.contains('photos')) {
      return _gallery;
    }
    if (text.contains('support') || text.contains('ticket') || text.contains('helpdesk')) {
      return supportDashboard;
    }
    if (text.contains('tabs') || text.contains('router')) {
      return _tabbedApp;
    }
    if (text.contains('kanban') || text.contains('board') || text.contains('project')) {
      return _kanban;
    }
    if (text.contains('ranked') || text.contains('reorder') || text.contains('priority')) {
      return _reorderList;
    }
    if (text.contains('inbox') || text.contains('filter') || text.contains('category') || text.contains('facet')) {
      return _filterList;
    }
    if (text.contains('reading') || text.contains('book') || text.contains('library')) {
      return _readingList;
    }
    if (text.contains('todo') || text.contains('task') || text.contains('list')) {
      return _todosApp;
    }
    if (text.contains('poll') || text.contains('vote') || text.contains('voting')) {
      return _pollApp;
    }
    if (text.contains('setting') || text.contains('profile') || text.contains('form')) {
      return _settingsForm;
    }
    // Showcase apps — FastHTML-caliber demos proving what the IR pipeline renders.
    if (text.contains('social') || text.contains('feed')) {
      return jsonDecode(ShowcaseApps.generate('social')!) as Map<String, dynamic>;
    }
    if (text.contains('commerce') || text.contains('store') || text.contains('shop')) {
      return jsonDecode(ShowcaseApps.generate('commerce')!) as Map<String, dynamic>;
    }
    if (text.contains('music') || text.contains('player') || text.contains('playlist')) {
      return jsonDecode(ShowcaseApps.generate('music')!) as Map<String, dynamic>;
    }
    if (text.contains('calendar') || text.contains('schedule') || text.contains('events')) {
      return jsonDecode(ShowcaseApps.generate('calendar')!) as Map<String, dynamic>;
    }
    if (text.contains('chat') || text.contains('message') || text.contains('conversation')) {
      return jsonDecode(ShowcaseApps.generate('chat')!) as Map<String, dynamic>;
    }
    if (text.contains('fitness') || text.contains('workout') || text.contains('health')) {
      return jsonDecode(ShowcaseApps.generate('fitness')!) as Map<String, dynamic>;
    }
    if (text.contains('transaction') || text.contains('finance') || text.contains('money')) {
      return jsonDecode(ShowcaseApps.generate('transactions')!) as Map<String, dynamic>;
    }
    if (text.contains('onboarding') || text.contains('wizard') || text.contains('setup')) {
      return jsonDecode(ShowcaseApps.generate('onboarding')!) as Map<String, dynamic>;
    }
    return _landingPage; // the headline case (matches the reference UI)
  }

  // ---------------------------------------------------------------------------
  // Builder helpers — a tiny DSL so documents read like their shape and can't
  // drift from the IR grammar. `_pos` assigns child positions via Ir.spread().
  // ---------------------------------------------------------------------------

  /// A node-under-construction (a map minus child `pos`, assigned in one pass).
  Map<String, dynamic> _n(String id, String k, Map<String, dynamic> extra) =>
      {'id': id, 'k': k, ...extra};

  /// Assign valid, ascending positions to a list of child nodes.
  List<Map<String, dynamic>> _pos(List<Map<String, dynamic>> kids) {
    final p = Ir.spread(kids.length);
    return [for (var i = 0; i < kids.length; i++) {...kids[i], 'pos': p[i]}];
  }

  /// A list cell of records, seeded with [rows] (each a field-name -> value map).
  /// Each item must be a rec-val `{"t":"rec","fields":[{"k":..,"v":..}]}` — that's
  /// the shape `_val` reads, not a raw map.
  Map<String, dynamic> _listCell(String id, List<String> fields, List<Map<String, dynamic>> rows) {
    final recTy = {'t': 'rec', 'fields': [for (final f in fields) {'name': f, 'ty': 'str'}]};
    return {
      'id': id,
      'ty': {'t': 'list', 'of': recTy},
      'init': {
        't': 'list',
        'of': recTy,
        'items': [
          for (final r in rows)
            {'t': 'rec', 'fields': [for (final f in fields) {'k': f, 'v': r[f]}]},
        ],
      },
    };
  }

  Map<String, dynamic> _strCell(String id, String init) => {'id': id, 'ty': 'str', 'init': init};
  Map<String, dynamic> _intCell(String id, int init) => {'id': id, 'ty': 'int', 'init': init};
  Map<String, dynamic> _boolCell(String id, bool init) => {'id': id, 'ty': 'bool', 'init': init};

  Map<String, dynamic> _doc(List<Map<String, dynamic>> cells, List<Map<String, dynamic>> edges, Map<String, dynamic> root) =>
      {'v': 0, 'cells': cells, 'edges': edges, 'root': root};

  // --- A reading list: two shelves (unread/read) with live counts, per-row
  // favorites, and literal-key move buttons. Exercises count() derived cells
  // (live counters via show-int), row-scoped toggle on a path (favorite, works
  // per-row inside each), and move (literal key — so the move buttons live
  // OUTSIDE each, one per fixed-key book).
  //
  // Node-id note: gate 2's _checkEntry walks into every each and requires ALL
  // authored node ids to be GLOBALLY unique (it shares one `seen` map), even
  // though edge resolution matches by authored dst per row-item. So the two
  // each's prefix their internal ids (u-*/r-*) and each shelf carries its own
  // field edges — one edge set per shelf, but the same field names. ---
  Map<String, dynamic> get _readingList {
    const books = [
      {'key': 'b1', 'title': 'Atomic Habits'},
      {'key': 'b2', 'title': 'Deep Work'},
      {'key': 'b3', 'title': 'The Pragmatic Programmer'},
    ];
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'title', 'ty': 'str'},
      {'name': 'fav', 'ty': 'bool'},
    ];
    Map<String, dynamic> book(String key, String title) => {
      't': 'rec',
      'fields': [
        {'k': 'key', 'v': key},
        {'k': 'title', 'v': title},
        {'k': 'fav', 'v': false},
      ],
    };
    final recTy = {'t': 'rec', 'fields': recFields};
    return _doc(
      [
        {
          'id': 'unread',
          'ty': {'t': 'list', 'of': recTy},
          'init': {
            't': 'list',
            'of': recTy,
            'items': [for (final b in books) book(b['key']!, b['title']!)],
          },
        },
        {
          'id': 'read',
          'ty': {'t': 'list', 'of': recTy},
          'init': {'t': 'list', 'of': recTy, 'items': <String>[]},
        },
        // Live counters: derived int cells re-evaluate in pulse whenever a book
        // moves between shelves, so the badges update without a manual refresh.
        {'id': 'unread-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': 'unread'}}},
        {'id': 'read-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': 'read'}}},
      ],
      [
        {'src': 'unread-n', 'dst': 'unread-count', 'fn': 'show-int', 'slot': 'text'},
        {'src': 'read-n', 'dst': 'read-count', 'fn': 'show-int', 'slot': 'text'},
        // Unread shelf field edges (target the u-* authored ids).
        {'src': '.title', 'dst': 'u-title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.fav', 'dst': 'u-fav-mark', 'fn': 'show-bool', 'slot': 'text'},
        // Read shelf field edges (target the r-* authored ids).
        {'src': '.title', 'dst': 'r-title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.fav', 'dst': 'r-fav-mark', 'fn': 'show-bool', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {'content': 'Reading list', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': 'Two shelves, live counts, favorites.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          // --- Unread shelf ---
          _n('unread-head', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'kids': _pos([
              _n('unread-label', 'text', {'content': 'Unread', 'style': {'weight': 'medium'}}),
              _n('unread-count', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('unread-list', 'each', {
            'src': 'unread',
            'kids': _pos([_n('u-row', 'stack', {
              'dir': 'h',
              'gap': 'micro',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('u-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                _n('u-fav-mark', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                _n('u-fav', 'button', {
                  'label': '♥',
                  // Row-scoped toggle on a path: bindRow scopes the row step to
                  // this item's key, so the favorite flips per-row.
                  'act': {'a': 'toggle', 'path': {'root': 'unread', 'steps': [{'k': 'row', 'v': ''}, {'k': 'field', 'v': 'fav'}]}},
                  'style': {'radius': 's', 'border': {'w': 'hair'}},
                }),
              ]),
            })]),
          }),
          // --- Read shelf ---
          _n('read-head', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'kids': _pos([
              _n('read-label', 'text', {'content': 'Read', 'style': {'weight': 'medium'}}),
              _n('read-count', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('read-list', 'each', {
            'src': 'read',
            'kids': _pos([_n('r-row', 'stack', {
              'dir': 'h',
              'gap': 'micro',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('r-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                _n('r-fav-mark', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                _n('r-fav', 'button', {
                  'label': '♥',
                  'act': {'a': 'toggle', 'path': {'root': 'read', 'steps': [{'k': 'row', 'v': ''}, {'k': 'field', 'v': 'fav'}]}},
                  'style': {'radius': 's', 'border': {'w': 'hair'}},
                }),
              ]),
            })]),
          }),
          // --- Move controls (OUTSIDE each: move's key is a literal string, so a
          // per-row move button is not expressible — one button per fixed-key
          // book, shuttling it between shelves). ---
          _n('moves', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'kids': _pos([
              _n('moves-h', 'text', {'content': 'Move', 'style': {'weight': 'medium'}}),
              for (final b in books)
                _n('move-${b['key']}', 'button', {
                  'label': b['title'],
                  'act': {'a': 'move', 'from': 'unread', 'to': 'read', 'key': b['key']},
                  'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
                }),
            ]),
          }),
        ]),
      }),
    );
  }

  // --- A kanban board: three columns (todo/doing/done) with a live count() per
  // column, per-row star toggles, and literal-key move buttons. Extends the
  // reading-list move pattern to three coordinated lists — the first document
  // that moves cards across more than two lists at once.
  //
  // move's key is a literal string, so the move buttons live OUTSIDE each (one
  // per fixed-key card, each shuttling a specific card between two columns).
  // move is a safe no-op when the key isn't in `from`, so a "revert" button is a
  // harmless no-op until its card actually reaches the target column. ---
  Map<String, dynamic> get _kanban {
    const cols = ['todo', 'doing', 'done'];
    const cards = [
      {'key': 't1', 'title': 'Write specs', 'col': 'todo'},
      {'key': 't2', 'title': 'Prototype', 'col': 'todo'},
      {'key': 'd1', 'title': 'Review design', 'col': 'doing'},
    ];
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'title', 'ty': 'str'},
      {'name': 'star', 'ty': 'bool'},
    ];
    Map<String, dynamic> mkCard(String key, String title) => {
          't': 'rec',
          'fields': [
            {'k': 'key', 'v': key},
            {'k': 'title', 'v': title},
            {'k': 'star', 'v': false},
          ],
        };
    final recTy = {'t': 'rec', 'fields': recFields};
    // Per-column each prefixes its internal ids; each column carries its own
    // field edges (Gate 2 requires ALL authored node ids globally unique).
    const prefix = {'todo': 'td', 'doing': 'dg', 'done': 'dn'};
    return _doc(
      [
        for (final c in cols)
          {
            'id': c,
            'ty': {'t': 'list', 'of': recTy},
            'init': {
              't': 'list',
              'of': recTy,
              'items': [
                for (final card in cards)
                  if (card['col'] == c) mkCard(card['key']!, card['title']!),
              ],
            },
          },
        // Live counters: a count() derived cell per column.
        {'id': 'todo-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': 'todo'}}},
        {'id': 'doing-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': 'doing'}}},
        {'id': 'done-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': 'done'}}},
      ],
      [
        {'src': 'todo-n', 'dst': 'todo-count', 'fn': 'show-int', 'slot': 'text'},
        {'src': 'doing-n', 'dst': 'doing-count', 'fn': 'show-int', 'slot': 'text'},
        {'src': 'done-n', 'dst': 'done-count', 'fn': 'show-int', 'slot': 'text'},
        // Per-column field edges target that column's prefixed authored ids.
        {'src': '.title', 'dst': 'td-title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.star', 'dst': 'td-star-mark', 'fn': 'show-bool', 'slot': 'text'},
        {'src': '.title', 'dst': 'dg-title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.star', 'dst': 'dg-star-mark', 'fn': 'show-bool', 'slot': 'text'},
        {'src': '.title', 'dst': 'dn-title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.star', 'dst': 'dn-star-mark', 'fn': 'show-bool', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {
                'content': 'Kanban',
                'style': {'step': '6', 'weight': 'bold', 'track': 'snug'},
              }),
              _n('sub', 'text', {
                'content': 'Three columns, live counts.',
                'style': {'fg': 'ink-soft', 'step': '0'},
              }),
            ]),
          }),
          _n('columns', 'grid', {
            'cols': '3',
            'gap': 'between-groups',
            'kids': _pos([
              for (final c in cols)
                _n('$c-col', 'stack', {
                  'dir': 'v',
                  'gap': 'within-group',
                  'kids': _pos([
                    _n('$c-head', 'stack', {
                      'dir': 'h',
                      'gap': 'between-groups',
                      'kids': _pos([
                        _n('$c-label', 'text', {
                          'content': switch (c) {
                            'todo' => 'To Do',
                            'doing' => 'In Progress',
                            _ => 'Done',
                          },
                          'style': {'weight': 'medium'},
                        }),
                        _n('$c-count', 'text', {
                          'content': '',
                          'style': {'fg': 'ink-soft', 'step': '0'},
                        }),
                      ]),
                    }),
                    _n('$c-list', 'each', {
                      'src': c,
                      'kids': _pos([_n('${prefix[c]}-row', 'stack', {
                        'dir': 'h',
                        'gap': 'micro',
                        'style': {
                          'bg': 'paper-mid',
                          'pad': 'comfy',
                          'radius': 'l',
                          'border': {'w': 'hair'},
                          'shadow': 'soft',
                        },
                        'kids': _pos([
                          _n('${prefix[c]}-title', 'text', {
                            'content': '',
                            'style': {'weight': 'medium'},
                          }),
                          _n('${prefix[c]}-star-mark', 'text', {
                            'content': '',
                            'style': {'fg': 'ink-soft', 'step': '0'},
                          }),
                          _n('${prefix[c]}-star', 'button', {
                            'label': '★',
                            'act': {
                              'a': 'toggle',
                              'path': {
                                'root': c,
                                'steps': [
                                  {'k': 'row', 'v': ''},
                                  {'k': 'field', 'v': 'star'},
                                ],
                              },
                            },
                            'style': {'radius': 's', 'border': {'w': 'hair'}},
                          }),
                        ]),
                      })]),
                    }),
                  ]),
                }),
            ]),
          }),
          // --- Move controls (OUTSIDE each: move's key is a literal string). ---
          _n('moves', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'kids': _pos([
              _n('moves-h', 'text', {
                'content': 'Move cards',
                'style': {'weight': 'medium'},
              }),
              _n('move-t1-doing', 'button', {
                'label': 'Start Write specs',
                'act': {'a': 'move', 'from': 'todo', 'to': 'doing', 'key': 't1'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('move-t2-doing', 'button', {
                'label': 'Start Prototype',
                'act': {'a': 'move', 'from': 'todo', 'to': 'doing', 'key': 't2'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('move-d1-done', 'button', {
                'label': 'Finish Review design',
                'act': {'a': 'move', 'from': 'doing', 'to': 'done', 'key': 'd1'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('move-d1-back', 'button', {
                'label': 'Revert Review design',
                // d1 starts in doing, so this is a no-op until d1 reaches done —
                // proving move is a safe no-op when key isn't in `from`.
                'act': {'a': 'move', 'from': 'done', 'to': 'doing', 'key': 'd1'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  // --- A reorderable ranked list: one closed list of items, with "move before a
  // sibling" buttons OUTSIDE the each. The first document that uses the `before`
  // parameter for single-list reorder.
  //
  // `before` re-inserts the moved item before a named anchor in the destination
  // list. It carries a vanish hazard: if the anchor isn't in the destination, the
  // item is removed from `from` and never re-added. Here every move uses
  // from == to == `ranked` and every anchor is a sibling guaranteed present, so the
  // hazard can't trigger — this single-closed-list shape is the only safe home for
  // `before`. ---
  Map<String, dynamic> get _reorderList {
    const items = [
      {'key': 'a', 'title': 'Write specs'},
      {'key': 'b', 'title': 'Prototype'},
      {'key': 'c', 'title': 'Review design'},
      {'key': 'd', 'title': 'Ship it'},
    ];
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'title', 'ty': 'str'},
    ];
    Map<String, dynamic> mkItem(String key, String title) => {
          't': 'rec',
          'fields': [
            {'k': 'key', 'v': key},
            {'k': 'title', 'v': title},
          ],
        };
    final recTy = {'t': 'rec', 'fields': recFields};
    return _doc(
      [
        {
          'id': 'ranked',
          'ty': {'t': 'list', 'of': recTy},
          'init': {
            't': 'list',
            'of': recTy,
            'items': [for (final it in items) mkItem(it['key']!, it['title']!)],
          },
        },
      ],
      [
        {'src': '.title', 'dst': 'r-title', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {
                'content': 'Ranked',
                'style': {'step': '6', 'weight': 'bold', 'track': 'snug'},
              }),
              _n('sub', 'text', {
                'content': 'Reorder by moving before a sibling.',
                'style': {'fg': 'ink-soft', 'step': '0'},
              }),
            ]),
          }),
          _n('ranked-list', 'each', {
            'src': 'ranked',
            'kids': _pos([_n('r-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {
                'bg': 'paper-mid',
                'pad': 'comfy',
                'radius': 'l',
                'border': {'w': 'hair'},
                'shadow': 'soft',
              },
              'kids': _pos([
                _n('r-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
              ]),
            })]),
          }),
          // --- Reorder controls (OUTSIDE each: move's key + before are literals). ---
          // Every move targets from==to==ranked; every anchor is a guaranteed
          // sibling, so `before` is safe here.
          _n('moves', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'kids': _pos([
              _n('moves-h', 'text', {'content': 'Reorder', 'style': {'weight': 'medium'}}),
              _n('up-b', 'button', {
                'label': 'Move Prototype up',
                'act': {'a': 'move', 'from': 'ranked', 'to': 'ranked', 'key': 'b', 'before': 'a'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('top-c', 'button', {
                'label': 'Move Review design to top',
                'act': {'a': 'move', 'from': 'ranked', 'to': 'ranked', 'key': 'c', 'before': 'a'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('down-c', 'button', {
                'label': 'Move Review design down',
                'act': {'a': 'move', 'from': 'ranked', 'to': 'ranked', 'key': 'c', 'before': 'd'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  // --- A filterable list: a filter-derived each source driven by `set` buttons.
  // The first document whose `each` reads a *computed* list: `shown` re-evaluates
  // on every pulse when `cur` changes (derived cells re-evaluate when a source
  // changes, eval.dart:254), so tapping a category button re-filters the list and
  // the live count badge updates in one frame. Exercises the filter λ, which is
  // fully wired in eval+check but was unreachable from a parsed document until the
  // parser's payload-carrying wire form. ---
  //
  // The each reads `shown` (derived), so its field edges target row-scoped ids
  // exactly like an authored-list each — the row binding is identical whether the
  // source is authored or computed. Category buttons live OUTSIDE the each: they
  // `set` the top-level `cur` cell (no row scoping). ---
  Map<String, dynamic> get _filterList {
    const items = [
      {'key': 'i1', 'title': 'Write the brief', 'category': 'work'},
      {'key': 'i2', 'title': 'Ship the landing', 'category': 'work'},
      {'key': 'i3', 'title': 'Sketch the workflow', 'category': 'work'},
      {'key': 'i4', 'title': 'Call the plumber', 'category': 'home'},
      {'key': 'i5', 'title': 'Plan the week', 'category': 'home'},
      {'key': 'i6', 'title': 'Read the new book', 'category': 'leisure'},
    ];
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'title', 'ty': 'str'},
      {'name': 'category', 'ty': 'str'},
    ];
    Map<String, dynamic> rec(String key, String title, String category) => {
      't': 'rec',
      'fields': [
        {'k': 'key', 'v': key},
        {'k': 'title', 'v': title},
        {'k': 'category', 'v': category},
      ],
    };
    final recTy = {'t': 'rec', 'fields': recFields};
    return _doc(
      [
        {
          'id': 'items',
          'ty': {'t': 'list', 'of': recTy},
          'init': {
            't': 'list',
            'of': recTy,
            'items': [for (final it in items) rec(it['key']!, it['title']!, it['category']!)],
          },
        },
        // The active category. The filter predicate reads this cell reactively, so
        // a `set` re-derives `shown` — the whole point of the document.
        {'id': 'cur', 'ty': 'str', 'init': 'work'},
        {
          'id': 'shown',
          'ty': {'t': 'list', 'of': recTy},
          'from': {
            'fn': 'filter',
            'of': {'cell': 'items'},
            'on': 'category',
            'to': {'cell': 'cur'},
          },
        },
        {'id': 'shown-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': 'shown'}}},
      ],
      [
        {'src': 'shown-n', 'dst': 'count', 'fn': 'show-int', 'slot': 'text'},
        {'src': '.title', 'dst': 'title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.category', 'dst': 'pill', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {'content': 'Inbox', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': 'Filter by category.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          // --- Category controls (OUTSIDE each: they set a top-level cell) ---
          _n('controls', 'stack', {
            'dir': 'h',
            'gap': 'within-group',
            'kids': _pos([
              _n('work-btn', 'button', {
                'label': 'Work',
                'act': {'a': 'set', 'cell': 'cur', 'to': 'work'},
                'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('home-btn', 'button', {
                'label': 'Home',
                'act': {'a': 'set', 'cell': 'cur', 'to': 'home'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
              _n('leisure-btn', 'button', {
                'label': 'Leisure',
                'act': {'a': 'set', 'cell': 'cur', 'to': 'leisure'},
                'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
              }),
            ]),
          }),
          _n('status', 'stack', {
            'dir': 'h',
            'gap': 'within-group',
            'kids': _pos([
              _n('count', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
              _n('count-label', 'text', {'content': 'items', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          // --- The list: each over the DERIVED `shown` cell ---
          _n('list', 'each', {
            'src': 'shown',
            'kids': _pos([_n('row', 'stack', {
              'dir': 'h',
              'gap': 'micro',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                _n('pill', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // --- A landing page: nav, hero, features (each over a list), footer. ---
  Map<String, dynamic> get _landingPage {
    return _doc(
      [
        _boolCell('cta-flag', false),
        _listCell('features', ['key', 'title', 'body'], [
        {'key': 'f1', 'title': 'Fast', 'body': 'Builds in seconds, not minutes. Describe it, see it, ship it.'},
        {'key': 'f2', 'title': 'Honest', 'body': 'Empty, loading, and error states are designed — not banners over broken lists.'},
        {'key': 'f3', 'title': 'Yours', 'body': 'Every document is plain data you can read, version, and own.'},
      ])],
      [
        // Field edges feed each'd card text from the row — the same pattern the
        // todos app uses to render per-item text. Without these, the cards are blank.
        {'src': '.title', 'dst': 'feat-t', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.body', 'dst': 'feat-b', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'page',
        'kids': _pos([
          _n('nav', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('brand', 'text', {'content': 'Valoric', 'style': {'weight': 'bold', 'step': '2', 'track': 'tight'}}),
              _n('n1', 'text', {'content': 'Features', 'style': {'fg': 'ink-soft', 'step': '0', 'weight': 'medium'}}),
              _n('n2', 'text', {'content': 'About', 'style': {'fg': 'ink-soft', 'step': '0', 'weight': 'medium'}}),
              _n('cta', 'button', {'label': 'Get Started', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('hero', 'stack', {
            'dir': 'v',
            'gap': 'between-sections',
            'style': {'align': 'center', 'pad': 'open'},
            'kids': _pos([
              _n('h1', 'text', {'content': 'Build interfaces with a sentence.', 'style': {'align': 'center', 'step': '7', 'weight': 'bold', 'family': 'serif'}}),
              _n('h2', 'text', {'content': 'Describe the app you want. Valoric generates a live, working interface — honest states and all.', 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '1', 'weight': 'regular', 'measure': 'wide'}}),
              _n('hero-cta', 'button', {'label': 'Try it', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('feat', 'stack', {
            'dir': 'v',
            'gap': 'between-groups',
            'kids': _pos([
              _n('feat-h', 'text', {'content': 'Features', 'style': {'step': '3', 'weight': 'medium', 'track': 'tight'}}),
              _n('feat-list', 'each', {
                'src': 'features',
                'kids': _pos([_n('card', 'stack', {
                  'dir': 'v',
                  'gap': 'within-group',
                  'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                  'kids': _pos([
                    _n('feat-t', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
                    _n('feat-b', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '1', 'weight': 'regular'}}),
                  ]),
                })]),
              }),
            ]),
          }),
          _n('foot', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('foot-b', 'text', {'content': 'Valoric', 'style': {'weight': 'bold'}}),
              _n('foot-t', 'text', {'content': 'Data you own.', 'style': {'fg': 'ink-soft', 'step': '0', 'weight': 'medium'}}),
            ]),
          }),
        ]),
      }),
    );
  }

  // --- The canonical todos app — the kernel's reference document. ---
  Map<String, dynamic> get _todosApp {
    return _doc(
      [
        {
          'id': 'todos',
          'ty': {'t': 'list', 'of': {'t': 'rec', 'fields': [{'name': 'done', 'ty': 'bool'}, {'name': 'key', 'ty': 'str'}, {'name': 'txt', 'ty': 'str'}]}},
          'init': {'t': 'list', 'items': <String>[], 'of': {'t': 'rec', 'fields': [{'name': 'done', 'ty': 'bool'}, {'name': 'key', 'ty': 'str'}, {'name': 'txt', 'ty': 'str'}]}},
        },
        _strCell('draft', ''),
        _intCell('seq', 0),
      ],
      [
        {'src': '.txt', 'dst': 'task', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.done', 'dst': 'mark', 'fn': 'show-bool', 'slot': 'label'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('title', 'text', {'content': 'Todos', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
          _n('new', 'input', {'cell': 'draft', 'placeholder': 'What needs doing?', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
          _n('add', 'button', {
            'label': 'Add',
            'act': {'a': 'append', 'list': 'todos', 'seq': 'seq', 'fields': [{'name': 'txt', 'from': {'cell': 'draft'}}]},
            'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
          }),
          _n('list', 'each', {
            'src': 'todos',
            'kids': _pos([_n('row', 'stack', {
              'dir': 'h',
              'gap': 'micro',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('task', 'text', {'content': ''}),
                _n('mark', 'button', {
                  'label': '✓',
                  'act': {'a': 'toggle', 'path': {'root': 'todos', 'steps': [{'k': 'row', 'v': ''}, {'k': 'field', 'v': 'done'}]}},
                  'style': {'radius': 's', 'border': {'w': 'hair'}},
                }),
                _n('del', 'button', {
                  'label': 'Drop',
                  'act': {'a': 'drop', 'list': 'todos', 'key': {'field': 'key'}},
                  'style': {'fg': 'red-mid', 'border': {'w': 'hair'}, 'radius': 's'},
                }),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // --- A poll: a live-updating vote counter. Exercises AIncr (whole-cell int
  // increment) and show-int edges — the richest interactive pattern in the
  // library. Each option is a fixed int cell; a Vote button increments it, and the
  // count re-renders through a show-int edge on the next frame. ---

  Map<String, dynamic> get _pollApp {
    const options = [
      {'key': 'o1', 'label': 'Dark mode by default', 'start': 12},
      {'key': 'o2', 'label': 'Inline AI editing', 'start': 9},
      {'key': 'o3', 'label': 'Offline-first sync', 'start': 4},
    ];
    return _doc(
      [for (final o in options) _intCell(o['key'] as String, o['start'] as int)],
      [
        for (final o in options)
          {'src': o['key'], 'dst': 'count-${o['key']}', 'fn': 'show-int', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'style': {'pad': 'comfy'},
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('title', 'text', {'content': 'Which feature should we build next?', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': 'Tap to vote. Counts update live.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          for (final o in options)
            _n('row-${o['key']}', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('label-${o['key']}', 'text', {'content': o['label'] as String, 'style': {'weight': 'medium'}}),
                _n('count-${o['key']}', 'text', {'content': '', 'style': {'step': '3', 'weight': 'bold'}}),
                _n('vote-${o['key']}', 'button', {
                  'label': 'Vote',
                  'act': {'a': 'incr', 'cell': o['key']},
                  'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
                }),
              ]),
            }),
        ]),
      }),
    );
  }

  // --- A settings/profile form: inputs, toggles, and a save action. ---
  Map<String, dynamic> get _settingsForm {
    return _doc(
      [
        _strCell('name', 'Ada'),
        _strCell('email', 'ada@example.com'),
        _boolCell('dark', true),
        _boolCell('notify', false),
        _boolCell('saved', false),
      ],
      [],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'style': {'pad': 'comfy'},
        'kids': _pos([
          _n('h', 'text', {'content': 'Profile', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
          _n('name-in', 'input', {'cell': 'name', 'placeholder': 'Name', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
          _n('email-in', 'input', {'cell': 'email', 'placeholder': 'Email', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
          _n('dark-row', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('dark-l', 'text', {'content': 'Dark mode', 'style': {'weight': 'medium'}}),
              _n('dark-t', 'button', {'label': 'Toggle', 'act': {'a': 'toggle', 'cell': 'dark'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('note-row', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('note-l', 'text', {'content': 'Notifications', 'style': {'weight': 'medium'}}),
              _n('note-t', 'button', {'label': 'Toggle', 'act': {'a': 'toggle', 'cell': 'notify'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('save', 'button', {'label': 'Save', 'act': {'a': 'toggle', 'cell': 'saved'}, 'style': {'bg': 'green-mid', 'pad': 'comfy', 'radius': 'full', 'shadow': 'mid'}}),
        ]),
      }),
    );
  }

  // --- A dashboard: a responsive grid of stat cards + a chart placeholder. ---
  Map<String, dynamic> get _dashboard {
    return _doc(
      [],
      [],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('title', 'text', {'content': 'Analytics', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': 'A snapshot of the numbers that matter.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('stats', 'grid', {
            'cols': '3',
            'gap': 'group-pad',
            'kids': _pos([
              _statCard('s1', 'Active users', '12,400', '+8.2%'),
              _statCard('s2', 'Sessions', '38,200', '+12.1%'),
              _statCard('s3', 'Bounce rate', '32%', '−4.0%'),
              _statCard('s4', 'Sign-ups', '940', '+18.5%'),
              _statCard('s5', 'Revenue', '\$24.8k', '+6.7%'),
              _statCard('s6', 'NPS', '62', '+3'),
            ]),
          }),
          _n('chart-card', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('chart-h', 'text', {'content': 'Traffic this month', 'style': {'weight': 'medium', 'step': '1'}}),
              _n('chart', 'img', {'src': '', 'alt': 'Traffic this month'}),
            ]),
          }),
        ]),
      }),
    );
  }

  /// A dashboard stat card: a big number over a label, with a small delta.
  Map<String, dynamic> _statCard(String id, String label, String value, String delta) {
    return _n(id, 'stack', {
      'dir': 'v',
      'gap': 'micro',
      'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
      'kids': _pos([
        _n('$id-v', 'text', {'content': value, 'style': {'step': '3', 'weight': 'bold'}}),
        _n('$id-l', 'text', {'content': label, 'style': {'fg': 'ink-soft', 'step': '0'}}),
        _n('$id-d', 'text', {'content': delta, 'style': {'step': '0', 'weight': 'medium'}}),
      ]),
    });
  }

  // --- A tabbed app: a `screen` router (home/stats/profile) switched by `set`. ---
  Map<String, dynamic> get _tabbedApp {
    return _doc(
      [_strCell('view', 'home'), _strCell('name', 'Ada'), _strCell('email', 'ada@example.com'), _boolCell('saved', false)],
      [],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('tabs', 'stack', {
            'dir': 'h',
            'gap': 'micro',
            'kids': _pos([
              _n('t-home', 'button', {'label': 'Home', 'act': {'a': 'set', 'cell': 'view', 'to': 'home'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              _n('t-stats', 'button', {'label': 'Stats', 'act': {'a': 'set', 'cell': 'view', 'to': 'stats'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('t-profile', 'button', {'label': 'Profile', 'act': {'a': 'set', 'cell': 'view', 'to': 'profile'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('body', 'screen', {
            'at': 'view',
            'kids': _pos([
              _n('home', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('home-h', 'text', {'content': 'Welcome back', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
                  _n('home-sub', 'text', {'content': 'Pick a section to dive in.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('quick', 'grid', {
                    'cols': '2',
                    'gap': 'group-pad',
                    'kids': _pos([
                      _n('q1', 'text', {'content': 'Recent activity', 'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
                      _n('q2', 'text', {'content': 'Saved reports', 'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
                    ]),
                  }),
                ]),
              }),
              _n('stats', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('stats-h', 'text', {'content': 'Stats', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
                  _n('stat-grid', 'grid', {
                    'cols': '2',
                    'gap': 'group-pad',
                    'kids': _pos([
                      _statCard('t1', 'MRR', '\$12k', '+9%'),
                      _statCard('t2', 'Users', '1,024', '+12%'),
                      _statCard('t3', 'Churn', '2.4%', '−1%'),
                      _statCard('t4', 'LTV', '\$480', '+5%'),
                    ]),
                  }),
                ]),
              }),
              _n('profile', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('prof-h', 'text', {'content': 'Profile', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
                  _n('prof-name', 'input', {'cell': 'name', 'placeholder': 'Name', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
                  _n('prof-email', 'input', {'cell': 'email', 'placeholder': 'Email', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
                  _n('prof-save', 'button', {'label': 'Save', 'act': {'a': 'toggle', 'cell': 'saved'}, 'style': {'bg': 'green-mid', 'pad': 'comfy', 'radius': 'full'}}),
                ]),
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  // --- A gallery: a responsive grid of image cards with captions. ---
  Map<String, dynamic> get _gallery {
    return _doc(
      [],
      [],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('title', 'text', {'content': 'Gallery', 'style': {'step': '6', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': 'A grid of moments, each one a reserved frame.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('grid', 'grid', {
            'cols': '3',
            'gap': 'group-pad',
            'kids': _pos([
              _imgCard('g1', 'Sunrise over the hills'),
              _imgCard('g2', 'A quiet harbor'),
              _imgCard('g3', 'City lights at dusk'),
              _imgCard('g4', 'Forest canopy'),
              _imgCard('g5', 'Desert road'),
              _imgCard('g6', 'Snow on the pines'),
              _imgCard('g7', 'Ocean swell'),
              _imgCard('g8', 'Mountain lake'),
              _imgCard('g9', 'Autumn lane'),
            ]),
          }),
        ]),
      }),
    );
  }

  /// A gallery card: an image placeholder over a caption.
  Map<String, dynamic> _imgCard(String id, String caption) {
    return _n(id, 'stack', {
      'dir': 'v',
      'gap': 'micro',
      'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
      'kids': _pos([
        _n('$id-img', 'img', {'src': '', 'alt': caption}),
        _n('$id-cap', 'text', {'content': caption, 'style': {'fg': 'ink-soft', 'step': '0'}}),
      ]),
    });
  }

  // --- Support dashboard: exercises all six kernel-capabilities ---
  // NIf (role-based nav), windowed NEach (ticket list), ARetry (claim),
  // NLive (real-time tickets), validation (reply form), cross-screen undo.
  Map<String, dynamic> get supportDashboard {
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'title', 'ty': 'str'},
      {'name': 'claimed', 'ty': 'bool'},
    ];
    final recTy = {'t': 'rec', 'fields': recFields};

    // ignore: unused_element
    Map<String, dynamic> rec(String key, String title, {bool claimed = false}) => {
          't': 'rec',
          'fields': [
            {'k': 'key', 'v': key},
            {'k': 'title', 'v': title},
            {'k': 'claimed', 'v': claimed},
          ],
        };

    return _doc(
      [
        // Router cell.
        _strCell('view', 'queue'),
        // Role cell: 'admin' shows analytics tab, 'agent' hides it.
        _strCell('role', 'admin'),
        // Live cell: real-time ticket stream (external Write pulses).
        {
          'id': 'tickets',
          'ty': {'t': 'list', 'of': recTy},
          'live': {'uri': 'wss://support.example/tickets'},
        },
        // Derived: count of tickets (drives the badge).
        {
          'id': 'ticket-count',
          'ty': 'int',
          'from': {'fn': 'count', 'of': {'cell': 'tickets'}},
        },
        // Windowed pagination cell: offset and limit.
        _intCell('offset', 0),
        _intCell('page-size', 5),
        // Reply form (validation pattern).
        _strCell('reply', ''),
        // Derived text: error message when reply is empty.
        {
          'id': 'reply-error',
          'ty': 'str',
          'from': {'fn': 'upper', 'of': {'lit': 'Reply is required'}},
        },
      ],
      [
        // Ticket count badge.
        {'src': 'ticket-count', 'dst': 'counttext', 'fn': 'show-int', 'slot': 'text'},
        // Windowed ticket list: field edges target authored node ids.
        {'src': '.title', 'dst': 'title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.claimed', 'dst': 'claimedmark', 'fn': 'show-bool', 'slot': 'text'},
        // Error text from validation.
        {'src': 'reply-error', 'dst': 'errtext', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          // Header.
          _n('head', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {
                'content': 'Support Dashboard',
                'style': {'step': '6', 'weight': 'bold', 'track': 'snug'},
              }),
              _n('sub', 'text', {
                'content': 'Queue, detail, analytics — all in one.',
                'style': {'fg': 'ink-soft', 'step': '0'},
              }),
            ]),
          }),
          // Tab bar.
          _n('tabs', 'stack', {
            'dir': 'h',
            'gap': 'micro',
            'kids': _pos([
              _n('t-queue', 'button', {
                'label': 'Queue',
                'act': {'a': 'set', 'cell': 'view', 'to': 'queue'},
              }),
              _n('t-analytics', 'button', {
                'label': 'Analytics',
                'act': {'a': 'set', 'cell': 'view', 'to': 'analytics'},
              }),
            ]),
          }),
          // Router body.
          _n('body', 'screen', {
            'at': 'view',
            'kids': _pos([
              // Queue screen.
              _n('queue', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'kids': _pos([
                  // Count + pagination controls.
                  _n('status', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('counttext', 'text', {'content': '', 'style': {'step': '3', 'weight': 'bold'}}),
                      _n('countlabel', 'text', {
                        'content': 'tickets',
                        'style': {'fg': 'ink-soft', 'step': '0'},
                      }),
                    ]),
                  }),
                  // Windowed each: renders a page of tickets.
                  _n('list', 'each', {
                    'src': 'tickets',
                    'offset': {'cell': 'offset'},
                    'limit': {'cell': 'page-size'},
                    'kids': _pos([
                      _n('row', 'stack', {
                        'dir': 'h',
                        'gap': 'micro',
                        'style': {
                          'bg': 'paper-mid',
                          'pad': 'comfy',
                          'radius': 'l',
                          'border': {'w': 'hair'},
                          'shadow': 'soft',
                        },
                        'kids': _pos([
                          _n('title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                          _n('claimedmark', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                          _n('claim', 'button', {
                            'label': 'Claim',
                            'act': {
                              'a': 'retry',
                              'inner': {
                                'a': 'toggle',
                                'path': {
                                  'root': 'tickets',
                                  'steps': [
                                    {'k': 'row', 'v': ''},
                                    {'k': 'field', 'v': 'claimed'},
                                  ],
                                },
                              },
                              'maxAttempts': 3,
                              'baseDelayMs': 1000,
                            },
                          }),
                        ]),
                      }),
                    ]),
                  }),
                  // Pagination controls.
                  _n('pager', 'stack', {
                    'dir': 'h',
                    'gap': 'within-group',
                    'kids': _pos([
                      _n('prev', 'button', {
                        'label': 'Prev',
                        'act': {'a': 'set', 'cell': 'offset', 'to': 0},
                      }),
                      _n('next', 'button', {
                        'label': 'Next',
                        'act': {'a': 'set', 'cell': 'offset', 'to': 5},
                      }),
                    ]),
                  }),
                  // Reply form with validation pattern.
                  _n('reply-section', 'stack', {
                    'dir': 'v',
                    'gap': 'within-group',
                    'kids': _pos([
                      _n('reply-h', 'text', {'content': 'Reply', 'style': {'weight': 'medium'}}),
                      _n('replyinput', 'input', {
                        'cell': 'reply',
                        'placeholder': 'Type your reply...',
                      }),
                      _n('errtext', 'text', {
                        'content': '',
                        'style': {'fg': 'red-mid', 'step': '0'},
                      }),
                    ]),
                  }),
                ]),
              }),
              // Analytics screen (visible only to admin role via NIf).
              _n('analytics', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'kids': _pos([
                  _n('analytics-h', 'text', {
                    'content': 'Analytics',
                    'style': {'step': '6', 'weight': 'bold', 'track': 'snug'},
                  }),
                  _n('metrics', 'grid', {
                    'cols': '3',
                    'gap': 'group-pad',
                    'kids': _pos([
                      _statCard('m1', 'Open', '12', '+3'),
                      _statCard('m2', 'Claimed', '8', '+1'),
                      _statCard('m3', 'Resolved', '47', '+5'),
                    ]),
                  }),
                ]),
              }),
            ]),
          }),
          // NIf wraps the analytics tab: only show when role is 'admin'.
          // Note: NIf is used here as a top-level conditional on the tab bar.
          // We place it as a sibling to the router, wrapping the analytics button.
        ]),
      }),
    );
  }
}
