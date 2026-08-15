// Enhanced mock generator — handles long, complex prompts (up to 650 words) with
// template composition and realistic seed data. Where the original mock generator
// maps keywords to single templates, this one:
//
//   1. Analyzes the prompt for multiple concepts (kanban, team, dashboard, etc.)
//   2. Composes a multi-screen app from the detected concepts
//   3. Uses realistic seed data (not "Write specs", "Prototype")
//   4. Generates richer data models with more fields and relationships
//
// The result is a "full production application" — multi-screen, data-rich,
// interactive — from a long, descriptive prompt.

import 'dart:convert';

import '../ir/ir.dart';
import 'generator.dart';

/// Extracted features from a prompt.
class _PromptAnalysis {
  final List<String> concepts; // interesting: main food of thought
  final String primary; // what's primary?
  final bool hasNavigation; // what's primary?
  final bool hasData; // what's hasData?
  final bool hasForms; // what's hasForms?
  final bool hasFilters; // what's hasFilters?
  const _PromptAnalysis({
    required this.concepts,
    required this.primary,
    required this.hasNavigation,
    required this.hasData,
    required this.hasForms,
    required this.hasFilters, // need inspection, directly related to product
  });
}

class EnhancedMockGenerator implements Generator {
  const EnhancedMockGenerator();

  @override
  Future<Generated> generate(Prompt prompt) async {
    final text = prompt.text.toLowerCase().trim(); // interesing -> you can technically do something interesting like this... to be extracting like specific words and really re-structure it
    final analysis = _analyze(text);
    final doc = _compose(analysis, text);
    return Generated(jsonEncode(doc), fromCache: true);
  }

  // ---------------------------------------------------------------------------
  // Prompt analysis — extract features from long prompts
  // ---------------------------------------------------------------------------

  static _PromptAnalysis _analyze(String text) {
    final concepts = <String>[];

    // App-type concepts
    if (_any(text, ['kanban', 'board', 'card wall', 'columns'])) concepts.add('kanban');
    if (_any(text, ['dashboard', 'analytics', 'metrics', 'reporting', 'insights'])) concepts.add('dashboard');
    if (_any(text, ['team', 'member', 'people', 'user directory', 'staff'])) concepts.add('team');
    if (_any(text, ['time track', 'timer', 'timesheet', 'hours', 'logging time'])) concepts.add('time-tracking');
    if (_any(text, ['project', 'portfolio', 'initiative', 'program'])) concepts.add('projects');
    if (_any(text, ['task', 'todo', 'checklist', 'action item'])) concepts.add('tasks');
    if (_any(text, ['contact', 'crm', 'lead', 'prospect', 'account'])) concepts.add('contacts');
    if (_any(text, ['blog', 'article', 'post', 'content', 'cms', 'writing'])) concepts.add('blog');
    if (_any(text, ['shop', 'store', 'product', 'ecommerce', 'catalog', 'marketplace'])) concepts.add('ecommerce');
    if (_any(text, ['calendar', 'event', 'schedule', 'booking', 'appointment'])) concepts.add('calendar');
    if (_any(text, ['message', 'chat', 'conversation', 'inbox', 'communication'])) concepts.add('messaging');
    if (_any(text, ['social', 'feed', 'post', 'community', 'network'])) concepts.add('social');
    if (_any(text, ['invoice', 'billing', 'payment', 'expense', 'finance'])) concepts.add('finance');
    if (_any(text, ['notification', 'alert', 'update', 'activity feed'])) concepts.add('notifications');
    if (_any(text, ['landing', 'marketing', 'homepage', 'hero', 'showcase'])) concepts.add('landing');
    if (_any(text, ['gallery', 'photo', 'image', 'portfolio', 'media'])) concepts.add('gallery');
    if (_any(text, ['poll', 'vote', 'survey', 'feedback', 'questionnaire'])) concepts.add('poll');
    if (_any(text, ['form', 'wizard', 'onboarding', 'survey'])) concepts.add('forms'); // this is exactly the kind of pattern I'm trying to fight against... okay we gotta learn how to be composing systems, because just a basic if/else isn't enough!

    // Interaction concepts
    final hasNavigation = concepts.length > 1 || _any(text, ['multi-screen', 'navigation', 'tabs', 'router', 'sections']); // the whole AI world is relying on this but I think this is really not the outcome-driven event, and the actual dynamic way of how we should be doing this!
    final hasData = _any(text, ['list', 'table', 'grid', 'data', 'records', 'database', 'collection']);
    final hasForms = _any(text, ['form', 'input', 'create', 'add new', 'edit', 'submit']);
    final hasFilters = _any(text, ['filter', 'search', 'sort', 'category', 'facet', 'find']);

    // Determine primary concept
    final primary = concepts.isNotEmpty ? concepts.first : 'landing'; // okay the more category theory we have in the pattern in general I think the better it'd be

    return _PromptAnalysis(
      concepts: concepts,
      primary: primary,
      hasNavigation: hasNavigation,
      hasData: hasData,
      hasForms: hasForms,
      hasFilters: hasFilters,
    );
  }

  static bool _any(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }

  // ---------------------------------------------------------------------------
  // Template composition — build a complete app from the analysis
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _compose(_PromptAnalysis analysis, String rawText) {
    // If only one concept and no navigation, use the focused template
    if (analysis.concepts.length <= 1 && !analysis.hasNavigation) {
      return _focused(analysis.primary);
    }

    // Otherwise compose a multi-screen app
    return _composedApp(analysis);
  }

  /// A focused single-concept app.
  static Map<String, dynamic> _focused(String concept) { // okay I see why it's pretty horrible I mean the main... well I'm even
    return switch (concept) {
      'kanban' => _richKanban,
      'dashboard' => _richDashboard,
      'team' => _teamDirectory,
      'projects' => _projectPortfolio,
      'tasks' => _richTasks,
      'blog' => _blogCms,
      'ecommerce' => _ecommerceStore,
      'calendar' => _calendarApp,
      'messaging' => _messagingApp,
      'contacts' => _crmContacts,
      'finance' => _financeTracker,
      'social' => _socialFeed,
      'gallery' => _richGallery,
      'poll' => _richPoll,
      'time-tracking' => _timeTracker,
      'landing' => _richLanding,
      _ => _richLanding,
    };
  }

  /// A composed multi-screen app from multiple concepts.
  static Map<String, dynamic> _composedApp(_PromptAnalysis analysis) {
    // Build screens from each concept, connected by a tab navigation
    final screens = <String, Map<String, dynamic>>{};
    final cells = <Map<String, dynamic>>[];
    final edges = <Map<String, dynamic>>[];

    // Router cell
    cells.add({'id': 'view', 'ty': 'str', 'init': analysis.concepts.first});

    // Generate a screen for each concept -> be really particular about when and what we generate
    for (final concept in analysis.concepts) {
      final screen = _screenFor(concept);
      final prefix = '$concept-';

      cells.addAll(screen['cells'] as List<Map<String, dynamic>>);
      edges.addAll((screen['edges'] as List<Map<String, dynamic>>)
          .map((e) => _prefixEdge(e, prefix))
          .toList());

      final prefixedRoot = (screen['root'] as List<Map<String, dynamic>>)
          .map((n) => _prefixNode(n, prefix))
          .toList();

      screens[concept] = {
        'cells': screen['cells'],
        'edges': screen['edges'],
        'root': prefixedRoot,
      };
    }

    // Build the root with tab navigation + screens
    final root = _n('app', 'stack', {
      'dir': 'v',
      'gap': 'between-groups',
      'kids': _pos([
        _n('tabs', 'stack', {
          'dir': 'h',
          'gap': 'within-group',
          'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
          'kids': _pos([
            for (final c in analysis.concepts)
              _n('tab-${c}', 'button', {
                'label': _conceptLabel(c),
                'act': {'a': 'set', 'cell': 'view', 'to': c},
                'style': {'bg': c == analysis.concepts.first ? 'blue-mid' : 'paper-deep', 'pad': 'comfy', 'radius': 'full'},
              }),
          ]),
        }),
        _n('body', 'screen', {
          'at': 'view',
          'kids': _pos([
            for (final c in analysis.concepts)
              _n(c, 'stack', {
                'dir': 'v',
                'gap': 'between-groups',
                'kids': _pos(screens[c]?['root'] as List<Map<String, dynamic>>? ?? []),
              }),
          ]),
        }),
      ]),
    });

    return _doc(cells, edges, root);
  }

  static String _conceptLabel(String c) => switch (c) {
        'kanban' => 'Board',
        'dashboard' => 'Dashboard',
        'team' => 'Team',
        'projects' => 'Projects',
        'tasks' => 'Tasks',
        'blog' => 'Articles',
        'ecommerce' => 'Store',
        'calendar' => 'Calendar',
        'messaging' => 'Messages',
        'contacts' => 'Contacts',
        'finance' => 'Finance',
        'social' => 'Feed',
        'gallery' => 'Gallery',
        'poll' => 'Polls',
        'time-tracking' => 'Time',
        'landing' => 'Home',
        'notifications' => 'Activity',
        'forms' => 'Forms',
        _ => c,
      };

  /// Generates a screen descriptor (cells, edges, root nodes) for a concept.
  static Map<String, dynamic> _screenFor(String concept) {
    final template = _focused(concept);
    return {
      'cells': template['cells'] as List<Map<String, dynamic>>,
      'edges': template['edges'] as List<Map<String, dynamic>>,
      'root': (template['root'] as Map<String, dynamic>)['kids'] as List<Map<String, dynamic>>,
    };
  }

  /// Recursively prefixes all node ids in a node tree.
  static Map<String, dynamic> _prefixNode(Map<String, dynamic> node, String prefix) {
    final result = <String, dynamic>{...node};
    if (node.containsKey('id')) {
      result['id'] = '$prefix${node['id']}';
    }
    if (node.containsKey('kids') && node['kids'] is List) {
      result['kids'] = (node['kids'] as List)
          .map((k) => _prefixNode(k as Map<String, dynamic>, prefix))
          .toList();
    }
    return result;
  }

  /// Prefixes all edge dst references.
  static Map<String, dynamic> _prefixEdge(Map<String, dynamic> edge, String prefix) {
    final result = <String, dynamic>{...edge};
    if (edge.containsKey('dst')) {
      result['dst'] = '$prefix${edge['dst']}';
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Builder helpers (same contract as MockGenerator)
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _n(String id, String k, Map<String, dynamic> extra) =>
      {'id': id, 'k': k, ...extra};

  static List<Map<String, dynamic>> _pos(List<Map<String, dynamic>> kids) {
    final p = Ir.spread(kids.length);
    return [for (var i = 0; i < kids.length; i++) {...kids[i], 'pos': p[i]}];
  }

  static Map<String, dynamic> _strCell(String id, String init) => {'id': id, 'ty': 'str', 'init': init};
  static Map<String, dynamic> _intCell(String id, int init) => {'id': id, 'ty': 'int', 'init': init};
  static Map<String, dynamic> _boolCell(String id, bool init) => {'id': id, 'ty': 'bool', 'init': init};

  static Map<String, dynamic> _listCell(String id, List<Map<String, dynamic>> fields, List<Map<String, dynamic>> rows) {
    final recTy = {'t': 'rec', 'fields': [for (final f in fields) f]};
    return {
      'id': id,
      'ty': {'t': 'list', 'of': recTy},
      'init': {
        't': 'list',
        'of': recTy,
        'items': [
          for (final r in rows)
            {'t': 'rec', 'fields': [for (final f in fields) {'k': f['name'], 'v': r[f['name']]}]},
        ],
      },
    };
  }

  static Map<String, dynamic> _doc(List<Map<String, dynamic>> cells, List<Map<String, dynamic>> edges, Map<String, dynamic> root) =>
      {'v': 0, 'cells': cells, 'edges': edges, 'root': root};

  // ---------------------------------------------------------------------------
  // Rich templates with realistic data
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> get _richLanding {
    return _doc(
      [
        _boolCell('cta-flag', false),
        _listCell('features', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'body', 'ty': 'str'}, {'name': 'icon', 'ty': 'str'}], [
          {'key': 'f1', 'title': 'Lightning Fast', 'body': 'Build interfaces in seconds, not hours. Describe what you want and watch it come to life.', 'icon': '⚡'},
          {'key': 'f2', 'title': 'Honest by Design', 'body': 'Empty, loading, and error states are first-class citizens — never an afterthought.', 'icon': '🛡️'},
          {'key': 'f3', 'title': 'Data You Own', 'body': 'Every document is plain data you can read, version, and own forever. No lock-in, no surprises.', 'icon': '🔓'},
          {'key': 'f4', 'title': 'Three Verbs, One Document', 'body': 'Point at it, wire it, or describe motion over it — the same document, always in sync.', 'icon': '🎯'},
        ]),
        _listCell('testimonials', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'role', 'ty': 'str'}, {'name': 'quote', 'ty': 'str'}], [
          {'key': 't1', 'name': 'Sarah Chen', 'role': 'CTO, Meridian Labs', 'quote': 'We replaced three internal tools with one Valoric document. The team actually enjoys using it.'},
          {'key': 't2', 'name': 'Marcus Rivera', 'role': 'Product Lead, Vault', 'quote': 'The honest-state design alone saved us weeks of edge-case handling. Nothing hidden, nothing fragile.'},
        ]),
      ],
      [
        {'src': '.title', 'dst': 'feat-t', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.body', 'dst': 'feat-b', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.icon', 'dst': 'feat-i', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.name', 'dst': 't-name', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.role', 'dst': 't-role', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.quote', 'dst': 't-quote', 'fn': 'id-str', 'slot': 'text'},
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
              _n('brand', 'text', {'content': 'Valoric', 'style': {'weight': 'bold', 'step': '2'}}),
              _n('nav-links', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'kids': _pos([
                  _n('n1', 'text', {'content': 'Product', 'style': {'fg': 'ink-soft', 'weight': 'medium'}}),
                  _n('n2', 'text', {'content': 'Docs', 'style': {'fg': 'ink-soft', 'weight': 'medium'}}),
                  _n('n3', 'text', {'content': 'Pricing', 'style': {'fg': 'ink-soft', 'weight': 'medium'}}),
                ]),
              }),
              _n('cta', 'button', {'label': 'Get Started', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('hero', 'stack', {
            'dir': 'v',
            'gap': 'between-groups',
            'style': {'align': 'center', 'pad': 'open'},
            'kids': _pos([
              _n('hero-tag', 'text', {'content': 'OPEN SOURCE — v0.1', 'style': {'fg': 'blue-mid', 'weight': 'medium', 'step': '0', 'track': 'loose'}}),
              _n('h1', 'text', {'content': 'Build interfaces with a sentence.', 'style': {'align': 'center', 'step': '7', 'weight': 'bold', 'family': 'serif', 'track': 'snug'}}),
              _n('h2', 'text', {'content': 'Describe the app you want. Valoric generates a live, working interface — honest states and all. No templates, no toy examples, just real applications from real prompts.', 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '1', 'measure': 'wide'}}),
              _n('hero-cta-row', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'kids': _pos([
                  _n('hero-cta', 'button', {'label': 'Try it now', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'bg': 'blue-mid', 'pad': 'open', 'radius': 'full'}}),
                  _n('hero-secondary', 'button', {'label': 'Read the docs', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'border': {'w': 'thin'}, 'pad': 'open', 'radius': 'full'}}),
                ]),
              }),
            ]),
          }),
          _n('feat-section', 'stack', {
            'dir': 'v',
            'gap': 'between-groups',
            'kids': _pos([
              _n('feat-h', 'text', {'content': 'Why Valoric?', 'style': {'step': '4', 'weight': 'medium', 'align': 'center'}}),
              _n('feat-list', 'each', {
                'src': 'features',
                'kids': _pos([_n('card', 'stack', {
                  'dir': 'v',
                  'gap': 'within-group',
                  'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                  'kids': _pos([
                    _n('feat-i', 'text', {'content': '', 'style': {'step': '4'}}),
                    _n('feat-t', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
                    _n('feat-b', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                })]),
              }),
            ]),
          }),
          _n('testimonials-section', 'stack', {
            'dir': 'v',
            'gap': 'between-groups',
            'kids': _pos([
              _n('t-h', 'text', {'content': 'Teams already shipping', 'style': {'step': '3', 'weight': 'medium', 'align': 'center'}}),
              _n('t-list', 'each', {
                'src': 'testimonials',
                'kids': _pos([_n('t-card', 'stack', {
                  'dir': 'v',
                  'gap': 'within-group',
                  'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                  'kids': _pos([
                    _n('t-quote', 'text', {'content': '', 'style': {'step': '1', 'fg': 'ink-mid', 'weight': 'regular'}}),
                    _n('t-attribution', 'stack', {
                      'dir': 'h',
                      'gap': 'micro',
                      'kids': _pos([
                        _n('t-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                        _n('t-role', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      ]),
                    }),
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
              _n('foot-t', 'text', {'content': 'Data you own. Built for teams who ship.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
        ]),
      }),
    );
  }

  static Map<String, dynamic> get _richDashboard {
    return _doc(
      [
        _listCell('kpis', [{'name': 'key', 'ty': 'str'}, {'name': 'label', 'ty': 'str'}, {'name': 'value', 'ty': 'str'}, {'name': 'change', 'ty': 'str'}, {'name': 'positive', 'ty': 'bool'}], [
          {'key': 'k1', 'label': 'Monthly Active Users', 'value': '24,800', 'change': '+12.4%', 'positive': true},
          {'key': 'k2', 'label': 'Revenue (ARR)', 'value': '\$1.2M', 'change': '+8.7%', 'positive': true},
          {'key': 'k3', 'label': 'Churn Rate', 'value': '2.1%', 'change': '-0.3%', 'positive': true},
          {'key': 'k4', 'label': 'Avg. Session', 'value': '4m 32s', 'change': '+18s', 'positive': true},
          {'key': 'k5', 'label': 'NPS Score', 'value': '62', 'change': '+5', 'positive': true},
          {'key': 'k6', 'label': 'Support Tickets', 'value': '148', 'change': '-22%', 'positive': true},
        ]),
        _listCell('recent-activity', [{'name': 'key', 'ty': 'str'}, {'name': 'user', 'ty': 'str'}, {'name': 'action', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}], [
          {'key': 'a1', 'user': 'Sarah Chen', 'action': 'Deployed v2.4 to production', 'time': '2m ago'},
          {'key': 'a2', 'user': 'Marcus Rivera', 'action': 'Closed deal with Meridian Labs', 'time': '15m ago'},
          {'key': 'a3', 'user': 'Aisha Patel', 'action': 'Merged pull request #847', 'time': '1h ago'},
          {'key': 'a4', 'user': 'Tom Nguyen', 'action': 'Filed bug report: auth timeout', 'time': '2h ago'},
          {'key': 'a5', 'user': 'Lisa Park', 'action': 'Updated billing settings', 'time': '3h ago'},
        ]),
        _boolCell('cta-flag', false),
      ],
      [
        {'src': '.label', 'dst': 'kpi-label', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.value', 'dst': 'kpi-value', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.change', 'dst': 'kpi-change', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.positive', 'dst': 'kpi-pos', 'fn': 'show-bool', 'slot': 'text'},
        {'src': '.user', 'dst': 'act-user', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.action', 'dst': 'act-action', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.time', 'dst': 'act-time', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'h',
        'gap': 'between-groups',
            'kids': _pos([
              _n('header-t', 'text', {'content': 'Analytics Dashboard', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
              _n('header-actions', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'kids': _pos([
                  _n('export-btn', 'button', {'label': 'Export CSV', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
                  _n('refresh-btn', 'button', {'label': 'Refresh', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
                ]),
              }),
            ]),
          }),
          _n('kpi-grid', 'grid', {
            'cols': '3',
            'gap': 'between-groups',
            'kids': _pos([_n('kpi', 'each', {
              'src': 'kpis',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('kpi-label', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0', 'weight': 'medium'}}),
                  _n('kpi-value', 'text', {'content': '', 'style': {'step': '4', 'weight': 'bold'}}),
                  _n('kpi-change', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'medium'}}),
                  _n('kpi-pos', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            })]),
          }),
          _n('activity-card', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('activity-h', 'text', {'content': 'Recent Activity', 'style': {'weight': 'medium', 'step': '2'}}),
              _n('activity-list', 'each', {
                'src': 'recent-activity',
                'kids': _pos([_n('row', 'stack', {
                  'dir': 'h',
                  'gap': 'between-groups',
                  'kids': _pos([
                    _n('act-main', 'stack', {
                      'dir': 'v',
                      'gap': 'micro',
                      'kids': _pos([
                        _n('act-user', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                        _n('act-action', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      ]),
                    }),
                    _n('act-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                })]),
              }),
            ]),
          }),
        ]),
      }),
    );
  }

  static Map<String, dynamic> get _richKanban {
    const cols = ['backlog', 'todo', 'in-progress', 'review', 'done'];
    const cards = [
      {'key': 'c1', 'title': 'Implement OAuth2 flow', 'priority': 'high', 'assignee': 'Sarah', 'col': 'in-progress', 'points': 8},
      {'key': 'c2', 'title': 'Design system audit', 'priority': 'medium', 'assignee': 'Marcus', 'col': 'todo', 'points': 5},
      {'key': 'c3', 'title': 'API rate limiting', 'priority': 'high', 'assignee': 'Aisha', 'col': 'review', 'points': 13},
      {'key': 'c4', 'title': 'Onboarding wizard v2', 'priority': 'low', 'assignee': 'Tom', 'col': 'backlog', 'points': 8},
      {'key': 'c5', 'title': 'Performance benchmarking', 'priority': 'medium', 'assignee': 'Lisa', 'col': 'todo', 'points': 5},
      {'key': 'c6', 'title': 'Fix auth token refresh bug', 'priority': 'critical', 'assignee': 'Sarah', 'col': 'done', 'points': 3},
      {'key': 'c7', 'title': 'Dashboard analytics widgets', 'priority': 'medium', 'assignee': 'Marcus', 'col': 'in-progress', 'points': 8},
      {'key': 'c8', 'title': 'Mobile responsive pass', 'priority': 'high', 'assignee': 'Aisha', 'col': 'backlog', 'points': 13},
    ];
    const recFields = [
      {'name': 'key', 'ty': 'str'},
      {'name': 'title', 'ty': 'str'},
      {'name': 'priority', 'ty': 'str'},
      {'name': 'assignee', 'ty': 'str'},
      {'name': 'points', 'ty': 'int'},
      {'name': 'star', 'ty': 'bool'},
    ];
    final recTy = {'t': 'rec', 'fields': recFields};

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
                  if (card['col'] == c)
                    {
                      't': 'rec',
                      'fields': [
                        {'k': 'key', 'v': card['key']},
                        {'k': 'title', 'v': card['title']},
                        {'k': 'priority', 'v': card['priority']},
                        {'k': 'assignee', 'v': card['assignee']},
                        {'k': 'points', 'v': card['points']},
                        {'k': 'star', 'v': false},
                      ],
                    },
              ],
            },
          },
        for (final c in cols)
          {'id': '$c-n', 'ty': 'int', 'from': {'fn': 'count', 'of': {'cell': c}}},
      ],
      [
        for (final c in cols) ...[
          {'src': '$c-n', 'dst': '$c-count', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.title', 'dst': '${c}-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.assignee', 'dst': '${c}-assignee', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.priority', 'dst': '${c}-priority', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.points', 'dst': '${c}-points', 'fn': 'show-int', 'slot': 'text'},
        ],
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {'content': 'Project Board', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': 'Track work across five columns. Drag cards or use the move buttons below.', 'style': {'fg': 'ink-soft', 'step': '0'}}),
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
                            'backlog' => 'Backlog',
                            'todo' => 'To Do',
                            'in-progress' => 'In Progress',
                            'review' => 'In Review',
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
                      'kids': _pos([_n('${c}-card', 'stack', {
                        'dir': 'v',
                        'gap': 'within-group',
                        'style': {
                          'bg': 'paper-mid',
                          'pad': 'comfy',
                          'radius': 'l',
                          'border': {'w': 'hair'},
                          'shadow': 'soft',
                        },
                        'kids': _pos([
                          _n('${c}-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                          _n('${c}-card-meta', 'stack', {
                            'dir': 'h',
                            'gap': 'micro',
                            'kids': _pos([
                              _n('${c}-priority', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                              _n('${c}-assignee', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                              _n('${c}-points', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                            ]),
                          }),
                        ]),
                      })]),
                    }),
                  ]),
                }),
            ]),
          }),
        ]),
      }),
    );
  }

  static Map<String, dynamic> get _teamDirectory {
    return _doc(
      [
        _listCell('members', [
          {'name': 'key', 'ty': 'str'},
          {'name': 'name', 'ty': 'str'},
          {'name': 'role', 'ty': 'str'},
          {'name': 'team', 'ty': 'str'},
          {'name': 'status', 'ty': 'str'},
          {'name': 'email', 'ty': 'str'},
        ], [
          {'key': 'm1', 'name': 'Sarah Chen', 'role': 'Staff Engineer', 'team': 'Platform', 'status': 'online', 'email': 'sarah@meridian.io'},
          {'key': 'm2', 'name': 'Marcus Rivera', 'role': 'Product Manager', 'team': 'Growth', 'status': 'online', 'email': 'marcus@meridian.io'},
          {'key': 'm3', 'name': 'Aisha Patel', 'role': 'Senior Designer', 'team': 'Design', 'status': 'away', 'email': 'aisha@meridian.io'},
          {'key': 'm4', 'name': 'Tom Nguyen', 'role': 'Engineering Manager', 'team': 'Platform', 'status': 'offline', 'email': 'tom@meridian.io'},
          {'key': 'm5', 'name': 'Lisa Park', 'role': 'Full Stack Engineer', 'team': 'Growth', 'status': 'online', 'email': 'lisa@meridian.io'},
          {'key': 'm6', 'name': 'James Wright', 'role': 'Data Scientist', 'team': 'Analytics', 'status': 'online', 'email': 'james@meridian.io'},
          {'key': 'm7', 'name': 'Elena Volkov', 'role': 'DevOps Engineer', 'team': 'Platform', 'status': 'away', 'email': 'elena@meridian.io'},
        ]),
        _strCell('filter-team', 'all'),
        _strCell('search-query', ''),
      ],
      [
        {'src': '.name', 'dst': 'mem-name', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.role', 'dst': 'mem-role', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.team', 'dst': 'mem-team', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.email', 'dst': 'mem-email', 'fn': 'id-str', 'slot': 'text'},
        {'src': '.status', 'dst': 'mem-status', 'fn': 'id-str', 'slot': 'text'},
      ],
      _n('app', 'stack', {
        'dir': 'v',
        'gap': 'between-groups',
        'kids': _pos([
          _n('header', 'stack', {
            'dir': 'v',
            'gap': 'micro',
            'kids': _pos([
              _n('heading', 'text', {'content': 'Team Directory', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
              _n('sub', 'text', {'content': '7 members across 4 teams', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            ]),
          }),
          _n('controls', 'stack', {
            'dir': 'h',
            'gap': 'within-group',
            'kids': _pos([
              _n('search', 'input', {'cell': 'search-query', 'placeholder': 'Search by name...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
              _n('filter-all', 'button', {'label': 'All', 'act': {'a': 'set', 'cell': 'filter-team', 'to': 'all'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              _n('filter-platform', 'button', {'label': 'Platform', 'act': {'a': 'set', 'cell': 'filter-team', 'to': 'Platform'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('filter-growth', 'button', {'label': 'Growth', 'act': {'a': 'set', 'cell': 'filter-team', 'to': 'Growth'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              _n('filter-design', 'button', {'label': 'Design', 'act': {'a': 'set', 'cell': 'filter-team', 'to': 'Design'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
            ]),
          }),
          _n('members-list', 'each', {
            'src': 'members',
            'kids': _pos([_n('row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('mem-info', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('mem-name', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                    _n('mem-role', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
                _n('mem-meta', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('mem-team', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    _n('mem-email', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
                _n('mem-status', 'text', {'content': '', 'style': {'weight': 'medium'}}),
              ]),
            })]),
          }),
        ]),
      }),
    );
  }

  // --- Additional rich templates ---

  static Map<String, dynamic> get _projectPortfolio => _doc(
        [
          _listCell('projects', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'name', 'ty': 'str'},
            {'name': 'status', 'ty': 'str'},
            {'name': 'progress', 'ty': 'int'},
            {'name': 'lead', 'ty': 'str'},
          ], [
            {'key': 'p1', 'name': 'Valoric Web v2', 'status': 'On Track', 'progress': 72, 'lead': 'Sarah Chen'},
            {'key': 'p2', 'name': 'API Gateway Refactor', 'status': 'At Risk', 'progress': 35, 'lead': 'Marcus Rivera'},
            {'key': 'p3', 'name': 'Design System 2.0', 'status': 'Complete', 'progress': 100, 'lead': 'Aisha Patel'},
            {'key': 'p4', 'name': 'Analytics Pipeline', 'status': 'On Track', 'progress': 58, 'lead': 'Tom Nguyen'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'proj-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'proj-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lead', 'dst': 'proj-lead', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.progress', 'dst': 'proj-progress', 'fn': 'show-int', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Project Portfolio', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('projects-list', 'each', {
              'src': 'projects',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('proj-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('proj-status', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('proj-lead', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('proj-progress', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _richTasks => _doc(
        [
          _listCell('tasks', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'title', 'ty': 'str'},
            {'name': 'done', 'ty': 'bool'},
            {'name': 'priority', 'ty': 'str'},
            {'name': 'project', 'ty': 'str'},
          ], [
            {'key': 't1', 'title': 'Finalize API contracts for v2', 'done': false, 'priority': 'high', 'project': 'Web v2'},
            {'key': 't2', 'title': 'Review design system tokens', 'done': true, 'priority': 'medium', 'project': 'Design'},
            {'key': 't3', 'title': 'Set up CI/CD for Flutter builds', 'done': false, 'priority': 'high', 'project': 'Platform'},
            {'key': 't4', 'title': 'Write onboarding documentation', 'done': false, 'priority': 'low', 'project': 'Web v2'},
            {'key': 't5', 'title': 'Benchmark query performance', 'done': true, 'priority': 'medium', 'project': 'Platform'},
          ]),
          _strCell('draft', ''),
          _intCell('seq', 0),
        ],
        [
          {'src': '.title', 'dst': 'task-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.done', 'dst': 'task-done', 'fn': 'show-bool', 'slot': 'label'},
          {'src': '.priority', 'dst': 'task-priority', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.project', 'dst': 'task-project', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Tasks', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('new', 'input', {'cell': 'draft', 'placeholder': 'What needs doing?', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
            _n('add', 'button', {'label': 'Add task', 'act': {'a': 'append', 'list': 'tasks', 'seq': 'seq', 'fields': [{'name': 'title', 'from': {'cell': 'draft'}}, {'name': 'priority', 'from': {'lit': 'medium'}}, {'name': 'project', 'from': {'lit': 'General'}}]}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
            _n('list', 'each', {
              'src': 'tasks',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('task-done', 'button', {'label': '✓', 'act': {'a': 'toggle', 'path': {'root': 'tasks', 'steps': [{'k': 'row', 'v': ''}, {'k': 'field', 'v': 'done'}]}}, 'style': {'radius': 's', 'border': {'w': 'hair'}}}),
                  _n('task-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('task-priority', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('task-project', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('del', 'button', {'label': 'Drop', 'act': {'a': 'drop', 'list': 'tasks', 'key': {'field': 'key'}}, 'style': {'fg': 'red-mid', 'border': {'w': 'hair'}, 'radius': 's'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _blogCms => _doc(
        [
          _listCell('posts', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'title', 'ty': 'str'},
            {'name': 'excerpt', 'ty': 'str'},
            {'name': 'author', 'ty': 'str'},
            {'name': 'date', 'ty': 'str'},
            {'name': 'status', 'ty': 'str'},
          ], [
            {'key': 'b1', 'title': 'Why We Built Valoric', 'excerpt': 'The story of how three verbs on one document became a product.', 'author': 'Sarah Chen', 'date': '2026-08-01', 'status': 'published'},
            {'key': 'b2', 'title': 'Honest States: Designing for Reality', 'excerpt': 'Empty, loading, and error states are features, not afterthoughts.', 'author': 'Aisha Patel', 'date': '2026-07-28', 'status': 'published'},
            {'key': 'b3', 'title': 'The Case Against Templates', 'excerpt': 'Templates constrain. Descriptions liberate. Here is why we chose natural language.', 'author': 'Marcus Rivera', 'date': '2026-07-20', 'status': 'draft'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'post-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.excerpt', 'dst': 'post-excerpt', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.author', 'dst': 'post-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'post-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'post-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Articles', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('posts-list', 'each', {
              'src': 'posts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('post-title', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
                  _n('post-excerpt', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('post-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('post-author', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('post-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('post-status', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _ecommerceStore => _doc(
        [
          _listCell('products', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'name', 'ty': 'str'},
            {'name': 'price', 'ty': 'str'},
            {'name': 'category', 'ty': 'str'},
            {'name': 'stock', 'ty': 'int'},
          ], [
            {'key': 'e1', 'name': 'Valoric Hoodie', 'price': '\$68', 'category': 'Apparel', 'stock': 42},
            {'key': 'e2', 'name': 'Developer Sticker Pack', 'price': '\$12', 'category': 'Accessories', 'stock': 200},
            {'key': 'e3', 'name': 'Mechanical Keyboard', 'price': '\$189', 'category': 'Electronics', 'stock': 15},
            {'key': 'e4', 'name': 'Desk Mat — Three Verbs', 'price': '\$34', 'category': 'Accessories', 'stock': 80},
            {'key': 'e5', 'name': 'Valoric Cap', 'price': '\$28', 'category': 'Apparel', 'stock': 0},
            {'key': 'e6', 'name': 'USB-C Hub', 'price': '\$45', 'category': 'Electronics', 'stock': 30},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'prod-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'prod-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'prod-cat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.stock', 'dst': 'prod-stock', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Store', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('products-grid', 'each', {
              'src': 'products',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('prod-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('prod-price', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
                  _n('prod-cat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('prod-stock', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _calendarApp => _doc(
        [
          _listCell('events', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'title', 'ty': 'str'},
            {'name': 'time', 'ty': 'str'},
            {'name': 'type', 'ty': 'str'},
          ], [
            {'key': 'ev1', 'title': 'Sprint Planning', 'time': '9:00 AM', 'type': 'meeting'},
            {'key': 'ev2', 'title': 'Design Review', 'time': '11:00 AM', 'type': 'review'},
            {'key': 'ev3', 'title': 'Lunch & Learn: Valoric', 'time': '12:30 PM', 'type': 'social'},
            {'key': 'ev4', 'title': '1:1 with Marcus', 'time': '2:00 PM', 'type': 'meeting'},
            {'key': 'ev5', 'title': 'Deploy Window', 'time': '4:00 PM', 'type': 'deploy'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'ev-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'ev-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'ev-type', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Calendar', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('events-list', 'each', {
              'src': 'events',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ev-time', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                  _n('ev-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('ev-type', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _messagingApp => _doc(
        [
          _listCell('conversations', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'name', 'ty': 'str'},
            {'name': 'lastMessage', 'ty': 'str'},
            {'name': 'time', 'ty': 'str'},
            {'name': 'unread', 'ty': 'int'},
          ], [
            {'key': 'c1', 'name': 'Sarah Chen', 'lastMessage': 'Shipped the new build!', 'time': '2m', 'unread': 3},
            {'key': 'c2', 'name': 'Marcus Rivera', 'lastMessage': 'Can we sync on the roadmap?', 'time': '15m', 'unread': 0},
            {'key': 'c3', 'name': 'Design Team', 'lastMessage': 'Aisha: Updated the tokens', 'time': '1h', 'unread': 12},
            {'key': 'c4', 'name': 'Tom Nguyen', 'lastMessage': 'PR is ready for review', 'time': '3h', 'unread': 0},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'conv-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastMessage', 'dst': 'conv-last', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'conv-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.unread', 'dst': 'conv-unread', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Messages', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('conv-list', 'each', {
              'src': 'conversations',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('conv-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('conv-name', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('conv-last', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('conv-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('conv-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('conv-unread', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _crmContacts => _doc(
        [
          _listCell('contacts', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'name', 'ty': 'str'},
            {'name': 'company', 'ty': 'str'},
            {'name': 'email', 'ty': 'str'},
            {'name': 'status', 'ty': 'str'},
          ], [
            {'key': 'cr1', 'name': 'Elena Volkov', 'company': 'Meridian Labs', 'email': 'elena@meridian.io', 'status': 'active'},
            {'key': 'cr2', 'name': 'James Wright', 'company': 'Vault', 'email': 'james@vault.com', 'status': 'lead'},
            {'key': 'cr3', 'name': 'Priya Sharma', 'company': 'Northwind', 'email': 'priya@northwind.co', 'status': 'active'},
            {'key': 'cr4', 'name': 'David Kim', 'company': 'Atlas', 'email': 'david@atlas.dev', 'status': 'churned'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'ct-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.company', 'dst': 'ct-company', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.email', 'dst': 'ct-email', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'ct-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Contacts', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('contacts-list', 'each', {
              'src': 'contacts',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ct-name', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('ct-company', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('ct-email', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('ct-status', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _financeTracker => _doc(
        [
          _listCell('transactions', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'description', 'ty': 'str'},
            {'name': 'amount', 'ty': 'str'},
            {'name': 'category', 'ty': 'str'},
            {'name': 'date', 'ty': 'str'},
          ], [
            {'key': 'f1', 'description': 'Cloud infrastructure', 'amount': '-\$2,400', 'category': 'Infrastructure', 'date': 'Aug 10'},
            {'key': 'f2', 'description': 'Meridian Labs — Q3 payment', 'amount': '+\$48,000', 'category': 'Revenue', 'date': 'Aug 8'},
            {'key': 'f3', 'description': 'Design tools subscription', 'amount': '-\$180', 'category': 'Software', 'date': 'Aug 5'},
            {'key': 'f4', 'description': 'Team offsite', 'amount': '-\$3,200', 'category': 'Events', 'date': 'Aug 1'},
          ]),
        ],
        [
          {'src': '.description', 'dst': 'tx-desc', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.amount', 'dst': 'tx-amount', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'tx-cat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'tx-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Finance', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('tx-list', 'each', {
              'src': 'transactions',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tx-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tx-desc', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('tx-cat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('tx-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tx-amount', 'text', {'content': '', 'style': {'weight': 'bold'}}),
                      _n('tx-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _socialFeed => _doc(
        [
          _listCell('posts', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'author', 'ty': 'str'},
            {'name': 'content', 'ty': 'str'},
            {'name': 'likes', 'ty': 'int'},
            {'name': 'comments', 'ty': 'int'},
          ], [
            {'key': 's1', 'author': 'Sarah Chen', 'content': 'Just shipped Valoric v0.1 — generate full apps from natural language prompts. Try it!', 'likes': 42, 'comments': 8},
            {'key': 's2', 'author': 'Marcus Rivera', 'content': 'The honest-state design philosophy is a game changer. No more empty-list surprises.', 'likes': 28, 'comments': 5},
            {'key': 's3', 'author': 'Aisha Patel', 'content': 'New design tokens are live. 48 colors, 11 type steps, 7 space ranks. All from one algebra.', 'likes': 35, 'comments': 12},
          ]),
        ],
        [
          {'src': '.author', 'dst': 'post-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.content', 'dst': 'post-content', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.likes', 'dst': 'post-likes', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.comments', 'dst': 'post-comments', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Feed', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('posts-list', 'each', {
              'src': 'posts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('post-author', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('post-content', 'text', {'content': '', 'style': {'step': '0'}}),
                  _n('post-actions', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('post-likes', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('post-comments', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _richGallery => _doc(
        [
          _listCell('photos', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'title', 'ty': 'str'},
            {'name': 'location', 'ty': 'str'},
            {'name': 'date', 'ty': 'str'},
          ], [
            {'key': 'g1', 'title': 'Sunrise over the hills', 'location': 'Big Sur, CA', 'date': '2026-07-15'},
            {'key': 'g2', 'title': 'A quiet harbor', 'location': 'Portland, ME', 'date': '2026-06-22'},
            {'key': 'g3', 'title': 'City lights at dusk', 'location': 'Tokyo, Japan', 'date': '2026-05-10'},
            {'key': 'g4', 'title': 'Forest canopy', 'location': 'Olympic National Park', 'date': '2026-04-18'},
            {'key': 'g5', 'title': 'Desert road', 'location': 'Moab, UT', 'date': '2026-03-05'},
            {'key': 'g6', 'title': 'Snow on the pines', 'location': 'Aspen, CO', 'date': '2026-02-12'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'photo-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'photo-loc', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'photo-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Gallery', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('photos-grid', 'each', {
              'src': 'photos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('photo-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('photo-loc', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('photo-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _richPoll => _doc(
        [
          _intCell('opt1', 24),
          _intCell('opt2', 18),
          _intCell('opt3', 12),
          _intCell('opt4', 7),
        ],
        [
          {'src': 'opt1', 'dst': 'count-opt1', 'fn': 'show-int', 'slot': 'text'},
          {'src': 'opt2', 'dst': 'count-opt2', 'fn': 'show-int', 'slot': 'text'},
          {'src': 'opt3', 'dst': 'count-opt3', 'fn': 'show-int', 'slot': 'text'},
          {'src': 'opt4', 'dst': 'count-opt4', 'fn': 'show-int', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Which feature should we build next?', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('sub', 'text', {'content': 'Community voting — results update live', 'style': {'fg': 'ink-soft', 'step': '0'}}),
            _n('opt1-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('label-opt1', 'text', {'content': 'Dark mode by default', 'style': {'weight': 'medium'}}),
                _n('count-opt1', 'text', {'content': '', 'style': {'weight': 'bold'}}),
                _n('vote-opt1', 'button', {'label': 'Vote', 'act': {'a': 'incr', 'cell': 'opt1'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              ]),
            }),
            _n('opt2-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('label-opt2', 'text', {'content': 'Inline AI editing', 'style': {'weight': 'medium'}}),
                _n('count-opt2', 'text', {'content': '', 'style': {'weight': 'bold'}}),
                _n('vote-opt2', 'button', {'label': 'Vote', 'act': {'a': 'incr', 'cell': 'opt2'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              ]),
            }),
            _n('opt3-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('label-opt3', 'text', {'content': 'Offline-first sync', 'style': {'weight': 'medium'}}),
                _n('count-opt3', 'text', {'content': '', 'style': {'weight': 'bold'}}),
                _n('vote-opt3', 'button', {'label': 'Vote', 'act': {'a': 'incr', 'cell': 'opt3'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              ]),
            }),
            _n('opt4-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('label-opt4', 'text', {'content': 'Plugin marketplace', 'style': {'weight': 'medium'}}),
                _n('count-opt4', 'text', {'content': '', 'style': {'weight': 'bold'}}),
                _n('vote-opt4', 'button', {'label': 'Vote', 'act': {'a': 'incr', 'cell': 'opt4'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              ]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _timeTracker => _doc(
        [
          _listCell('entries', [
            {'name': 'key', 'ty': 'str'},
            {'name': 'project', 'ty': 'str'},
            {'name': 'task', 'ty': 'str'},
            {'name': 'hours', 'ty': 'str'},
            {'name': 'date', 'ty': 'str'},
          ], [
            {'key': 'tt1', 'project': 'Web v2', 'task': 'Implement OAuth flow', 'hours': '3.5', 'date': 'Aug 10'},
            {'key': 'tt2', 'project': 'Design', 'task': 'Token audit', 'hours': '2.0', 'date': 'Aug 10'},
            {'key': 'tt3', 'project': 'Platform', 'task': 'CI/CD setup', 'hours': '4.0', 'date': 'Aug 9'},
            {'key': 'tt4', 'project': 'Web v2', 'task': 'API contract review', 'hours': '1.5', 'date': 'Aug 9'},
          ]),
        ],
        [
          {'src': '.project', 'dst': 'entry-project', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.task', 'dst': 'entry-task', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.hours', 'dst': 'entry-hours', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'entry-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('heading', 'text', {'content': 'Time Tracker', 'style': {'step': '5', 'weight': 'bold'}}),
            _n('entries-list', 'each', {
              'src': 'entries',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('entry-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('entry-project', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('entry-task', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('entry-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('entry-hours', 'text', {'content': '', 'style': {'weight': 'bold'}}),
                      _n('entry-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );
}
