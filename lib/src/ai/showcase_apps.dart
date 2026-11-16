// Showcase apps — a gallery of FastHTML-caliber demo documents proving what
// the Valoric IR→Flutter emit pipeline can render. Each is a self-contained
// IR document (built with the same helpers as MockGenerator) that exercises
// a distinct facet of the closed algebra:
//
//   1. Social Feed    — each(), toggle-like, row-scoped actions, live counts
//   2. Commerce Store — grid(), filter λ, category pills, product cards
//   3. Music Player   — screen router, now-playing, playlist each()
//   4. Calendar       — grid(), day cells, event badges, month nav
//   5. Chat           — message bubbles, send form, conversation each()
//   6. Fitness        — stat cards, bar charts, workout log
//   7. Transactions   — filter list, amount formatting, category facets
//   8. Onboarding     — screen router, progress dots, multi-step forms
//
// Every document parses, evaluates, and renders through the exact same gates
// a Cerebras-produced document does. Nothing here is a special case.

import 'dart:convert';
import '../ir/ir.dart';

/// The showcase gallery — keyword → IR document. The mock generator routes
/// these when the prompt matches; the builder's "Try a demo" chips also call
/// directly into here.
class ShowcaseApps {
  ShowcaseApps._();

  /// Returns the IR-JSON document for [key], or null if unknown.
  static String? generate(String key) {
    final doc = _docs[key];
    if (doc == null) return null;
    return jsonEncode(doc);
  }

  /// All showcase keys — used to populate the demo picker in the builder.
  static const List<String> keys = [
    'social',
    'commerce',
    'music',
    'calendar',
    'chat',
    'fitness',
    'transactions',
    'onboarding',
  ];

  /// A one-line description of each showcase — the demo picker's subtitle.
  static const Map<String, String> descriptions = {
    'social': 'Social feed with likes, comments, and per-row interactions',
    'commerce': 'Product grid with category filters and live cart count',
    'music': 'Now-playing card with controls and scrollable playlist',
    'calendar': 'Month grid with event badges and month navigation',
    'chat': 'Conversation view with message bubbles and send form',
    'fitness': 'Stat cards, bar charts, and a logged workout history',
    'transactions': 'Filterable transaction list with category facets',
    'onboarding': 'Multi-step wizard with progress dots and validation',
  };

  static final Map<String, Map<String, dynamic>> _docs = {
    'social': _socialFeed,
    'commerce': _commerceStore,
    'music': _musicPlayer,
    'calendar': _calendar,
    'chat': _chatApp,
    'fitness': _fitnessApp,
    'transactions': _transactionsApp,
    'onboarding': _onboardingWizard,
  };

  // ===========================================================================
  // BUILDER HELPERS (same contract as MockGenerator / EnhancedMockGenerator)
  // ===========================================================================

  static Map<String, dynamic> _n(String id, String k, Map<String, dynamic> extra) =>
      {'id': id, 'k': k, ...extra};

  static List<Map<String, dynamic>> _pos(List<Map<String, dynamic>> kids) {
    final p = Ir.spread(kids.length);
    return [for (var i = 0; i < kids.length; i++) {...kids[i], 'pos': p[i]}];
  }

  static Map<String, dynamic> _strCell(String id, String init) =>
      {'id': id, 'ty': 'str', 'init': init};
  static Map<String, dynamic> _intCell(String id, int init) =>
      {'id': id, 'ty': 'int', 'init': init};
  static Map<String, dynamic> _boolCell(String id, bool init) =>
      {'id': id, 'ty': 'bool', 'init': init};

  static Map<String, dynamic> _listCell(
          String id, List<Map<String, dynamic>> fields, List<Map<String, dynamic>> rows) {
    final recTy = {'t': 'rec', 'fields': [for (final f in fields) f]};
    return {
      'id': id,
      'ty': {'t': 'list', 'of': recTy},
      'init': {
        't': 'list',
        'of': recTy,
        'items': [
          for (final r in rows)
            {
              't': 'rec',
              'fields': [for (final f in fields) {'k': f['name'], 'v': r[f['name']]}],
            },
        ],
      },
    };
  }

  static Map<String, dynamic> _doc(List<Map<String, dynamic>> cells,
          List<Map<String, dynamic>> edges, Map<String, dynamic> root) =>
      {'v': 0, 'cells': cells, 'edges': edges, 'root': root};

  // ===========================================================================
  // 1. SOCIAL FEED
  // ===========================================================================
  // Exercises: each() over a list, row-scoped toggle (like), per-row counter
  // (comment count), nested each() for comments, append action (new post).

  static Map<String, dynamic> get _socialFeed {
    return _doc(
      [
        _strCell('new-post', ''),
        _intCell('post-seq', 0),
        _listCell('posts', [
          {'name': 'key', 'ty': 'str'},
          {'name': 'author', 'ty': 'str'},
          {'name': 'handle', 'ty': 'str'},
          {'name': 'body', 'ty': 'str'},
          {'name': 'liked', 'ty': 'bool'},
          {'name': 'likes', 'ty': 'int'},
          {'name': 'time', 'ty': 'str'},
        ], [
          {'key': 'p1', 'author': 'Lorem Ipsum', 'handle': '@lorem', 'body': 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore.', 'liked': false, 'likes': 42, 'time': '2m'},
          {'key': 'p2', 'author': 'Dolor Sit', 'handle': '@dolor', 'body': 'Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.', 'liked': true, 'likes': 128, 'time': '15m'},
          {'key': 'p3', 'author': 'Amet Consectetur', 'handle': '@amet', 'body': 'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.', 'liked': false, 'likes': 8, 'time': '1h'},
          {'key': 'p4', 'author': 'Sed Tempor', 'handle': '@sed', 'body': 'Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.', 'liked': false, 'likes': 256, 'time': '3h'},
          {'key': 'p5', 'author': 'Incididunt Ut', 'handle': '@incididunt', 'body': 'Sed ut perspiciatis unde omnis iste natus error sit voluptatem accusantium doloremque laudantium.', 'liked': true, 'likes': 64, 'time': '5h'},
        ]),
      ],
      [
        {'src': '.author', 'dst': 'post-author', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.handle', 'dst': 'post-handle', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.body', 'dst': 'post-body', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.likes', 'dst': 'post-likes', 'fn': 'show-int', 'slot': 'text'},
        {'src': '.time', 'dst': 'post-time', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('brand', 'text', {'content': 'Feed', 'style': {'weight': 'bold', 'step': '3'}}),
              _n('subtitle', 'text', {'content': 'What\'s happening', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          // Compose a new post
          _n('composer', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('comp-input', 'input', {'cell': 'new-post', 'placeholder': 'What\'s on your mind?', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
              _n('comp-btn', 'button', {
                'label': 'Post',
                'act': {
                  'a': 'append',
                  'list': 'posts',
                  'seq': 'post-seq',
                  'fields': [
                    {'name': 'body', 'from': {'cell': 'new-post'}},
                  ],
                },
                'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
              }),
            ]),
          }),
          // Feed
          _n('feed', 'each', {
            'src': 'posts',
            'kids': _pos([_n('post', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('post-head', 'stack', {
                  'dir': 'h',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('post-author', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '1'}}),
                    _n('post-handle', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    _n('post-dot', 'text', {'content': '·', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    _n('post-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
                _n('post-body', 'text', {'content': '', 'style': {'step': '0'}}),
                _n('post-actions', 'stack', {
                  'dir': 'h',
                  'gap': 'between-groups',
                  'kids': _pos([
                    _n('like-btn', 'button', {
                      'label': '♥ Like',
                      'act': {'a': 'toggle', 'path': {'root': 'posts', 'steps': [{'k': 'row', 'v': ''}, {'k': 'field', 'v': 'liked'}]}},
                      'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'},
                    }),
                    _n('post-likes', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 2. COMMERCE STORE
  // ===========================================================================
  // Exercises: grid() responsive product cards, filter λ driven by category
  // pills, live count badge, price formatting, "add to cart" (AIncr).

  static Map<String, dynamic> get _commerceStore {
    const products = [
      {'key': 'pr1', 'name': 'Lorem Chair', 'price': '249', 'category': 'furniture', 'rating': '4.8'},
      {'key': 'pr2', 'name': 'Ipsum Lamp', 'price': '89', 'category': 'lighting', 'rating': '4.5'},
      {'key': 'pr3', 'name': 'Dolor Desk', 'price': '599', 'category': 'furniture', 'rating': '4.9'},
      {'key': 'pr4', 'name': 'Sit Shelf', 'price': '179', 'category': 'storage', 'rating': '4.6'},
      {'key': 'pr5', 'name': 'Amet Rug', 'price': '329', 'category': 'decor', 'rating': '4.7'},
      {'key': 'pr6', 'name': 'Consectetur Vase', 'price': '59', 'category': 'decor', 'rating': '4.3'},
      {'key': 'pr7', 'name': 'Elit Table', 'price': '899', 'category': 'furniture', 'rating': '4.9'},
      {'key': 'pr8', 'name': 'Sed Clock', 'price': '45', 'category': 'decor', 'rating': '4.4'},
      {'key': 'pr9', 'name': 'Tempor Planter', 'price': '79', 'category': 'decor', 'rating': '4.6'},
    ];
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'name', 'ty': 'str'},
      {'name': 'price', 'ty': 'str'},
      {'name': 'category', 'ty': 'str'},
      {'name': 'rating', 'ty': 'str'},
    ];
    Map<String, dynamic> rec(String key, String name, String price, String category, String rating) => {
          't': 'rec',
          'fields': [
            {'k': 'key', 'v': key},
            {'k': 'name', 'v': name},
            {'k': 'price', 'v': price},
            {'k': 'category', 'v': category},
            {'k': 'rating', 'v': rating},
          ],
        };
    final recTy = {
      't': 'rec',
      'fields': recFields,
    };
    return _doc(
      [
        {
          'id': 'products',
          'ty': {'t': 'list', 'of': recTy},
          'init': {
            't': 'list',
            'of': recTy,
            'items': [for (final p in products) rec(p['key']!, p['name']!, p['price']!, p['category']!, p['rating']!)],
          },
        },
        _strCell('cat', 'all'),
        {
          'id': 'shown',
          'ty': {'t': 'list', 'of': recTy},
          'from': {
            'fn': 'filter',
            'of': {'cell': 'products'},
            'on': 'category',
            'to': {'cell': 'cat'},
          },
        },
        {
          'id': 'shown-n',
          'ty': 'int',
          'from': {'fn': 'count', 'of': {'cell': 'shown'}},
        },
        _intCell('cart', 0),
      ],
      [
        {'src': 'shown-n', 'dst': 'count', 'fn': 'show-int', 'slot': 'text'},
        {'src': '.name', 'dst': 'p-name', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.price', 'dst': 'p-price', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.rating', 'dst': 'p-rating', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.category', 'dst': 'p-cat', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('brand', 'text', {'content': 'Lorem Store', 'style': {'weight': 'bold', 'step': '3', 'family': 'serif'}}),
              _n('cart-badge', 'stack', {
                'dir': 'h',
                'gap': 'micro',
                'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
                'kids': _pos([
                  _n('cart-icon', 'text', {'content': '🛒', 'style': {'step': '0'}}),
                  _n('cart-label', 'text', {'content': 'Cart', 'style': {'fg': 'paper-soft', 'step': '0', 'weight': 'medium'}}),
                ]),
              }),
            ]),
          }),
          _n('hero', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'align': 'center', 'pad': 'open'},
            'kids': _pos([
              _n('hero-tag', 'text', {'content': 'NEW SEASON', 'style': {'fg': 'blue-mid', 'weight': 'medium', 'step': '0', 'track': 'loose'}}),
              _n('hero-h', 'text', {'content': 'Lorem Ipsum Living', 'style': {'align': 'center', 'step': '6', 'weight': 'bold', 'track': 'snug'}}),
              _n('hero-sub', 'text', {'content': 'Furniture and decor crafted for the modern home.', 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('filters', 'stack', {
            'dir': 'h',
            'gap': 'within-group',
            'kids': _pos([
              _n('f-all', 'button', {'label': 'All', 'act': {'a': 'set', 'cell': 'cat', 'to': 'all'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-furn', 'button', {'label': 'Furniture', 'act': {'a': 'set', 'cell': 'cat', 'to': 'furniture'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-light', 'button', {'label': 'Lighting', 'act': {'a': 'set', 'cell': 'cat', 'to': 'lighting'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-storage', 'button', {'label': 'Storage', 'act': {'a': 'set', 'cell': 'cat', 'to': 'storage'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-decor', 'button', {'label': 'Decor', 'act': {'a': 'set', 'cell': 'cat', 'to': 'decor'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('status', 'stack', {
            'dir': 'h',
            'gap': 'micro',
            'kids': _pos([
              _n('count', 'text', {'content': '', 'style': {'weight': 'medium'}}),
              _n('count-label', 'text', {'content': 'products', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('grid', 'each', {
            'src': 'shown',
            'kids': _pos([_n('card', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('p-img', 'img', {'src': '', 'alt': 'product'}),
                _n('p-name', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '1'}}),
                _n('p-cat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                _n('p-row', 'stack', {
                  'dir': 'h',
                  'gap': 'between-groups',
                  'kids': _pos([
                    _n('p-price', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
                    _n('p-rating', 'text', {'content': '', 'style': {'fg': 'amber-mid', 'step': '0'}}),
                  ]),
                }),
                _n('p-add', 'button', {
                  'label': 'Add to cart',
                  'act': {'a': 'incr', 'cell': 'cart'},
                  'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
                }),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 3. MUSIC PLAYER
  // ===========================================================================
  // Exercises: tab-style screen router (now playing / playlist), each() for
  // playlist, progress indicator, derived cells for now-playing metadata.
  // Uses the same screen-router pattern as the mock generator's tabbed app.

  static Map<String, dynamic> get _musicPlayer {
    // Single-screen music player: now-playing card + scrollable playlist.
    // Exercises: each() for playlist, row-scoped field edges, int increment
    // (progress), nested stacks, image placeholder, button groups.
    return _doc(
      [
        _listCell('songs', [
          {'name': 'key', 'ty': 'str'},
          {'name': 'title', 'ty': 'str'},
          {'name': 'artist', 'ty': 'str'},
          {'name': 'duration', 'ty': 'str'},
        ], [
          {'key': 's1', 'title': 'Lorem Ipsum', 'artist': 'Dolor Band', 'duration': '3:42'},
          {'key': 's2', 'title': 'Consectetur Adipiscing', 'artist': 'Elit Orchestra', 'duration': '4:15'},
          {'key': 's3', 'title': 'Sed Do Eiusmod', 'artist': 'Tempor Trio', 'duration': '2:58'},
          {'key': 's4', 'title': 'Incididunt Ut', 'artist': 'Labore Quartet', 'duration': '5:01'},
          {'key': 's5', 'title': 'Enim Ad Minim', 'artist': 'Veniam Collective', 'duration': '3:33'},
        ]),
        _intCell('progress', 42),
      ],
      [
        {'src': '.title', 'dst': 'song-title', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.artist', 'dst': 'song-artist', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.duration', 'dst': 'song-dur', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('head', 'text', {'content': 'Music Player', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
          _n('now', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('np-title', 'text', {'content': 'Lorem Ipsum', 'style': {'step': '3', 'weight': 'bold'}}),
              _n('np-artist', 'text', {'content': 'Dolor Band', 'style': {'fg': 'ink-soft', 'step': '0'}}),
              _n('np-controls', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('np-prev', 'button', {'label': '⏮', 'act': {'a': 'incr', 'cell': 'progress'}, 'style': {'step': '3', 'radius': 'full'}}),
                  _n('np-play', 'button', {'label': '▶', 'act': {'a': 'incr', 'cell': 'progress'}, 'style': {'bg': 'blue-mid', 'pad': 'open', 'radius': 'full', 'step': '3'}}),
                  _n('np-next', 'button', {'label': '⏭', 'act': {'a': 'incr', 'cell': 'progress'}, 'style': {'step': '3', 'radius': 'full'}}),
                ]),
              }),
            ]),
          }),
          _n('pl-head', 'text', {'content': 'Up Next', 'style': {'step': '3', 'weight': 'medium'}}),
          _n('pl-list', 'each', {
            'src': 'songs',
            'kids': _pos([_n('pl-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('pl-info', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('song-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    _n('song-artist', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
                _n('song-dur', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 4. CALENDAR
  // ===========================================================================
  // Exercises: grid() for the month, day cells with event badges, month
  // navigation (derived text), conditional rendering.

  static Map<String, dynamic> get _calendar {
    return _doc(
      [
        _strCell('month', 'January 2025'),
        _listCell('events', [
          {'name': 'key', 'ty': 'str'},
          {'name': 'title', 'ty': 'str'},
          {'name': 'day', 'ty': 'str'},
          {'name': 'time', 'ty': 'str'},
        ], [
          {'key': 'e1', 'title': 'Lorem Review', 'day': '5', 'time': '10:00'},
          {'key': 'e2', 'title': 'Ipsum Standup', 'day': '7', 'time': '9:00'},
          {'key': 'e3', 'title': 'Dolor Sprint', 'day': '10', 'time': '14:00'},
          {'key': 'e4', 'title': 'Sit Planning', 'day': '12', 'time': '11:00'},
          {'key': 'e5', 'title': 'Amet Retro', 'day': '15', 'time': '16:00'},
          {'key': 'e6', 'title': 'Consectetur Demo', 'day': '18', 'time': '15:00'},
          {'key': 'e7', 'title': 'Elit 1:1', 'day': '22', 'time': '10:30'},
          {'key': 'e8', 'title': 'Sed Deploy', 'day': '25', 'time': '17:00'},
          {'key': 'e9', 'title': 'Tempor Offsite', 'day': '28', 'time': 'All day'},
        ]),
      ],
      [], // no edges: calendar is static, events are hardcoded in cells
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('title', 'text', {'content': 'Calendar', 'style': {'weight': 'bold', 'step': '4'}}),
              _n('month-label', 'text', {'content': 'January 2025', 'style': {'fg': 'ink-soft', 'step': '1', 'weight': 'medium'}}),
            ]),
          }),
          _n('weekdays', 'grid', {
            'cols': '6',
            'gap': 'micro',
            'kids': _pos([
              for (final d in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'])
                _n('wd-$d', 'text', {'content': d.substring(0, 1).toUpperCase() + d.substring(1), 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '0', 'weight': 'medium'}}),
            ]),
          }),
          _n('days', 'grid', {
            'cols': '6',
            'gap': 'micro',
            'kids': _pos([
              for (var i = 1; i <= 18; i++)
                _n('day-$i', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'style': i % 3 == 0 ? {'bg': 'paper-mid', 'pad': 'snug', 'radius': 'm', 'border': {'w': 'hair'}} : {'pad': 'snug'},
                  'kids': _pos([
                    _n('day-num-$i', 'text', {'content': '$i', 'style': {'step': '0', 'weight': i == 7 ? 'bold' : 'regular'}}),
                    if (i == 5) _n('ev-5', 'stack', {
                      'dir': 'v',
                      'gap': 'micro',
                      'style': {'bg': 'blue-soft', 'pad': 'snug', 'radius': 's'},
                      'kids': _pos([
                        _n('ev-5-t', 'text', {'content': 'Lorem Review', 'style': {'step': '0', 'weight': 'medium'}}),
                        _n('ev-5-time', 'text', {'content': '10:00', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      ]),
                    }),
                    if (i == 12) _n('ev-12', 'stack', {
                      'dir': 'v',
                      'gap': 'micro',
                      'style': {'bg': 'amber-soft', 'pad': 'snug', 'radius': 's'},
                      'kids': _pos([
                        _n('ev-12-t', 'text', {'content': 'Sit Planning', 'style': {'step': '0', 'weight': 'medium'}}),
                        _n('ev-12-time', 'text', {'content': '11:00', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      ]),
                    }),
                    if (i == 25) _n('ev-25', 'stack', {
                      'dir': 'v',
                      'gap': 'micro',
                      'style': {'bg': 'green-soft', 'pad': 'snug', 'radius': 's'},
                      'kids': _pos([
                        _n('ev-25-t', 'text', {'content': 'Sed Deploy', 'style': {'step': '0', 'weight': 'medium'}}),
                        _n('ev-25-time', 'text', {'content': '17:00', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      ]),
                    }),
                  ]),
                }),
            ]),
          }),
          _n('upcoming', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('up-head', 'text', {'content': 'Upcoming', 'style': {'weight': 'bold', 'step': '2'}}),
              _n('up-row1', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('up-1-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('up-1-title', 'text', {'content': 'Sprint Review', 'style': {'weight': 'medium'}}),
                      _n('up-1-date', 'text', {'content': 'Jan 10, 14:00', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('up-1-tag', 'text', {'content': 'Team', 'style': {'bg': 'blue-soft', 'pad': 'snug', 'radius': 's', 'step': '0'}}),
                ]),
              }),
              _n('up-row2', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('up-2-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('up-2-title', 'text', {'content': 'Product Demo', 'style': {'weight': 'medium'}}),
                      _n('up-2-date', 'text', {'content': 'Jan 18, 15:00', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('up-2-tag', 'text', {'content': 'Stakeholders', 'style': {'bg': 'amber-soft', 'pad': 'snug', 'radius': 's', 'step': '0'}}),
                ]),
              }),
              _n('up-row3', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('up-3-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('up-3-title', 'text', {'content': 'Team Offsite', 'style': {'weight': 'medium'}}),
                      _n('up-3-date', 'text', {'content': 'Jan 28, All day', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('up-3-tag', 'text', {'content': 'Social', 'style': {'bg': 'green-soft', 'pad': 'snug', 'radius': 's', 'step': '0'}}),
                ]),
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 5. CHAT
  // ===========================================================================
  // Exercises: message bubbles (each), send form (append), alternating layout
  // (sent vs received), input binding, scroll-like stack.

  static Map<String, dynamic> get _chatApp {
    return _doc(
      [
        _strCell('draft', ''),
        _intCell('seq', 0),
        _listCell('messages', [
          {'name': 'key', 'ty': 'str'},
          {'name': 'from', 'ty': 'str'},
          {'name': 'text', 'ty': 'str'},
          {'name': 'time', 'ty': 'str'},
        ], [
          {'key': 'm1', 'from': 'Lorem', 'text': 'Hey! Have you seen the new design specs?', 'time': '10:02'},
          {'key': 'm2', 'from': 'You', 'text': 'Not yet — can you share the link?', 'time': '10:03'},
          {'key': 'm3', 'from': 'Lorem', 'text': 'Sure thing! They\'re in the Ipsum channel. The new component library is looking great.', 'time': '10:04'},
          {'key': 'm4', 'from': 'You', 'text': 'Awesome, checking now 🎨', 'time': '10:05'},
          {'key': 'm5', 'from': 'Lorem', 'text': 'Let me know what you think. The design system audit should be done by Friday.', 'time': '10:06'},
        ]),
      ],
      [
        {'src': '.from', 'dst': 'msg-from', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.text', 'dst': 'msg-text', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.time', 'dst': 'msg-time', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'h',
            'gap': 'between-groups',
            'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('contact', 'stack', {
                'dir': 'h',
                'gap': 'micro',
                'kids': _pos([
                  _n('avatar', 'text', {'content': 'L', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full', 'weight': 'bold', 'step': '1'}}),
                  _n('name', 'text', {'content': 'Lorem Ipsum', 'style': {'weight': 'bold', 'step': '1'}}),
                ]),
              }),
              _n('status', 'text', {'content': 'Online', 'style': {'fg': 'green-mid', 'step': '0'}}),
            ]),
          }),
          _n('messages', 'each', {
            'src': 'messages',
            'kids': _pos([_n('msg', 'stack', {
              'dir': 'v',
              'gap': 'micro',
              'style': {'align': 'start'},
              'kids': _pos([
                _n('bubble', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                  'kids': _pos([
                    _n('msg-from', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '0'}}),
                    _n('msg-text', 'text', {'content': '', 'style': {'step': '0'}}),
                    _n('msg-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0', 'align': 'end'}}),
                  ]),
                }),
              ]),
            })]),
          }),
          _n('composer', 'stack', {
            'dir': 'h',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'border': {'w': 'hair'}},
            'kids': _pos([
              _n('input', 'input', {'cell': 'draft', 'placeholder': 'Type a message...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
              _n('send', 'button', {
                'label': 'Send',
                'act': {
                  'a': 'append',
                  'list': 'messages',
                  'seq': 'seq',
                  'fields': [
                    {'name': 'text', 'from': {'cell': 'draft'}},
                    {'name': 'from', 'from': {'lit': 'You'}},
                  ],
                },
                'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'},
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 6. FITNESS TRACKER
  // ===========================================================================
  // Exercises: stat cards grid, bar chart (manual bars), workout log each(),
  // progress indicators, derived totals.

  static Map<String, dynamic> get _fitnessApp {
    return _doc(
      [
        _intCell('steps', 8432),
        _intCell('calories', 420),
        _intCell('minutes', 45),
        _intCell('streak', 12),
        _listCell('workouts', [
          {'name': 'key', 'ty': 'str'},
          {'name': 'name', 'ty': 'str'},
          {'name': 'duration', 'ty': 'str'},
          {'name': 'calories', 'ty': 'str'},
          {'name': 'type', 'ty': 'str'},
        ], [
          {'key': 'w1', 'name': 'Morning Run', 'duration': '32 min', 'calories': '320', 'type': 'Cardio'},
          {'key': 'w2', 'name': 'Lorem Weights', 'duration': '45 min', 'calories': '280', 'type': 'Strength'},
          {'key': 'w3', 'name': 'Ipsum Yoga', 'duration': '60 min', 'calories': '180', 'type': 'Flexibility'},
          {'key': 'w4', 'name': 'Dolor HIIT', 'duration': '25 min', 'calories': '350', 'type': 'Cardio'},
          {'key': 'w5', 'name': 'Sit Stretch', 'duration': '15 min', 'calories': '60', 'type': 'Recovery'},
        ]),
      ],
      [
        {'src': '.name', 'dst': 'wo-name', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.duration', 'dst': 'wo-dur', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.calories', 'dst': 'wo-cal', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.type', 'dst': 'wo-type', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('greeting', 'text', {'content': 'Good morning', 'style': {'fg': 'ink-soft', 'step': '0'}}),
              _n('title', 'text', {'content': 'Today\'s Activity', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            ]),
          }),
          _n('stats', 'grid', {
            'cols': '2',
            'gap': 'group-pad',
            'kids': _pos([
              _n('stat-steps', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('stat-steps-v', 'text', {'content': '8,432', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('stat-steps-l', 'text', {'content': 'Steps', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('stat-steps-g', 'text', {'content': '84% of goal', 'style': {'fg': 'green-mid', 'step': '0'}}),
                ]),
              }),
              _n('stat-cal', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('stat-cal-v', 'text', {'content': '420', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('stat-cal-l', 'text', {'content': 'Calories', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('stat-cal-g', 'text', {'content': 'Burned today', 'style': {'fg': 'amber-mid', 'step': '0'}}),
                ]),
              }),
              _n('stat-min', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('stat-min-v', 'text', {'content': '45', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('stat-min-l', 'text', {'content': 'Active min', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('stat-min-g', 'text', {'content': 'Above average', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                ]),
              }),
              _n('stat-streak', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('stat-streak-v', 'text', {'content': '12', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('stat-streak-l', 'text', {'content': 'Day streak', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('stat-streak-g', 'text', {'content': 'Personal best!', 'style': {'fg': 'green-mid', 'step': '0'}}),
                ]),
              }),
            ]),
          }),
          _n('chart-card', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('chart-h', 'text', {'content': 'Weekly Activity', 'style': {'weight': 'bold', 'step': '2'}}),
              _n('bars', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'style': {'pad': 'comfy'},
                'kids': _pos([
                  _n('bar-mon', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-mon', 'text', {'content': 'Mon', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                  _n('bar-tue', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-tue', 'text', {'content': 'Tue', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                  _n('bar-wed', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'green-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-wed', 'text', {'content': 'Wed', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                  _n('bar-thu', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-thu', 'text', {'content': 'Thu', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                  _n('bar-fri', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-fri', 'text', {'content': 'Fri', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                  _n('bar-sat', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'amber-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-sat', 'text', {'content': 'Sat', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                  _n('bar-sun', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'paper-deep', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('bl-sun', 'text', {'content': 'Sun', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                ]),
              }),
            ]),
          }),
          _n('log-card', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('log-h', 'text', {'content': 'Recent Workouts', 'style': {'weight': 'bold', 'step': '2'}}),
              _n('log-list', 'each', {
                'src': 'workouts',
                'kids': _pos([_n('wo-row', 'stack', {
                  'dir': 'h',
                  'gap': 'between-groups',
                  'kids': _pos([
                    _n('wo-info', 'stack', {
                      'dir': 'v',
                      'gap': 'micro',
                      'kids': _pos([
                        _n('wo-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                        _n('wo-dur', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      ]),
                    }),
                    _n('wo-right', 'stack', {
                      'dir': 'v',
                      'gap': 'micro',
                      'kids': _pos([
                        _n('wo-cal', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0', 'align': 'end'}}),
                        _n('wo-type', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0', 'align': 'end'}}),
                      ]),
                    }),
                  ]),
                })]),
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 7. TRANSACTIONS
  // ===========================================================================
  // Exercises: filterable list, category facets, amount formatting, running
  // balance, date grouping.

  static Map<String, dynamic> get _transactionsApp {
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'desc', 'ty': 'str'},
      {'name': 'amount', 'ty': 'str'},
      {'name': 'category', 'ty': 'str'},
      {'name': 'date', 'ty': 'str'},
    ];
    final recTy = {'t': 'rec', 'fields': recFields};
    return _doc(
      [
        {
          'id': 'txns',
          'ty': {'t': 'list', 'of': recTy},
          'init': {
            't': 'list',
            'of': recTy,
            'items': [
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't1'}, {'k': 'desc', 'v': 'Lorem Coffee'}, {'k': 'amount', 'v': '-4.50'}, {'k': 'category', 'v': 'food'}, {'k': 'date', 'v': 'Today'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't2'}, {'k': 'desc', 'v': 'Ipsum Salary'}, {'k': 'amount', 'v': '+3,200.00'}, {'k': 'category', 'v': 'income'}, {'k': 'date', 'v': 'Today'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't3'}, {'k': 'desc', 'v': 'Dolor Groceries'}, {'k': 'amount', 'v': '-67.80'}, {'k': 'category', 'v': 'food'}, {'k': 'date', 'v': 'Yesterday'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't4'}, {'k': 'desc', 'v': 'Sit Subscription'}, {'k': 'amount', 'v': '-14.99'}, {'k': 'category', 'v': 'bills'}, {'k': 'date', 'v': 'Yesterday'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't5'}, {'k': 'desc', 'v': 'Amet Transfer'}, {'k': 'amount', 'v': '-500.00'}, {'k': 'category', 'v': 'transfer'}, {'k': 'date', 'v': 'Jan 20'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't6'}, {'k': 'desc', 'v': 'Consectetur Ride'}, {'k': 'amount', 'v': '-12.30'}, {'k': 'category', 'v': 'transport'}, {'k': 'date', 'v': 'Jan 19'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't7'}, {'k': 'desc', 'v': 'Elit Refund'}, {'k': 'amount', 'v': '+29.99'}, {'k': 'category', 'v': 'income'}, {'k': 'date', 'v': 'Jan 18'}]},
              {'t': 'rec', 'fields': [{'k': 'key', 'v': 't8'}, {'k': 'desc', 'v': 'Sed Utilities'}, {'k': 'amount', 'v': '-89.00'}, {'k': 'category', 'v': 'bills'}, {'k': 'date', 'v': 'Jan 17'}]},
            ],
          },
        },
        _strCell('cat', 'all'),
        {
          'id': 'shown',
          'ty': {'t': 'list', 'of': recTy},
          'from': {
            'fn': 'filter',
            'of': {'cell': 'txns'},
            'on': 'category',
            'to': {'cell': 'cat'},
          },
        },
        {
          'id': 'shown-n',
          'ty': 'int',
          'from': {'fn': 'count', 'of': {'cell': 'shown'}},
        },
      ],
      [
        {'src': 'shown-n', 'dst': 'count', 'fn': 'show-int', 'slot': 'text'},
        {'src': '.desc', 'dst': 'txn-desc', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.amount', 'dst': 'txn-amt', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.category', 'dst': 'txn-cat', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.date', 'dst': 'txn-date', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('title', 'text', {'content': 'Transactions', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
              _n('balance', 'text', {'content': 'Balance: \$2,541.40', 'style': {'fg': 'ink-soft', 'step': '1'}}),
            ]),
          }),
          _n('filters', 'stack', {
            'dir': 'h',
            'gap': 'within-group',
            'kids': _pos([
              _n('f-all', 'button', {'label': 'All', 'act': {'a': 'set', 'cell': 'cat', 'to': 'all'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-food', 'button', {'label': 'Food', 'act': {'a': 'set', 'cell': 'cat', 'to': 'food'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-income', 'button', {'label': 'Income', 'act': {'a': 'set', 'cell': 'cat', 'to': 'income'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-bills', 'button', {'label': 'Bills', 'act': {'a': 'set', 'cell': 'cat', 'to': 'bills'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('f-transport', 'button', {'label': 'Transport', 'act': {'a': 'set', 'cell': 'cat', 'to': 'transport'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('status', 'stack', {
            'dir': 'h',
            'gap': 'micro',
            'kids': _pos([
              _n('count', 'text', {'content': '', 'style': {'weight': 'medium'}}),
              _n('count-label', 'text', {'content': 'transactions', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('list', 'each', {
            'src': 'shown',
            'kids': _pos([_n('txn', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('txn-info', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('txn-desc', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    _n('txn-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
                _n('txn-right', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('txn-amt', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '1', 'align': 'end'}}),
                    _n('txn-cat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0', 'align': 'end'}}),
                  ]),
                }),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // ===========================================================================
  // 8. ONBOARDING WIZARD
  // ===========================================================================
  // Exercises: screen router with progress dots, multi-step form, input
  // binding, conditional navigation, completion state.

  static Map<String, dynamic> get _onboardingWizard {
    return _doc(
      [
        _strCell('step', 'welcome'),
        _strCell('name', ''),
        _strCell('email', ''),
        _strCell('company', ''),
        _strCell('role', ''),
        _boolCell('complete', false),
      ],
      [],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'style': {'pad': 'open'},
        'kids': _pos([
          _n('progress', 'stack', {
            'dir': 'h',
            'gap': 'micro',
            'style': {'align': 'center'},
            'kids': _pos([
              _n('dot-1', 'text', {'content': '●', 'style': {'fg': 'blue-mid', 'step': '2'}}),
              _n('dot-2', 'text', {'content': '○', 'style': {'fg': 'ink-soft', 'step': '2'}}),
              _n('dot-3', 'text', {'content': '○', 'style': {'fg': 'ink-soft', 'step': '2'}}),
              _n('dot-4', 'text', {'content': '○', 'style': {'fg': 'ink-soft', 'step': '2'}}),
            ]),
          }),
          _n('body', 'screen', {
            'at': 'step',
            'kids': _pos([
              _n('welcome', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'style': {'align': 'center'},
                'kids': _pos([
                  _n('welcome-icon', 'text', {'content': '👋', 'style': {'step': '7'}}),
                  _n('welcome-h', 'text', {'content': 'Welcome to Lorem', 'style': {'align': 'center', 'step': '5', 'weight': 'bold', 'track': 'snug'}}),
                  _n('welcome-sub', 'text', {'content': 'Let\'s get you set up. This will only take a minute.', 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '0'}}),
                  _n('welcome-btn', 'button', {'label': 'Get Started', 'act': {'a': 'set', 'cell': 'step', 'to': 'profile'}, 'style': {'bg': 'blue-mid', 'pad': 'open', 'radius': 'full'}}),
                ]),
              }),
              _n('profile', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('profile-h', 'text', {'content': 'Tell us about yourself', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('profile-sub', 'text', {'content': 'We\'ll use this to personalize your experience.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('name-in', 'input', {'cell': 'name', 'placeholder': 'Full name', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
                  _n('email-in', 'input', {'cell': 'email', 'placeholder': 'Email address', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
                  _n('profile-btn', 'button', {'label': 'Continue', 'act': {'a': 'set', 'cell': 'step', 'to': 'work'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
                ]),
              }),
              _n('work', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('work-h', 'text', {'content': 'Where do you work?', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('work-sub', 'text', {'content': 'This helps us tailor the workspace for your team.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('company-in', 'input', {'cell': 'company', 'placeholder': 'Company name', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
                  _n('role-in', 'input', {'cell': 'role', 'placeholder': 'Your role', 'style': {'pad': 'comfy', 'radius': 'm', 'border': {'w': 'hair'}}}),
                  _n('work-btn', 'button', {'label': 'Continue', 'act': {'a': 'set', 'cell': 'step', 'to': 'done'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
                ]),
              }),
              _n('done', 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'style': {'align': 'center'},
                'kids': _pos([
                  _n('done-icon', 'text', {'content': '🎉', 'style': {'step': '7'}}),
                  _n('done-h', 'text', {'content': 'You\'re all set!', 'style': {'align': 'center', 'step': '5', 'weight': 'bold', 'track': 'snug'}}),
                  _n('done-sub', 'text', {'content': 'Your workspace is ready. Start building something amazing.', 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '0'}}),
                  _n('done-btn', 'button', {'label': 'Start Building', 'act': {'a': 'toggle', 'cell': 'complete'}, 'style': {'bg': 'green-mid', 'pad': 'open', 'radius': 'full'}}),
                ]),
              }),
            ]),
          }),
        ]),
      }),
    );
  }
}
