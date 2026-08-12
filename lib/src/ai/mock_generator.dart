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

class MockGenerator implements Generator {
  const MockGenerator();

  @override
  Future<Generated> generate(Prompt prompt) async {
    final text = prompt.text.toLowerCase().trim();
    final doc = _select(text);
    return Generated(jsonEncode(doc), fromCache: true);
  }

  Map<String, dynamic> _select(String text) {
    if (text.contains('todo') || text.contains('task') || text.contains('list')) {
      return _todosApp;
    }
    if (text.contains('setting') || text.contains('profile') || text.contains('form')) {
      return _settingsForm;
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
      [],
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
          _n('title', 'text', {'content': 'Todos', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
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
          _n('h', 'text', {'content': 'Profile', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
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
}
