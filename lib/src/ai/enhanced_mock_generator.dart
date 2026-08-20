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
    if (_any(text, ['form', 'wizard', 'onboarding', 'survey'])) concepts.add('forms');
    if (_any(text, ['settings', 'preference', 'account', 'profile configuration'])) concepts.add('settings');
    if (_any(text, ['profile', 'user profile', 'my account', 'personal page'])) concepts.add('profile');
    if (_any(text, ['notification', 'alert', 'inbox', 'updates'])) concepts.add('notifications');
    if (_any(text, ['search', 'find', 'lookup', 'filter results'])) concepts.add('search');
    if (_any(text, ['chat', 'conversation', 'direct message'])) concepts.add('chat');
    if (_any(text, ['file', 'document', 'cloud storage', 'drive'])) concepts.add('files');
    if (_any(text, ['fitness', 'health', 'workout', 'exercise', 'steps'])) concepts.add('fitness');
    if (_any(text, ['recipe', 'cooking', 'meal', 'food', 'kitchen'])) concepts.add('recipes');
    if (_any(text, ['travel', 'trip', 'vacation', 'holiday', 'journey'])) concepts.add('travel');
    if (_any(text, ['notes', 'journal', 'diary', 'memo', 'notebook'])) concepts.add('notes');
    if (_any(text, ['music', 'audio', 'song', 'playlist', 'album'])) concepts.add('music');
    if (_any(text, ['weather', 'forecast', 'temperature', 'climate'])) concepts.add('weather');
    if (_any(text, ['podcast', 'episode', 'audio show', 'radio'])) concepts.add('podcast');
    if (_any(text, ['news', 'headline', 'article', 'breaking', 'journalism'])) concepts.add('news');
    if (_any(text, ['video', 'streaming', 'movie', 'film', 'watch'])) concepts.add('video');
    if (_any(text, ['forum', 'community', 'discussion', 'board', 'q&a'])) concepts.add('forum');
    if (_any(text, ['inventory', 'stock', 'warehouse', 'supply', 'product'])) concepts.add('inventory');
    if (_any(text, ['booking', 'appointment', 'schedule', 'reservation', 'calendar'])) concepts.add('booking');
    if (_any(text, ['restaurant', 'food', 'menu', 'dining', 'cafe'])) concepts.add('restaurant');
    if (_any(text, ['gym', 'fitness', 'workout', 'exercise', 'health'])) concepts.add('gym');
    if (_any(text, ['library', 'book', 'reading', 'catalog', 'borrow'])) concepts.add('library');
    if (_any(text, ['crypto', 'bitcoin', 'wallet', 'blockchain', 'defi'])) concepts.add('crypto');
    if (_any(text, ['support', 'help', 'ticket', 'faq', 'service'])) concepts.add('support');
    if (_any(text, ['real estate', 'property', 'housing', 'apartment', 'home'])) concepts.add('realestate');
    if (_any(text, ['logistics', 'shipping', 'delivery', 'tracking', 'cargo'])) concepts.add('logistics');
    if (_any(text, ['job', 'career', 'hiring', 'recruitment', 'employment'])) concepts.add('jobs');
    if (_any(text, ['event', 'concert', 'conference', 'festival', 'show'])) concepts.add('events');
    if (_any(text, ['survey', 'feedback', 'questionnaire', 'poll', 'form'])) concepts.add('survey');
    if (_any(text, ['health', 'medical', 'patient', 'doctor', 'hospital'])) concepts.add('health');
    if (_any(text, ['nonprofit', 'charity', 'donation', 'volunteer', 'cause'])) concepts.add('nonprofit');
    if (_any(text, ['government', 'civic', 'public', 'municipal', 'federal'])) concepts.add('government');
    if (_any(text, ['manufacturing', 'production', 'factory', 'assembly', 'industry'])) concepts.add('manufacturing');
    if (_any(text, ['construction', 'building', 'contractor', 'architecture', 'engineering'])) concepts.add('construction');
    if (_any(text, ['insurance', 'policy', 'coverage', 'claim', 'premium'])) concepts.add('insurance');
    if (_any(text, ['legal', 'law', 'attorney', 'case', 'court'])) concepts.add('legal');
    if (_any(text, ['telecom', 'phone', 'mobile', 'cellular', 'wireless'])) concepts.add('telecom');
    if (_any(text, ['energy', 'utility', 'power', 'electric', 'gas'])) concepts.add('energy');
    if (_any(text, ['agriculture', 'farming', 'crop', 'livestock', 'harvest'])) concepts.add('agriculture');
    if (_any(text, ['mining', 'extraction', 'quarry', 'ore', 'mineral'])) concepts.add('mining');
    if (_any(text, ['waste', 'garbage', 'recycling', 'trash', 'disposal'])) concepts.add('waste');
    if (_any(text, ['water', 'sewer', 'plumbing', 'irrigation', 'drainage'])) concepts.add('water');
    if (_any(text, ['oil', 'gas', 'petroleum', 'drilling', 'well'])) concepts.add('oilgas');
    if (_any(text, ['pharma', 'drug', 'medicine', 'prescription', 'pill'])) concepts.add('pharma');
    if (_any(text, ['automotive', 'car', 'vehicle', 'dealership', 'automobile'])) concepts.add('automotive');
    if (_any(text, ['maritime', 'shipping', 'vessel', 'cargo', 'port'])) concepts.add('maritime');
    if (_any(text, ['railway', 'train', 'rail', 'locomotive', 'transit'])) concepts.add('railway');
    if (_any(text, ['aviation', 'airline', 'flight', 'airport', 'aircraft'])) concepts.add('aviation');
    if (_any(text, ['space', 'rocket', 'satellite', 'mission', 'aerospace'])) concepts.add('space');
    if (_any(text, ['defense', 'military', 'army', 'navy', 'air force'])) concepts.add('defense');
    if (_any(text, ['cyber', 'security', 'threat', 'malware', 'firewall'])) concepts.add('cyber');
    if (_any(text, ['ai', 'machine learning', 'neural', 'deep learning', 'llm'])) concepts.add('ai');
    if (_any(text, ['iot', 'sensor', 'smart home', 'device', 'embedded'])) concepts.add('iot');
    if (_any(text, ['biotech', 'genomics', 'dna', 'rna', 'lab'])) concepts.add('biotech');
    if (_any(text, ['ar', 'vr', 'metaverse', 'xr', 'virtual reality'])) concepts.add('arvr');
    if (_any(text, ['hotel', 'hospitality', 'resort', 'lodging', 'accommodation'])) concepts.add('hotel');
    if (_any(text, ['marketplace', 'vendor', 'multi-vendor', 'b2b marketplace'])) concepts.add('marketplace');
    if (_any(text, ['dating', 'match', 'relationship', 'romance'])) concepts.add('dating');
    if (_any(text, ['video editing', 'video production', 'filmmaking', 'video project'])) concepts.add('video');
    if (_any(text, ['photo editing', 'image editing', 'photo retouch', 'image filter'])) concepts.add('photo');
    if (_any(text, ['music production', 'audio production', 'music studio', 'recording studio'])) concepts.add('musicprod');
    if (_any(text, ['delivery', 'food delivery', 'takeout', 'ordering food'])) concepts.add('delivery');
    if (_any(text, ['grocery', 'shopping', 'supermarket', 'food shopping'])) concepts.add('grocery');
    if (_any(text, ['meditation', 'mindfulness', 'wellness', 'relaxation'])) concepts.add('meditation');
    if (_any(text, ['meal planning', 'meal prep', 'diet planner', 'weekly meals'])) concepts.add('mealplan');
    if (_any(text, ['sleep', 'sleep tracker', 'sleep monitoring', 'insomnia'])) concepts.add('sleep');
    if (_any(text, ['water', 'hydration', 'water tracker', 'drink water'])) concepts.add('water');
    if (_any(text, ['habit', 'habit tracker', 'daily habits', 'routine'])) concepts.add('habit');
    if (_any(text, ['pet', 'pet care', 'dog', 'cat', 'animal'])) concepts.add('pet');
    if (_any(text, ['budget', 'budgeting', 'expense', 'spending'])) concepts.add('budget');
    if (_any(text, ['language', 'learn language', 'spanish', 'french', 'german'])) concepts.add('language');
    if (_any(text, ['plant', 'plant care', 'garden', 'houseplant', 'greenery'])) concepts.add('plant');
    if (_any(text, ['workout', 'exercise', 'gym', 'fitness', 'training'])) concepts.add('workout');
    if (_any(text, ['news', 'news reader', 'headlines', 'articles', 'breaking news'])) concepts.add('news');
    if (_any(text, ['goal', 'goal tracker', 'objectives', 'targets', 'milestones'])) concepts.add('goal');
    if (_any(text, ['subscription', 'membership', 'recurring', 'billing'])) concepts.add('subscription');
    if (_any(text, ['focus', 'pomodoro', 'timer', 'productivity', 'deep work'])) concepts.add('focus');
    if (_any(text, ['car', 'vehicle', 'auto', 'maintenance', 'repair'])) concepts.add('car');
    if (_any(text, ['moving', 'relocation', 'move', 'packing', 'movers'])) concepts.add('moving');
    if (_any(text, ['wedding', 'marriage', 'bridal', 'engagement', 'ceremony'])) concepts.add('wedding');
    if (_any(text, ['volunteer', 'volunteering', 'community service', 'nonprofit', 'charity'])) concepts.add('volunteer');
    if (_any(text, ['portfolio', 'work samples', 'projects', 'case studies', 'showcase'])) concepts.add('portfolio');
    if (_any(text, ['social media', 'instagram', 'twitter', 'facebook', 'linkedin'])) concepts.add('social');
    if (_any(text, ['stock', 'stocks', 'market', 'trading', 'investment'])) concepts.add('stock');
    if (_any(text, ['pomodoro', 'timer', 'focus timer', 'time management', 'productivity timer'])) concepts.add('pomodoro');
    if (_any(text, ['white noise', 'ambient', 'sounds', 'relaxation', 'sleep sounds'])) concepts.add('whitenoise');
    if (_any(text, ['email', 'inbox', 'mail', 'outlook', 'gmail'])) concepts.add('email');
    if (_any(text, ['maps', 'navigation', 'location', 'directions', 'nearby'])) concepts.add('maps');
    if (_any(text, ['calculator', 'calc', 'math', 'computation', 'arithmetic'])) concepts.add('calc');
    if (_any(text, ['journal', 'diary', 'daily log', 'personal log', 'reflection'])) concepts.add('journal');
    if (_any(text, ['qr code', 'qrcode', 'barcode', 'scanner', 'scan code'])) concepts.add('qr');
    if (_any(text, ['voice recorder', 'audio recorder', 'voice memo', 'audio memo', 'recording'])) concepts.add('voice');
    if (_any(text, ['pdf', 'pdf reader', 'document', 'ebook', 'reader'])) concepts.add('pdf');
    if (_any(text, ['flashlight', 'torch', 'light', 'lamp', 'beacon'])) concepts.add('flashlight');
    if (_any(text, ['compass', 'navigation', 'direction', 'orientation', 'bearing'])) concepts.add('compass');
    if (_any(text, ['level', 'spirit level', 'bubble level', 'measurement', 'angle'])) concepts.add('level');
    if (_any(text, ['mirror', 'selfie', 'camera mirror', 'front camera', 'photo mirror'])) concepts.add('mirror');
    if (_any(text, ['stopwatch', 'timer', 'lap timer', 'race timer', 'countdown'])) concepts.add('stopwatch');
    if (_any(text, ['converter', 'unit conversion', 'measurement', 'metric', 'imperial'])) concepts.add('converter');
    if (_any(text, ['dictionary', 'word lookup', 'definition', 'vocabulary', 'thesaurus'])) concepts.add('dict');
    if (_any(text, ['translation', 'translate', 'language', 'interpreter', 'localization'])) concepts.add('translate');
    if (_any(text, ['wiki', 'encyclopedia', 'knowledge', 'reference', 'information'])) concepts.add('wiki');
    if (_any(text, ['workout', 'workout planner', 'exercise plan', 'fitness plan', 'training plan'])) concepts.add('workoutplan');
    if (_any(text, ['budget', 'budget tracker', 'expense', 'spending', 'finance tracker'])) concepts.add('budget');
    if (_any(text, ['clock', 'world clock', 'timezone', 'time zone', 'alarm clock'])) concepts.add('clock');
    if (_any(text, ['barcode', 'qr code', 'scanner', 'scan', 'product lookup'])) concepts.add('barcode');
    if (_any(text, ['password', 'password manager', 'vault', 'secure notes', 'login'])) concepts.add('password');
    if (_any(text, ['rss', 'feed', 'news reader', 'atom', 'syndication'])) concepts.add('rss');
    if (_any(text, ['focus', 'concentration', 'deep work', 'flow state', 'study session'])) concepts.add('focus');
    if (_any(text, ['document', 'scanner', 'pdf', 'ocr', 'document scanner'])) concepts.add('scanner');
    if (_any(text, ['pomodoro', 'focus timer', 'concentration', 'study timer', 'productivity timer'])) concepts.add('pomodoro');
    if (_any(text, ['learning', 'course', 'education', 'training', 'study'])) concepts.add('learning'); // this is exactly the kind of pattern I'm trying to fight against... okay we gotta learn how to be composing systems, because just a basic if/else isn't enough!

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
    return keywords.any((k) {
      // Use word boundary matching to avoid false positives like "board" matching "dashboard"
      final pattern = RegExp(r'\b' + RegExp.escape(k) + r'\b', caseSensitive: false);
      return pattern.hasMatch(text);
    });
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
      'settings' => _settingsApp,
      'profile' => _profileApp,
      'notifications' => _notificationsApp,
      'search' => _searchApp,
      'chat' => _chatApp,
      'files' => _fileManagerApp,
      'fitness' => _fitnessTrackerApp,
      'recipes' => _recipeBookApp,
      'travel' => _travelPlannerApp,
      'notes' => _notesApp,
      'music' => _musicPlayerApp,
      'weather' => _weatherApp,
      'podcast' => _podcastApp,
      'news' => _newsApp,
      'video' => _videoApp,
      'learning' => _learningApp,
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

      // Prefix cells to avoid duplicate IDs across screens
      final prefixedCells = (screen['cells'] as List<Map<String, dynamic>>)
          .map((c) => _prefixCell(c, prefix))
          .toList();
      cells.addAll(prefixedCells);
      edges.addAll((screen['edges'] as List<Map<String, dynamic>>)
          .map((e) => _prefixEdge(e, prefix))
          .toList());

      final prefixedRoot = (screen['root'] as List<Map<String, dynamic>>)
          .map((n) => _prefixNode(n, prefix))
          .toList();

      screens[concept] = {
        'cells': prefixedCells,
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
    // Prefix cell references (e.g., in NInput nodes)
    if (node.containsKey('cell') && node['cell'] is String) {
      result['cell'] = '$prefix${node['cell']}';
    }
    // Prefix src references (e.g., in NEach nodes)
    if (node.containsKey('src') && node['src'] is String) {
      result['src'] = '$prefix${node['src']}';
    }
    // Prefix action cell references (e.g., in NButton nodes)
    if (node.containsKey('act') && node['act'] is Map && (node['act'] as Map).containsKey('cell')) {
      final act = Map<String, dynamic>.from(node['act'] as Map);
      final cellVal = act['cell'];
      if (cellVal is String && !cellVal.startsWith('.')) {
        act['cell'] = '$prefix$cellVal';
      }
      result['act'] = act;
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
    // `src` is a cell id when it's a bare name (opt1, backlog-n); field-path
    // references (`.title`, `.points`) start with `.` and must stay untouched.
    if (edge.containsKey('src')) {
      final src = edge['src'];
      if (src is String && !src.startsWith('.')) {
        result['src'] = '$prefix$src';
      }
    }
    return result;
  }

  /// Prefixes cell id to avoid duplicates when composing screens.
  static Map<String, dynamic> _prefixCell(Map<String, dynamic> cell, String prefix) {
    final result = <String, dynamic>{...cell};
    if (cell.containsKey('id')) {
      result['id'] = '$prefix${cell['id']}';
    }
    // Count/aggregate cells read their source via `from.of.cell`; that reference
    // must track the prefixed column/list cell id or the edge dangles.
    final from = cell['from'];
    if (from is Map && from.containsKey('of')) {
      final of = from['of'];
      if (of is Map && of.containsKey('cell')) {
        final ref = of['cell'];
        if (ref is String && !ref.startsWith('.')) {
          result['from'] = {
            ...from,
            'of': {'cell': '$prefix$ref'},
          };
        }
      }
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
        _boolCell('cta-flag', false),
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
          _n('chart-card', 'stack', {
            'dir': 'v',
            'gap': 'within-group',
            'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
            'kids': _pos([
              _n('chart-h', 'text', {'content': 'Weekly Growth', 'style': {'weight': 'medium', 'step': '2'}}),
              _n('chart-bars', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'style': {'pad': 'comfy'},
                'kids': _pos([
                  _n('bar-1', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('b1-l', 'text', {'content': 'Mon', 'style': {'fg': 'ink-soft', 'step': '0'}}), _n('b1-v', 'text', {'content': '42', 'style': {'weight': 'medium', 'step': '0'}})])} ),
                  _n('bar-2', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('b2-l', 'text', {'content': 'Tue', 'style': {'fg': 'ink-soft', 'step': '0'}}), _n('b2-v', 'text', {'content': '68', 'style': {'weight': 'medium', 'step': '0'}})])} ),
                  _n('bar-3', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('b3-l', 'text', {'content': 'Wed', 'style': {'fg': 'ink-soft', 'step': '0'}}), _n('b3-v', 'text', {'content': '55', 'style': {'weight': 'medium', 'step': '0'}})])} ),
                  _n('bar-4', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('b4-l', 'text', {'content': 'Thu', 'style': {'fg': 'ink-soft', 'step': '0'}}), _n('b4-v', 'text', {'content': '89', 'style': {'weight': 'medium', 'step': '0'}})])} ),
                  _n('bar-5', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'bg': 'green-mid', 'pad': 'comfy', 'radius': 'm'}, 'kids': _pos([_n('b5-l', 'text', {'content': 'Fri', 'style': {'fg': 'ink-soft', 'step': '0'}}), _n('b5-v', 'text', {'content': '96', 'style': {'weight': 'medium', 'step': '0'}})])} ),
                ]),
              }),
            ]),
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
                    <String, dynamic>{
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

  static Map<String, dynamic> get _settingsApp => _doc(
        [
          _strCell('profile-name', 'Sarah Chen'),
          _strCell('profile-email', 'sarah@meridian.io'),
          _boolCell('notif-email', true),
          _boolCell('notif-push', true),
          _boolCell('notif-weekly', false),
          _boolCell('dark-mode', false),
          _boolCell('two-factor', true),
        ],
        [
          {'src': '.profile-name', 'dst': 'settings-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.profile-email', 'dst': 'settings-email', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.notif-email', 'dst': 'nf-email', 'fn': 'show-bool', 'slot': 'label'},
          {'src': '.notif-push', 'dst': 'nf-push', 'fn': 'show-bool', 'slot': 'label'},
          {'src': '.notif-weekly', 'dst': 'nf-weekly', 'fn': 'show-bool', 'slot': 'label'},
          {'src': '.dark-mode', 'dst': 'dark-mode', 'fn': 'show-bool', 'slot': 'label'},
          {'src': '.two-factor', 'dst': 'two-factor', 'fn': 'show-bool', 'slot': 'label'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Settings', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('profile-card', 'stack', {
              'dir': 'h',
              'gap': 'within-group',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('avatar', 'text', {'content': 'SC', 'style': {'step': '4', 'weight': 'bold'}}),
                _n('profile-info', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('settings-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                    _n('settings-email', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
              ]),
            }),
            _n('section-h', 'text', {'content': 'Notifications', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('notif-email', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('nf-email-l', 'text', {'content': 'Email notifications', 'style': {'step': '0'}}),
                _n('nf-email', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
              ]),
            }),
            _n('notif-push', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('nf-push-l', 'text', {'content': 'Push notifications', 'style': {'step': '0'}}),
                _n('nf-push', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
              ]),
            }),
            _n('notif-weekly', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('nf-weekly-l', 'text', {'content': 'Weekly digest', 'style': {'step': '0'}}),
                _n('nf-weekly', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
              ]),
            }),
            _n('section-h2', 'text', {'content': 'Appearance & Security', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('dark-mode', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('dark-mode-l', 'text', {'content': 'Dark mode', 'style': {'step': '0'}}),
                _n('dark-mode', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
              ]),
            }),
            _n('two-factor', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('two-factor-l', 'text', {'content': 'Two-factor auth', 'style': {'step': '0'}}),
                _n('two-factor', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
              ]),
            }),
            _n('spacer', 'text', {'content': '', 'style': {'step': '0'}}),
            _n('save-btn', 'button', {'label': 'Save changes', 'act': {'a': 'toggle', 'cell': 'dark-mode'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
          ]),
        }),
      );

  static Map<String, dynamic> get _profileApp => _doc(
        [
          _strCell('profile-name', 'Sarah Chen'),
          _strCell('profile-role', 'Staff Engineer'),
          _strCell('profile-team', 'Platform'),
          _strCell('profile-email', 'sarah@meridian.io'),
          _strCell('profile-bio', 'Building tools that make teams faster. Previously at Stripe and Notion.'),
          _intCell('profile-projects', 12),
          _intCell('profile-followers', 248),
          _intCell('profile-following', 86),
        ],
        [
          {'src': '.profile-name', 'dst': 'p-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.profile-role', 'dst': 'p-role', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.profile-team', 'dst': 'p-team', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.profile-email', 'dst': 'p-email', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.profile-bio', 'dst': 'p-bio', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.profile-projects', 'dst': 'p-projects', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.profile-followers', 'dst': 'p-followers', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.profile-following', 'dst': 'p-following', 'fn': 'show-int', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Profile', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('profile-header', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'style': {'align': 'center', 'pad': 'open'},
              'kids': _pos([
                _n('avatar', 'text', {'content': 'SC', 'style': {'step': '7', 'weight': 'bold'}}),
                _n('p-name', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '3'}}),
                _n('p-role', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '1'}}),
                _n('p-team', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
              ]),
            }),
            _n('stats-row', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('stat-1', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'align': 'center'}, 'kids': _pos([_n('p-projects', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '3'}}), _n('stat-1-l', 'text', {'content': 'Projects', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                _n('stat-2', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'align': 'center'}, 'kids': _pos([_n('p-followers', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '3'}}), _n('stat-2-l', 'text', {'content': 'Followers', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
                _n('stat-3', 'stack', {'dir': 'v', 'gap': 'micro', 'style': {'align': 'center'}, 'kids': _pos([_n('p-following', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '3'}}), _n('stat-3-l', 'text', {'content': 'Following', 'style': {'fg': 'ink-soft', 'step': '0'}})])} ),
              ]),
            }),
            _n('section-h', 'text', {'content': 'About', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('p-bio', 'text', {'content': '', 'style': {'fg': 'ink-mid', 'step': '0'}}),
            _n('section-h2', 'text', {'content': 'Contact', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('p-email', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
            _n('edit-btn', 'button', {'label': 'Edit profile', 'act': {'a': 'toggle', 'cell': 'profile-projects'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
          ]),
        }),
      );

  static Map<String, dynamic> get _notificationsApp => _doc(
        [
          _listCell('notifications', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'message', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'unread', 'ty': 'bool'}, {'name': 'type', 'ty': 'str'}], [
            {'key': 'n1', 'title': 'Deployment successful', 'message': 'v2.4 has been deployed to production successfully.', 'time': '2m ago', 'unread': true, 'type': 'success'},
            {'key': 'n2', 'title': 'New comment', 'message': 'Marcus left a comment on your pull request.', 'time': '15m ago', 'unread': true, 'type': 'info'},
            {'key': 'n3', 'title': 'Build failed', 'message': 'CI pipeline failed for branch feature/auth.', 'time': '1h ago', 'unread': false, 'type': 'error'},
            {'key': 'n4', 'title': 'New follower', 'message': 'Aisha Patel started following you.', 'time': '2h ago', 'unread': false, 'type': 'info'},
            {'key': 'n5', 'title': 'Sprint completed', 'message': 'Sprint 14 has been marked as complete.', 'time': '3h ago', 'unread': false, 'type': 'success'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'notif-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.message', 'dst': 'notif-msg', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'notif-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.unread', 'dst': 'notif-unread', 'fn': 'show-bool', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'stack', {
              'dir': 'h',
              'gap': 'between-groups',
              'kids': _pos([
                _n('header-t', 'text', {'content': 'Notifications', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
                _n('mark-read', 'button', {'label': 'Mark all read', 'act': {'a': 'toggle', 'cell': 'notif-email'}, 'style': {'border': {'w': 'hair'}, 'pad': 'comfy', 'radius': 'full'}}),
              ]),
            }),
            _n('notif-list', 'each', {
              'src': 'notifications',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('notif-indicator', 'text', {'content': '', 'style': {'step': '0'}}),
                  _n('notif-content', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('notif-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('notif-msg', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('notif-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('notif-unread', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _searchApp => _doc(
        [
          _strCell('query', ''),
          _listCell('results', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'description', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'stars', 'ty': 'int'}], [
            {'key': 'r1', 'title': 'Flutter Widget Catalog', 'description': 'A comprehensive guide to built-in Flutter widgets.', 'category': 'Documentation', 'stars': 1240},
            {'key': 'r2', 'title': 'State Management Patterns', 'description': 'Comparing Provider, Riverpod, Bloc, and GetX.', 'category': 'Guide', 'stars': 890},
            {'key': 'r3', 'title': 'Dart Null Safety', 'description': 'Understanding null safety in Dart 3.', 'category': 'Documentation', 'stars': 567},
            {'key': 'r4', 'title': 'Performance Optimization', 'description': 'Tips for building fast Flutter apps.', 'category': 'Guide', 'stars': 2100},
            {'key': 'r5', 'title': 'Testing Best Practices', 'description': 'Unit, widget, and integration testing strategies.', 'category': 'Guide', 'stars': 756},
          ]),
        ],
        [
          {'src': '.query', 'dst': 'search-input', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.title', 'dst': 'result-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.description', 'dst': 'result-desc', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'result-cat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.stars', 'dst': 'result-stars', 'fn': 'show-int', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Search', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('search-box', 'input', {'cell': 'query', 'placeholder': 'Search docs, guides, and more...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
            _n('results-header', 'text', {'content': 'Top Results', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('results-list', 'each', {
              'src': 'results',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('result-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('result-desc', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('result-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('result-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('result-stars', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _chatApp => _doc(
        [
          _strCell('draft', ''),
          _listCell('messages', [{'name': 'key', 'ty': 'str'}, {'name': 'from', 'ty': 'str'}, {'name': 'text', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'isMe', 'ty': 'bool'}], [
            {'key': 'm1', 'from': 'Sarah Chen', 'text': 'Hey! Did you see the new build?', 'time': '10:30 AM', 'isMe': false},
            {'key': 'm2', 'from': 'Me', 'text': 'Yes! It looks amazing. The animations are so smooth.', 'time': '10:32 AM', 'isMe': true},
            {'key': 'm3', 'from': 'Sarah Chen', 'text': 'Right? The spring physics on the buttons feel great.', 'time': '10:33 AM', 'isMe': false},
            {'key': 'm4', 'from': 'Me', 'text': 'I love how the entrance animations cascade in.', 'time': '10:35 AM', 'isMe': true},
            {'key': 'm5', 'from': 'Sarah Chen', 'text': 'We should ship this to production today.', 'time': '10:36 AM', 'isMe': false},
          ]),
        ],
        [
          {'src': '.from', 'dst': 'msg-from', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.text', 'dst': 'msg-text', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'msg-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isMe', 'dst': 'msg-isMe', 'fn': 'show-bool', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'stack', {
              'dir': 'h',
              'gap': 'within-group',
              'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('header-avatar', 'text', {'content': 'SC', 'style': {'step': '2', 'weight': 'bold'}}),
                _n('header-info', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('header-name', 'text', {'content': 'Sarah Chen', 'style': {'weight': 'medium', 'step': '1'}}),
                    _n('header-status', 'text', {'content': 'Online', 'style': {'fg': 'green-mid', 'step': '0'}}),
                  ]),
                }),
              ]),
            }),
            _n('messages-list', 'each', {
              'src': 'messages',
              'kids': _pos([_n('msg-row', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'style': {'align': 'end'},
                'kids': _pos([
                  _n('msg-bubble', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}},
                    'kids': _pos([
                      _n('msg-from', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('msg-text', 'text', {'content': '', 'style': {'step': '0'}}),
                      _n('msg-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('msg-isMe', 'text', {'content': '', 'style': {'step': '0'}}),
                ]),
              })]),
            }),
            _n('input-bar', 'stack', {
              'dir': 'h',
              'gap': 'within-group',
              'style': {'bg': 'paper-deep', 'pad': 'comfy', 'border': {'w': 'hair'}},
              'kids': _pos([
                _n('msg-input', 'input', {'cell': 'draft', 'placeholder': 'Type a message...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
                _n('send-btn', 'button', {'label': 'Send', 'act': {'a': 'toggle', 'cell': 'draft'}, 'style': {'bg': 'blue-mid', 'pad': 'comfy', 'radius': 'full'}}),
              ]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _fileManagerApp => _doc(
        [
          _strCell('search-query', ''),
          _listCell('files', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'modified', 'ty': 'str'}, {'name': 'starred', 'ty': 'bool'}], [
            {'key': 'f1', 'name': 'Project Roadmap.pdf', 'type': 'pdf', 'size': '2.4 MB', 'modified': 'Today', 'starred': true},
            {'key': 'f2', 'name': 'Design Assets', 'type': 'folder', 'size': '156 MB', 'modified': 'Yesterday', 'starred': false},
            {'key': 'f3', 'name': 'Meeting Notes.docx', 'type': 'doc', 'size': '145 KB', 'modified': '2 days ago', 'starred': false},
            {'key': 'f4', 'name': 'Budget Spreadsheet.xlsx', 'type': 'spreadsheet', 'size': '890 KB', 'modified': '3 days ago', 'starred': true},
            {'key': 'f5', 'name': 'Team Photo.jpg', 'type': 'image', 'size': '4.2 MB', 'modified': '1 week ago', 'starred': false},
            {'key': 'f6', 'name': 'Product Demo.mp4', 'type': 'video', 'size': '128 MB', 'modified': '2 weeks ago', 'starred': false},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'file-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'file-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'file-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.modified', 'dst': 'file-modified', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.starred', 'dst': 'file-star', 'fn': 'show-bool', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Files', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('search', 'input', {'cell': 'search-query', 'placeholder': 'Search files...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
            _n('files-list', 'each', {
              'src': 'files',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('file-icon', 'text', {'content': '', 'style': {'step': '2'}}),
                  _n('file-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('file-name', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('file-meta', 'stack', {
                        'dir': 'h',
                        'gap': 'micro',
                        'kids': _pos([
                          _n('file-type', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                          _n('file-size', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                          _n('file-modified', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                        ]),
                      }),
                    ]),
                  }),
                  _n('file-star', 'text', {'content': '', 'style': {'step': '1'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _fitnessTrackerApp => _doc(
        [
          _intCell('steps', 8432),
          _intCell('goal', 10000),
          _intCell('calories', 420),
          _intCell('active-minutes', 45),
          _listCell('workouts', [{'name': 'key', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'calories', 'ty': 'int'}, {'name': 'day', 'ty': 'str'}], [
            {'key': 'w1', 'type': 'Running', 'duration': '32 min', 'calories': 320, 'day': 'Today'},
            {'key': 'w2', 'type': 'Cycling', 'duration': '45 min', 'calories': 280, 'day': 'Yesterday'},
            {'key': 'w3', 'type': 'Yoga', 'duration': '60 min', 'calories': 180, 'day': '2 days ago'},
            {'key': 'w4', 'type': 'Swimming', 'duration': '40 min', 'calories': 350, 'day': '3 days ago'},
          ]),
        ],
        [
          {'src': '.steps', 'dst': 'steps-val', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.goal', 'dst': 'steps-goal', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.calories', 'dst': 'cal-val', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.active-minutes', 'dst': 'active-val', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.type', 'dst': 'workout-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'workout-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'workout-cal', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.day', 'dst': 'workout-day', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Today', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('steps-card', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('steps-label', 'text', {'content': 'Steps', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                _n('steps-row', 'stack', {
                  'dir': 'h',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('steps-val', 'text', {'content': '', 'style': {'step': '6', 'weight': 'bold'}}),
                    _n('steps-goal', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '2'}}),
                  ]),
                }),
                _n('steps-bar', 'text', {'content': '', 'style': {'step': '0'}}),
              ]),
            }),
            _n('stats-row', 'grid', {
              'cols': '2',
              'gap': 'within-group',
              'kids': _pos([_n('stat', 'each', {
                'src': 'workouts',
                'kids': _pos([_n('stat-card', 'stack', {
                  'dir': 'v',
                  'gap': 'micro',
                  'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                  'kids': _pos([
                    _n('stat-label', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    _n('stat-value', 'text', {'content': '', 'style': {'step': '3', 'weight': 'bold'}}),
                  ]),
                })]),
              })]),
            }),
            _n('workouts-h', 'text', {'content': 'Recent Workouts', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('workouts-list', 'each', {
              'src': 'workouts',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('workout-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('workout-type', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('workout-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('workout-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'style': {'align': 'end'},
                    'kids': _pos([
                      _n('workout-cal', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('workout-day', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _recipeBookApp => _doc(
        [
          _strCell('search-query', ''),
          _listCell('recipes', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'cuisine', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'difficulty', 'ty': 'str'}, {'name': 'rating', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}], [
            {'key': 'r1', 'title': 'Spaghetti Carbonara', 'cuisine': 'Italian', 'time': '25 min', 'difficulty': 'Easy', 'rating': '4.8', 'calories': '520'},
            {'key': 'r2', 'title': 'Chicken Teriyaki Bowl', 'cuisine': 'Japanese', 'time': '35 min', 'difficulty': 'Medium', 'rating': '4.6', 'calories': '480'},
            {'key': 'r3', 'title': 'Vegetable Curry', 'cuisine': 'Indian', 'time': '45 min', 'difficulty': 'Medium', 'rating': '4.7', 'calories': '380'},
            {'key': 'r4', 'title': 'Caesar Salad', 'cuisine': 'American', 'time': '15 min', 'difficulty': 'Easy', 'rating': '4.5', 'calories': '280'},
            {'key': 'r5', 'title': 'Beef Tacos', 'cuisine': 'Mexican', 'time': '30 min', 'difficulty': 'Easy', 'rating': '4.9', 'calories': '420'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'recipe-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cuisine', 'dst': 'recipe-cuisine', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'recipe-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.difficulty', 'dst': 'recipe-diff', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.rating', 'dst': 'recipe-rating', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'recipe-cal', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Recipes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('search', 'input', {'cell': 'search-query', 'placeholder': 'Search recipes...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
            _n('recipes-list', 'each', {
              'src': 'recipes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('recipe-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('recipe-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('recipe-cuisine', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('recipe-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('recipe-diff', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('recipe-stats', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('recipe-rating', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('recipe-cal', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _travelPlannerApp => _doc(
        [
          _listCell('trips', [{'name': 'key', 'ty': 'str'}, {'name': 'destination', 'ty': 'str'}, {'name': 'dates', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'budget', 'ty': 'str'}, {'name': 'travelers', 'ty': 'int'}], [
            {'key': 't1', 'destination': 'Tokyo, Japan', 'dates': 'Mar 15-22, 2026', 'status': 'Upcoming', 'budget': '4.2k USD', 'travelers': 2},
            {'key': 't2', 'destination': 'Paris, France', 'dates': 'May 1-8, 2026', 'status': 'Planning', 'budget': '3.8k USD', 'travelers': 2},
            {'key': 't3', 'destination': 'Bali, Indonesia', 'dates': 'Jul 10-20, 2026', 'status': 'Planning', 'budget': '2.5k USD', 'travelers': 4},
            {'key': 't4', 'destination': 'New York, USA', 'dates': 'Dec 20-27, 2025', 'status': 'Completed', 'budget': '3.2k USD', 'travelers': 3},
          ]),
        ],
        [
          {'src': '.destination', 'dst': 'trip-dest', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dates', 'dst': 'trip-dates', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'trip-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.budget', 'dst': 'trip-budget', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.travelers', 'dst': 'trip-travelers', 'fn': 'show-int', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Trips', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('trips-list', 'each', {
              'src': 'trips',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('trip-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('trip-dest', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('trip-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('trip-dates', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('trip-footer', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('trip-budget', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('trip-travelers', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _notesApp => _doc(
        [
          _strCell('search-query', ''),
          _listCell('notes', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'preview', 'ty': 'str'}, {'name': 'modified', 'ty': 'str'}, {'name': 'color', 'ty': 'str'}], [
            {'key': 'n1', 'title': 'Meeting Notes', 'preview': 'Discussed Q4 roadmap and sprint planning...', 'modified': 'Today', 'color': 'blue'},
            {'key': 'n2', 'title': 'Recipe Ideas', 'preview': 'Pasta carbonara, chicken teriyaki, veggie curry...', 'modified': 'Yesterday', 'color': 'green'},
            {'key': 'n3', 'title': 'Book Recommendations', 'preview': 'Atomic Habits, Deep Work, The Pragmatic...', 'modified': '2 days ago', 'color': 'amber'},
            {'key': 'n4', 'title': 'Travel Plans', 'preview': 'Tokyo in March, Paris in May, Bali in July...', 'modified': '3 days ago', 'color': 'red'},
            {'key': 'n5', 'title': 'Project Ideas', 'preview': 'AI-powered code review tool, fitness tracker...', 'modified': '1 week ago', 'color': 'blue'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'note-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.preview', 'dst': 'note-preview', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.modified', 'dst': 'note-modified', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Notes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('search', 'input', {'cell': 'search-query', 'placeholder': 'Search notes...', 'style': {'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}}}),
            _n('notes-list', 'each', {
              'src': 'notes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'micro',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('note-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('note-preview', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('note-modified', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _musicPlayerApp => _doc(
        [
          _intCell('current-track', 0),
          _intCell('is-playing', 0),
          _listCell('tracks', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'artist', 'ty': 'str'}, {'name': 'album', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'genre', 'ty': 'str'}], [
            {'key': 'tr1', 'title': 'Midnight City', 'artist': 'M83', 'album': 'Hurry Up, Were Dreaming', 'duration': '4:03', 'genre': 'Electronic'},
            {'key': 'tr2', 'title': 'Blinding Lights', 'artist': 'The Weeknd', 'album': 'After Hours', 'duration': '3:20', 'genre': 'Pop'},
            {'key': 'tr3', 'title': 'Starboy', 'artist': 'The Weeknd', 'album': 'Starboy', 'duration': '3:50', 'genre': 'R&B'},
            {'key': 'tr4', 'title': 'Take On Me', 'artist': 'a-ha', 'album': 'Hunting High and Low', 'duration': '3:48', 'genre': 'Synthpop'},
            {'key': 'tr5', 'title': 'Levitating', 'artist': 'Dua Lipa', 'album': 'Future Nostalgia', 'duration': '3:23', 'genre': 'Pop'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'track-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.artist', 'dst': 'track-artist', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.album', 'dst': 'track-album', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'track-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.genre', 'dst': 'track-genre', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Music', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('now-playing', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('now-title', 'text', {'content': 'Midnight City', 'style': {'weight': 'medium', 'step': '2'}}),
                _n('now-artist', 'text', {'content': 'M83', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                _n('now-progress', 'text', {'content': '1:45 / 4:03', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
              ]),
            }),
            _n('tracks-h', 'text', {'content': 'Queue', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('tracks-list', 'each', {
              'src': 'tracks',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('track-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('track-title', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('track-artist', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('track-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'style': {'align': 'end'},
                    'kids': _pos([
                      _n('track-genre', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('track-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _weatherApp => _doc(
        [
          _intCell('temperature', 72),
          _strCell('condition', 'Partly Cloudy'),
          _strCell('location', 'San Francisco, CA'),
          _intCell('humidity', 65),
          _intCell('wind', 12),
          _listCell('forecast', [{'name': 'key', 'ty': 'str'}, {'name': 'day', 'ty': 'str'}, {'name': 'high', 'ty': 'int'}, {'name': 'low', 'ty': 'int'}, {'name': 'condition', 'ty': 'str'}], [
            {'key': 'f1', 'day': 'Today', 'high': 74, 'low': 58, 'condition': 'Partly Cloudy'},
            {'key': 'f2', 'day': 'Tomorrow', 'high': 76, 'low': 60, 'condition': 'Sunny'},
            {'key': 'f3', 'day': 'Wednesday', 'high': 71, 'low': 55, 'condition': 'Rainy'},
            {'key': 'f4', 'day': 'Thursday', 'high': 68, 'low': 52, 'condition': 'Cloudy'},
            {'key': 'f5', 'day': 'Friday', 'high': 73, 'low': 57, 'condition': 'Sunny'},
          ]),
        ],
        [
          {'src': '.temperature', 'dst': 'temp-val', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.day', 'dst': 'forecast-day', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.high', 'dst': 'forecast-high', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.low', 'dst': 'forecast-low', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.condition', 'dst': 'forecast-cond', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Weather', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('current', 'stack', {
              'dir': 'v',
              'gap': 'within-group',
              'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
              'kids': _pos([
                _n('location', 'text', {'content': 'San Francisco, CA', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                _n('temp-row', 'stack', {
                  'dir': 'h',
                  'gap': 'micro',
                  'kids': _pos([
                    _n('temp-val', 'text', {'content': '', 'style': {'step': '7', 'weight': 'bold'}}),
                    _n('temp-unit', 'text', {'content': 'F', 'style': {'step': '3', 'fg': 'ink-soft'}}),
                  ]),
                }),
                _n('condition', 'text', {'content': 'Partly Cloudy', 'style': {'step': '1'}}),
                _n('details-row', 'stack', {
                  'dir': 'h',
                  'gap': 'between-groups',
                  'kids': _pos([
                    _n('humidity', 'text', {'content': 'Humidity: 65%', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    _n('wind', 'text', {'content': 'Wind: 12 mph', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  ]),
                }),
              ]),
            }),
            _n('forecast-h', 'text', {'content': '5-Day Forecast', 'style': {'weight': 'medium', 'step': '2'}}),
            _n('forecast-list', 'each', {
              'src': 'forecast',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('forecast-day', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                  _n('forecast-cond', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('forecast-temps', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('forecast-high', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('forecast-low', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _podcastApp => _doc(
        [
          _listCell('episodes', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'show', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'day', 'ty': 'str'}, {'name': 'played', 'ty': 'str'}], [
            {'key': 'e1', 'title': 'The Future of AI', 'show': 'Tech Talk Daily', 'duration': '45 min', 'day': 'Today', 'played': '20 min left'},
            {'key': 'e2', 'title': 'Climate Change Solutions', 'show': 'Green Planet', 'duration': '32 min', 'day': 'Yesterday', 'played': 'Completed'},
            {'key': 'e3', 'title': 'Startup Stories', 'show': 'Founder Files', 'duration': '58 min', 'day': '2 days ago', 'played': 'Not started'},
            {'key': 'e4', 'title': 'Mindfulness Basics', 'show': 'Calm Minds', 'duration': '25 min', 'day': '3 days ago', 'played': 'Completed'},
            {'key': 'e5', 'title': 'Space Exploration', 'show': 'Cosmos Weekly', 'duration': '41 min', 'day': '1 week ago', 'played': '15 min left'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'ep-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.show', 'dst': 'ep-show', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'ep-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.day', 'dst': 'ep-day', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.played', 'dst': 'ep-played', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Podcasts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('episodes-list', 'each', {
              'src': 'episodes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ep-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('ep-show', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('ep-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('ep-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('ep-day', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('ep-played', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _newsApp => _doc(
        [
          _listCell('articles', [{'name': 'key', 'ty': 'str'}, {'name': 'headline', 'ty': 'str'}, {'name': 'source', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'summary', 'ty': 'str'}], [
            {'key': 'a1', 'headline': 'AI Breakthrough in Healthcare', 'source': 'Tech Today', 'category': 'Technology', 'time': '2 hours ago', 'summary': 'New AI system can detect diseases with 95% accuracy...'},
            {'key': 'a2', 'headline': 'Climate Summit Reaches Agreement', 'source': 'Global News', 'category': 'Environment', 'time': '4 hours ago', 'summary': 'World leaders commit to reducing emissions by 50%...'},
            {'key': 'a3', 'headline': 'Markets Rally on Strong Earnings', 'source': 'Finance Daily', 'category': 'Business', 'time': '6 hours ago', 'summary': 'Major indices rise as companies report better than expected...'},
            {'key': 'a4', 'headline': 'New Space Mission Launched', 'source': 'Science Weekly', 'category': 'Science', 'time': '8 hours ago', 'summary': 'NASA successfully launches probe to study Jupiter moons...'},
            {'key': 'a5', 'headline': 'Sports Championship Finals', 'source': 'Sports Central', 'category': 'Sports', 'time': '12 hours ago', 'summary': 'Underdog team advances to finals after stunning victory...'},
          ]),
        ],
        [
          {'src': '.headline', 'dst': 'article-headline', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.source', 'dst': 'article-source', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'article-cat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'article-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.summary', 'dst': 'article-summary', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'News', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('articles-list', 'each', {
              'src': 'articles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('article-headline', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('article-summary', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('article-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('article-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('article-source', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                      _n('article-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _videoApp => _doc(
        [
          _listCell('videos', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'channel', 'ty': 'str'}, {'name': 'views', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'uploaded', 'ty': 'str'}], [
            {'key': 'v1', 'title': 'Flutter Animation Tutorial', 'channel': 'Code With Me', 'views': '125K', 'duration': '12:34', 'uploaded': '2 days ago'},
            {'key': 'v2', 'title': 'Building a Todo App', 'channel': 'Dev Simplified', 'views': '89K', 'duration': '18:22', 'uploaded': '5 days ago'},
            {'key': 'v3', 'title': 'State Management Guide', 'channel': 'Flutter Pro', 'views': '210K', 'duration': '24:15', 'uploaded': '1 week ago'},
            {'key': 'v4', 'title': 'Custom Paint Masterclass', 'channel': 'Design Code', 'views': '67K', 'duration': '31:48', 'uploaded': '2 weeks ago'},
            {'key': 'v5', 'title': 'Responsive Layout Tips', 'channel': 'UI/UX Lab', 'views': '156K', 'duration': '15:03', 'uploaded': '3 weeks ago'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'video-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.channel', 'dst': 'video-channel', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.views', 'dst': 'video-views', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'video-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.uploaded', 'dst': 'video-uploaded', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Videos', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('videos-list', 'each', {
              'src': 'videos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('video-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('video-channel', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('video-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('video-views', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('video-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('video-uploaded', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _learningApp => _doc(
        [
          _listCell('courses', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'instructor', 'ty': 'str'}, {'name': 'lessons', 'ty': 'int'}, {'name': 'rating', 'ty': 'str'}, {'name': 'level', 'ty': 'str'}], [
            {'key': 'c1', 'title': 'Flutter Fundamentals', 'instructor': 'Jane Smith', 'lessons': 24, 'rating': '4.8', 'level': 'Beginner'},
            {'key': 'c2', 'title': 'Advanced Dart Patterns', 'instructor': 'John Doe', 'lessons': 18, 'rating': '4.9', 'level': 'Advanced'},
            {'key': 'c3', 'title': 'UI/UX Design Principles', 'instructor': 'Sarah Lee', 'lessons': 32, 'rating': '4.7', 'level': 'Intermediate'},
            {'key': 'c4', 'title': 'State Management Mastery', 'instructor': 'Mike Chen', 'lessons': 16, 'rating': '4.6', 'level': 'Intermediate'},
            {'key': 'c5', 'title': 'Testing Flutter Apps', 'instructor': 'Emily Wang', 'lessons': 20, 'rating': '4.5', 'level': 'Beginner'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'course-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.instructor', 'dst': 'course-instructor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lessons', 'dst': 'course-lessons', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.rating', 'dst': 'course-rating', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.level', 'dst': 'course-level', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Learn', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('courses-list', 'each', {
              'src': 'courses',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('course-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('course-instructor', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('course-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('course-level', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('course-lessons', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                      _n('course-rating', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _forumApp => _doc(
        [
          _listCell('topics', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'author', 'ty': 'str'}, {'name': 'replies', 'ty': 'int'}, {'name': 'views', 'ty': 'str'}, {'name': 'lastActivity', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}], [
            {'key': 't1', 'title': 'Best practices for Flutter state management', 'author': 'dev_sarah', 'replies': 24, 'views': '1.2K', 'lastActivity': '2 hours ago', 'category': 'Flutter'},
            {'key': 't2', 'title': 'How to optimize app performance', 'author': 'code_master', 'replies': 18, 'views': '856', 'lastActivity': '4 hours ago', 'category': 'Performance'},
            {'key': 't3', 'title': 'Design systems in mobile apps', 'author': 'ux_emma', 'replies': 32, 'views': '2.1K', 'lastActivity': '6 hours ago', 'category': 'Design'},
            {'key': 't4', 'title': 'Testing strategies for production apps', 'author': 'qa_lead', 'replies': 15, 'views': '643', 'lastActivity': '1 day ago', 'category': 'Testing'},
            {'key': 't5', 'title': 'CI/CD pipelines for mobile development', 'author': 'devops_pro', 'replies': 21, 'views': '987', 'lastActivity': '2 days ago', 'category': 'DevOps'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'topic-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.author', 'dst': 'topic-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.replies', 'dst': 'topic-replies', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.views', 'dst': 'topic-views', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastActivity', 'dst': 'topic-activity', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'topic-cat', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Forum', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('topics-list', 'each', {
              'src': 'topics',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('topic-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('topic-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('topic-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('topic-author', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                      _n('topic-replies', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                      _n('topic-views', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                      _n('topic-activity', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _inventoryApp => _doc(
        [
          _listCell('items', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'sku', 'ty': 'str'}, {'name': 'qty', 'ty': 'int'}, {'name': 'price', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}], [
            {'key': 'i1', 'name': 'Wireless Headphones', 'sku': 'WH-001', 'qty': 145, 'price': '79.99', 'status': 'In Stock', 'category': 'Electronics'},
            {'key': 'i2', 'name': 'USB-C Cable', 'sku': 'UC-002', 'qty': 12, 'price': '12.99', 'status': 'Low Stock', 'category': 'Accessories'},
            {'key': 'i3', 'name': 'Mechanical Keyboard', 'sku': 'MK-003', 'qty': 0, 'price': '149.99', 'status': 'Out of Stock', 'category': 'Electronics'},
            {'key': 'i4', 'name': 'Mouse Pad XL', 'sku': 'MP-004', 'qty': 89, 'price': '24.99', 'status': 'In Stock', 'category': 'Accessories'},
            {'key': 'i5', 'name': 'Webcam HD', 'sku': 'WC-005', 'qty': 34, 'price': '59.99', 'status': 'In Stock', 'category': 'Electronics'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'item-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sku', 'dst': 'item-sku', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.qty', 'dst': 'item-qty', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.price', 'dst': 'item-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'item-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'item-cat', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Inventory', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('items-list', 'each', {
              'src': 'items',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('item-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('item-name', 'text', {'content': '', 'style': {'weight': 'medium'}}),
                      _n('item-sku', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('item-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'style': {'align': 'end'},
                    'kids': _pos([
                      _n('item-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('item-qty', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('item-price', 'text', {'content': '', 'style': {'step': '0'}}),
                      _n('item-status', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _bookingApp => _doc(
        [
          _listCell('appointments', [{'name': 'key', 'ty': 'str'}, {'name': 'service', 'ty': 'str'}, {'name': 'client', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'b1', 'service': 'Hair Cut & Style', 'client': 'Alex Johnson', 'time': '9:00 AM', 'duration': '45 min', 'status': 'Confirmed'},
            {'key': 'b2', 'service': 'Massage Therapy', 'client': 'Maria Garcia', 'time': '10:30 AM', 'duration': '60 min', 'status': 'Confirmed'},
            {'key': 'b3', 'service': 'Dental Cleaning', 'client': 'James Wilson', 'time': '1:00 PM', 'duration': '30 min', 'status': 'Pending'},
            {'key': 'b4', 'service': 'Eye Exam', 'client': 'Sarah Chen', 'time': '2:30 PM', 'duration': '20 min', 'status': 'Confirmed'},
            {'key': 'b5', 'service': 'Physical Therapy', 'client': 'Tom Brown', 'time': '4:00 PM', 'duration': '50 min', 'status': 'Cancelled'},
          ]),
        ],
        [
          {'src': '.service', 'dst': 'apt-service', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.client', 'dst': 'apt-client', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'apt-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'apt-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'apt-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Bookings', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('appointments-list', 'each', {
              'src': 'appointments',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('apt-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('apt-service', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('apt-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('apt-client', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('apt-time-row', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('apt-time', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('apt-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _restaurantApp => _doc(
        [
          _listCell('menu', [{'name': 'key', 'ty': 'str'}, {'name': 'dish', 'ty': 'str'}, {'name': 'description', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'popular', 'ty': 'str'}], [
            {'key': 'm1', 'dish': 'Truffle Pasta', 'description': 'Creamy pasta with black truffle shavings', 'price': '24', 'category': 'Mains', 'popular': 'true'},
            {'key': 'm2', 'dish': 'Caesar Salad', 'description': 'Fresh romaine with parmesan and croutons', 'price': '14', 'category': 'Starters', 'popular': 'false'},
            {'key': 'm3', 'dish': 'Grilled Salmon', 'description': 'Atlantic salmon with lemon butter sauce', 'price': '28', 'category': 'Mains', 'popular': 'true'},
            {'key': 'm4', 'dish': 'Bruschetta', 'description': 'Toasted bread with tomato and basil', 'price': '12', 'category': 'Starters', 'popular': 'false'},
            {'key': 'm5', 'dish': 'Tiramisu', 'description': 'Classic Italian coffee-flavored dessert', 'price': '10', 'category': 'Desserts', 'popular': 'true'},
          ]),
        ],
        [
          {'src': '.dish', 'dst': 'item-dish', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.description', 'dst': 'item-desc', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'item-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'item-cat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.popular', 'dst': 'item-pop', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Menu', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('menu-list', 'each', {
              'src': 'menu',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('item-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('item-dish', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('item-desc', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('item-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                    ]),
                  }),
                  _n('item-price', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _gymApp => _doc(
        [
          _listCell('classes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'trainer', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'spots', 'ty': 'int'}, {'name': 'level', 'ty': 'str'}], [
            {'key': 'g1', 'name': 'Morning Yoga', 'trainer': 'Sarah Lee', 'time': '7:00 AM', 'duration': '60 min', 'spots': 8, 'level': 'Beginner'},
            {'key': 'g2', 'name': 'HIIT Blast', 'trainer': 'Mike Chen', 'time': '12:00 PM', 'duration': '45 min', 'spots': 3, 'level': 'Advanced'},
            {'key': 'g3', 'name': 'Spin Class', 'trainer': 'Emma Wang', 'time': '5:30 PM', 'duration': '50 min', 'spots': 12, 'level': 'Intermediate'},
            {'key': 'g4', 'name': 'Pilates', 'trainer': 'Lisa Park', 'time': '9:00 AM', 'duration': '55 min', 'spots': 6, 'level': 'Beginner'},
            {'key': 'g5', 'name': 'Boxing', 'trainer': 'Tom Brown', 'time': '6:00 PM', 'duration': '45 min', 'spots': 0, 'level': 'Advanced'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'class-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.trainer', 'dst': 'class-trainer', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'class-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'class-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spots', 'dst': 'class-spots', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.level', 'dst': 'class-level', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Classes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('classes-list', 'each', {
              'src': 'classes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('class-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('class-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('class-level', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('class-trainer', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('class-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('class-time', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('class-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('class-spots', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _libraryApp => _doc(
        [
          _listCell('books', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'author', 'ty': 'str'}, {'name': 'year', 'ty': 'int'}, {'name': 'genre', 'ty': 'str'}, {'name': 'available', 'ty': 'str'}], [
            {'key': 'bk1', 'title': 'The Great Gatsby', 'author': 'F. Scott Fitzgerald', 'year': 1925, 'genre': 'Fiction', 'available': '3 copies'},
            {'key': 'bk2', 'title': 'To Kill a Mockingbird', 'author': 'Harper Lee', 'year': 1960, 'genre': 'Fiction', 'available': '1 copy'},
            {'key': 'bk3', 'title': '1984', 'author': 'George Orwell', 'year': 1949, 'genre': 'Dystopian', 'available': 'Checked out'},
            {'key': 'bk4', 'title': 'Pride and Prejudice', 'author': 'Jane Austen', 'year': 1813, 'genre': 'Romance', 'available': '2 copies'},
            {'key': 'bk5', 'title': 'The Catcher in the Rye', 'author': 'J.D. Salinger', 'year': 1951, 'genre': 'Fiction', 'available': 'Available'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'book-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.author', 'dst': 'book-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.year', 'dst': 'book-year', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.genre', 'dst': 'book-genre', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.available', 'dst': 'book-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Library', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('books-list', 'each', {
              'src': 'books',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('book-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('book-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('book-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('book-author', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('book-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('book-genre', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('book-year', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _cryptoApp => _doc(
        [
          _listCell('assets', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'symbol', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'change', 'ty': 'str'}, {'name': 'holdings', 'ty': 'str'}], [
            {'key': 'c1', 'name': 'Bitcoin', 'symbol': 'BTC', 'price': '43,250', 'change': '+2.4%', 'holdings': '0.52 BTC'},
            {'key': 'c2', 'name': 'Ethereum', 'symbol': 'ETH', 'price': '2,280', 'change': '+1.8%', 'holdings': '4.1 ETH'},
            {'key': 'c3', 'name': 'Solana', 'symbol': 'SOL', 'price': '98.50', 'change': '-0.5%', 'holdings': '125 SOL'},
            {'key': 'c4', 'name': 'Cardano', 'symbol': 'ADA', 'price': '0.58', 'change': '+3.2%', 'holdings': '2,500 ADA'},
            {'key': 'c5', 'name': 'Polygon', 'symbol': 'MATIC', 'price': '0.92', 'change': '-1.1%', 'holdings': '1,800 MATIC'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'asset-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.symbol', 'dst': 'asset-symbol', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'asset-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.change', 'dst': 'asset-change', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.holdings', 'dst': 'asset-holdings', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Wallet', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('assets-list', 'each', {
              'src': 'assets',
              'kids': _pos([_n('row', 'stack', {
                'dir': 'h',
                'gap': 'between-groups',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('asset-info', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('asset-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('asset-symbol', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('asset-meta', 'stack', {
                    'dir': 'v',
                    'gap': 'micro',
                    'style': {'align': 'end'},
                    'kids': _pos([
                      _n('asset-price', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('asset-change', 'text', {'content': '', 'style': {'step': '0'}}),
                      _n('asset-holdings', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _supportApp => _doc(
        [
          _listCell('tickets', [{'name': 'key', 'ty': 'str'}, {'name': 'subject', 'ty': 'str'}, {'name': 'requester', 'ty': 'str'}, {'name': 'priority', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'created', 'ty': 'str'}], [
            {'key': 's1', 'subject': 'Cannot access dashboard', 'requester': 'john@example.com', 'priority': 'High', 'status': 'Open', 'created': '2 hours ago'},
            {'key': 's2', 'subject': 'Billing question', 'requester': 'sarah@company.com', 'priority': 'Medium', 'status': 'In Progress', 'created': '5 hours ago'},
            {'key': 's3', 'subject': 'Feature request: dark mode', 'requester': 'mike@startup.io', 'priority': 'Low', 'status': 'Open', 'created': '1 day ago'},
            {'key': 's4', 'subject': 'Login issues after update', 'requester': 'lisa@org.net', 'priority': 'High', 'status': 'Resolved', 'created': '2 days ago'},
            {'key': 's5', 'subject': 'API rate limit question', 'requester': 'tom@dev.co', 'priority': 'Medium', 'status': 'In Progress', 'created': '3 days ago'},
          ]),
        ],
        [
          {'src': '.subject', 'dst': 'ticket-subject', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.requester', 'dst': 'ticket-requester', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.priority', 'dst': 'ticket-priority', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'ticket-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.created', 'dst': 'ticket-created', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Support', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tickets-list', 'each', {
              'src': 'tickets',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ticket-subject', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('ticket-requester', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('ticket-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('ticket-priority', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('ticket-status', 'text', {'content': '', 'style': {'step': '-1'}}),
                      _n('ticket-created', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _realEstateApp => _doc(
        [
          _listCell('properties', [{'name': 'key', 'ty': 'str'}, {'name': 'address', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'beds', 'ty': 'int'}, {'name': 'baths', 'ty': 'int'}, {'name': 'sqft', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}], [
            {'key': 'p1', 'address': '123 Oak Street, San Francisco', 'price': '1,250,000', 'beds': 3, 'baths': 2, 'sqft': '1,850', 'type': 'House'},
            {'key': 'p2', 'address': '456 Market Ave, Unit 12B', 'price': '850,000', 'beds': 2, 'baths': 2, 'sqft': '1,200', 'type': 'Condo'},
            {'key': 'p3', 'address': '789 Pine Road, Oakland', 'price': '2,100,000', 'beds': 5, 'baths': 4, 'sqft': '3,200', 'type': 'House'},
            {'key': 'p4', 'address': '321 Elm Blvd, Berkeley', 'price': '675,000', 'beds': 1, 'baths': 1, 'sqft': '850', 'type': 'Apartment'},
            {'key': 'p5', 'address': '654 Maple Lane, Palo Alto', 'price': '3,500,000', 'beds': 6, 'baths': 5, 'sqft': '4,500', 'type': 'Estate'},
          ]),
        ],
        [
          {'src': '.address', 'dst': 'prop-address', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'prop-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.beds', 'dst': 'prop-beds', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.baths', 'dst': 'prop-baths', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.sqft', 'dst': 'prop-sqft', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'prop-type', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Properties', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('properties-list', 'each', {
              'src': 'properties',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('prop-address', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                  _n('prop-price', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2', 'fg': 'blue-mid'}}),
                  _n('prop-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('prop-beds', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('prop-baths', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('prop-sqft', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('prop-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _logisticsApp => _doc(
        [
          _listCell('shipments', [{'name': 'key', 'ty': 'str'}, {'name': 'tracking', 'ty': 'str'}, {'name': 'origin', 'ty': 'str'}, {'name': 'destination', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'eta', 'ty': 'str'}], [
            {'key': 'sh1', 'tracking': 'TRK-7842', 'origin': 'Los Angeles, CA', 'destination': 'New York, NY', 'status': 'In Transit', 'eta': 'Mar 18'},
            {'key': 'sh2', 'tracking': 'TRK-9156', 'origin': 'Chicago, IL', 'destination': 'Miami, FL', 'status': 'Delivered', 'eta': 'Mar 15'},
            {'key': 'sh3', 'tracking': 'TRK-5621', 'origin': 'Seattle, WA', 'destination': 'Boston, MA', 'status': 'Pending', 'eta': 'Mar 20'},
            {'key': 'sh4', 'tracking': 'TRK-3387', 'origin': 'Dallas, TX', 'destination': 'Denver, CO', 'status': 'In Transit', 'eta': 'Mar 17'},
            {'key': 'sh5', 'tracking': 'TRK-1298', 'origin': 'Atlanta, GA', 'destination': 'Phoenix, AZ', 'status': 'Delayed', 'eta': 'Mar 22'},
          ]),
        ],
        [
          {'src': '.tracking', 'dst': 'ship-tracking', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.origin', 'dst': 'ship-origin', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.destination', 'dst': 'ship-dest', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'ship-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.eta', 'dst': 'ship-eta', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Shipments', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('shipments-list', 'each', {
              'src': 'shipments',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ship-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('ship-tracking', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('ship-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('ship-route', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('ship-origin', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('ship-dest', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('ship-eta', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _jobBoardApp => _doc(
        [
          _listCell('jobs', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'company', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'salary', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}], [
            {'key': 'j1', 'title': 'Senior Flutter Developer', 'company': 'TechCorp', 'location': 'Remote', 'salary': '120k-160k', 'type': 'Full-time'},
            {'key': 'j2', 'title': 'Product Designer', 'company': 'DesignStudio', 'location': 'New York, NY', 'salary': '90k-130k', 'type': 'Full-time'},
            {'key': 'j3', 'title': 'Backend Engineer', 'company': 'DataFlow', 'location': 'San Francisco, CA', 'salary': '140k-180k', 'type': 'Full-time'},
            {'key': 'j4', 'title': 'Marketing Manager', 'company': 'GrowthCo', 'location': 'Austin, TX', 'salary': '80k-110k', 'type': 'Contract'},
            {'key': 'j5', 'title': 'Data Scientist', 'company': 'AI Labs', 'location': 'Remote', 'salary': '130k-170k', 'type': 'Full-time'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'job-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.company', 'dst': 'job-company', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'job-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.salary', 'dst': 'job-salary', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'job-type', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Jobs', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('jobs-list', 'each', {
              'src': 'jobs',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('job-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('job-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('job-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('job-company', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('job-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('job-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('job-salary', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _eventsApp => _doc(
        [
          _listCell('events', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'venue', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}], [
            {'key': 'e1', 'name': 'Flutter Conference 2026', 'venue': 'Moscone Center, SF', 'date': 'Apr 15-17', 'time': '9:00 AM', 'price': '299', 'category': 'Tech'},
            {'key': 'e2', 'name': 'Jazz Night Live', 'venue': 'Blue Note, NYC', 'date': 'Mar 20', 'time': '8:00 PM', 'price': '45', 'category': 'Music'},
            {'key': 'e3', 'name': 'Startup Pitch Night', 'venue': 'WeWork, Austin', 'date': 'Mar 25', 'time': '6:30 PM', 'price': 'Free', 'category': 'Business'},
            {'key': 'e4', 'name': 'Art Gallery Opening', 'venue': 'MOMA, New York', 'date': 'Apr 1', 'time': '7:00 PM', 'price': '25', 'category': 'Art'},
            {'key': 'e5', 'name': 'Marathon 2026', 'venue': 'Golden Gate Park', 'date': 'May 10', 'time': '7:00 AM', 'price': '75', 'category': 'Sports'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'event-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.venue', 'dst': 'event-venue', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'event-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'event-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'event-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'event-cat', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Events', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('events-list', 'each', {
              'src': 'events',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('event-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('event-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('event-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('event-venue', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('event-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('event-date', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('event-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('event-price', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _surveyApp => _doc(
        [
          _listCell('surveys', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'author', 'ty': 'str'}, {'name': 'responses', 'ty': 'int'}, {'name': 'status', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}], [
            {'key': 'sv1', 'title': 'Customer Satisfaction Q1 2026', 'author': 'Sarah Chen', 'responses': 1247, 'status': 'Active', 'category': 'Research'},
            {'key': 'sv2', 'title': 'Employee Engagement Survey', 'author': 'HR Team', 'responses': 342, 'status': 'Active', 'category': 'HR'},
            {'key': 'sv3', 'title': 'Product Feedback: New Feature', 'author': 'Product Team', 'responses': 856, 'status': 'Closed', 'category': 'Product'},
            {'key': 'sv4', 'title': 'Market Research: Mobile Apps', 'author': 'Marketing', 'responses': 2103, 'status': 'Active', 'category': 'Marketing'},
            {'key': 'sv5', 'title': 'Website Usability Study', 'author': 'UX Team', 'responses': 567, 'status': 'Draft', 'category': 'UX'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'survey-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.author', 'dst': 'survey-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.responses', 'dst': 'survey-responses', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.status', 'dst': 'survey-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'survey-cat', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Surveys', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('surveys-list', 'each', {
              'src': 'surveys',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('survey-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('survey-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('survey-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('survey-author', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('survey-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('survey-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '-1'}}),
                      _n('survey-responses', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _healthApp => _doc(
        [
          _listCell('patients', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'age', 'ty': 'int'}, {'name': 'condition', 'ty': 'str'}, {'name': 'lastVisit', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'p1', 'name': 'John Smith', 'age': 45, 'condition': 'Hypertension', 'lastVisit': '2 weeks ago', 'status': 'Stable'},
            {'key': 'p2', 'name': 'Maria Garcia', 'age': 32, 'condition': 'Diabetes Type 2', 'lastVisit': '1 month ago', 'status': 'Monitoring'},
            {'key': 'p3', 'name': 'Robert Johnson', 'age': 67, 'condition': 'Post-surgery recovery', 'lastVisit': '3 days ago', 'status': 'Critical'},
            {'key': 'p4', 'name': 'Emily Chen', 'age': 28, 'condition': 'Prenatal care', 'lastVisit': '1 week ago', 'status': 'Stable'},
            {'key': 'p5', 'name': 'David Wilson', 'age': 55, 'condition': 'Cardiac rehab', 'lastVisit': '5 days ago', 'status': 'Improving'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'patient-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.age', 'dst': 'patient-age', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.condition', 'dst': 'patient-condition', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastVisit', 'dst': 'patient-visit', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'patient-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Patients', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('patients-list', 'each', {
              'src': 'patients',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('patient-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('patient-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('patient-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('patient-condition', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('patient-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('patient-age', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('patient-visit', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _nonprofitApp => _doc(
        [
          _listCell('causes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'organization', 'ty': 'str'}, {'name': 'raised', 'ty': 'str'}, {'name': 'goal', 'ty': 'str'}, {'name': 'donors', 'ty': 'int'}, {'name': 'category', 'ty': 'str'}], [
            {'key': 'c1', 'name': 'Clean Water Initiative', 'organization': 'Water.org', 'raised': '45,200', 'goal': '100,000', 'donors': 1245, 'category': 'Environment'},
            {'key': 'c2', 'name': 'Education for All', 'organization': 'UNICEF', 'raised': '78,500', 'goal': '150,000', 'donors': 2340, 'category': 'Education'},
            {'key': 'c3', 'name': 'Hunger Relief Fund', 'organization': 'World Food Programme', 'raised': '125,000', 'goal': '200,000', 'donors': 4521, 'category': 'Humanitarian'},
            {'key': 'c4', 'name': 'Animal Rescue', 'organization': 'ASPCA', 'raised': '32,100', 'goal': '50,000', 'donors': 876, 'category': 'Animals'},
            {'key': 'c5', 'name': 'Cancer Research', 'organization': 'American Cancer Society', 'raised': '210,000', 'goal': '500,000', 'donors': 8932, 'category': 'Health'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'cause-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.organization', 'dst': 'cause-org', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.raised', 'dst': 'cause-raised', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.goal', 'dst': 'cause-goal', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.donors', 'dst': 'cause-donors', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.category', 'dst': 'cause-cat', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Causes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('causes-list', 'each', {
              'src': 'causes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('cause-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('cause-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('cause-cat', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('cause-org', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('cause-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('cause-raised', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('cause-goal', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('cause-donors', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _governmentApp => _doc(
        [
          _listCell('services', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'department', 'ty': 'str'}, {'name': 'description', 'ty': 'str'}, {'name': 'waitTime', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'g1', 'name': 'Passport Renewal', 'department': 'State Department', 'description': 'Renew your passport online', 'waitTime': '2-3 weeks', 'status': 'Available'},
            {'key': 'g2', 'name': 'Property Tax Payment', 'department': 'Revenue Office', 'description': 'Pay your annual property taxes', 'waitTime': 'Instant', 'status': 'Available'},
            {'key': 'g3', 'name': 'Building Permit', 'department': 'Planning & Zoning', 'description': 'Apply for construction permits', 'waitTime': '4-6 weeks', 'status': 'Busy'},
            {'key': 'g4', 'name': 'Voter Registration', 'department': 'Elections Office', 'description': 'Register to vote or update info', 'waitTime': '1 week', 'status': 'Available'},
            {'key': 'g5', 'name': 'Business License', 'department': 'Commerce', 'description': 'Apply for a business license', 'waitTime': '3-4 weeks', 'status': 'Maintenance'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'service-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.department', 'dst': 'service-dept', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.description', 'dst': 'service-desc', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.waitTime', 'dst': 'service-wait', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'service-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Services', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('services-list', 'each', {
              'src': 'services',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('service-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('service-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('service-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('service-dept', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('service-desc', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '-1'}}),
                  _n('service-wait', 'text', {'content': '', 'style': {'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _manufacturingApp => _doc(
        [
          _listCell('orders', [{'name': 'key', 'ty': 'str'}, {'name': 'product', 'ty': 'str'}, {'name': 'quantity', 'ty': 'int'}, {'name': 'line', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'dueDate', 'ty': 'str'}], [
            {'key': 'm1', 'product': 'Widget A-100', 'quantity': 5000, 'line': 'Line 1', 'status': 'In Progress', 'dueDate': 'Mar 20'},
            {'key': 'm2', 'product': 'Gadget B-200', 'quantity': 3000, 'line': 'Line 2', 'status': 'Pending', 'dueDate': 'Mar 25'},
            {'key': 'm3', 'product': 'Component C-300', 'quantity': 10000, 'line': 'Line 3', 'status': 'Completed', 'dueDate': 'Mar 15'},
            {'key': 'm4', 'product': 'Assembly D-400', 'quantity': 2000, 'line': 'Line 1', 'status': 'In Progress', 'dueDate': 'Mar 22'},
            {'key': 'm5', 'product': 'Module E-500', 'quantity': 7500, 'line': 'Line 2', 'status': 'Quality Check', 'dueDate': 'Mar 18'},
          ]),
        ],
        [
          {'src': '.product', 'dst': 'order-product', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.quantity', 'dst': 'order-qty', 'fn': 'show-int', 'slot': 'text'},
          {'src': '.line', 'dst': 'order-line', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'order-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dueDate', 'dst': 'order-due', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Production', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('orders-list', 'each', {
              'src': 'orders',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('order-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('order-product', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('order-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('order-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('order-qty', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('order-line', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('order-due', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _constructionApp => _doc(
        [
          _listCell('projects', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'client', 'ty': 'str'}, {'name': 'budget', 'ty': 'str'}, {'name': 'progress', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'c1', 'name': 'Downtown Office Tower', 'client': 'Acme Corp', 'budget': '12.5M', 'progress': '65%', 'status': 'On Track'},
            {'key': 'c2', 'name': 'Residential Complex', 'client': 'Green Valley Homes', 'budget': '8.2M', 'progress': '40%', 'status': 'Delayed'},
            {'key': 'c3', 'name': 'Highway Bridge Repair', 'client': 'State DOT', 'budget': '4.8M', 'progress': '85%', 'status': 'On Track'},
            {'key': 'c4', 'name': 'Shopping Mall Renovation', 'client': 'Retail Group', 'budget': '6.1M', 'progress': '20%', 'status': 'Planning'},
            {'key': 'c5', 'name': 'School Construction', 'client': 'City Schools', 'budget': '15.0M', 'progress': '10%', 'status': 'Just Started'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'project-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.client', 'dst': 'project-client', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.budget', 'dst': 'project-budget', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.progress', 'dst': 'project-progress', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'project-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Projects', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('projects-list', 'each', {
              'src': 'projects',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('project-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('project-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('project-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('project-client', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('project-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('project-budget', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('project-progress', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _insuranceApp => _doc(
        [
          _listCell('policies', [{'name': 'key', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'policyholder', 'ty': 'str'}, {'name': 'premium', 'ty': 'str'}, {'name': 'coverage', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'i1', 'type': 'Auto Insurance', 'policyholder': 'John Smith', 'premium': '1,200/yr', 'coverage': '250K', 'status': 'Active'},
            {'key': 'i2', 'type': 'Home Insurance', 'policyholder': 'Maria Garcia', 'premium': '2,400/yr', 'coverage': '500K', 'status': 'Active'},
            {'key': 'i3', 'type': 'Life Insurance', 'policyholder': 'Robert Johnson', 'premium': '3,600/yr', 'coverage': '1M', 'status': 'Pending'},
            {'key': 'i4', 'type': 'Health Insurance', 'policyholder': 'Emily Chen', 'premium': '4,800/yr', 'coverage': '5M', 'status': 'Active'},
            {'key': 'i5', 'type': 'Business Insurance', 'policyholder': 'David Wilson', 'premium': '8,400/yr', 'coverage': '10M', 'status': 'Expired'},
          ]),
        ],
        [
          {'src': '.type', 'dst': 'policy-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.policyholder', 'dst': 'policy-holder', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.premium', 'dst': 'policy-premium', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.coverage', 'dst': 'policy-coverage', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'policy-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Policies', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('policies-list', 'each', {
              'src': 'policies',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('policy-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('policy-type', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('policy-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('policy-holder', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('policy-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('policy-premium', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('policy-coverage', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _legalApp => _doc(
        [
          _listCell('cases', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'client', 'ty': 'str'}, {'name': 'attorney', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'nextDate', 'ty': 'str'}], [
            {'key': 'l1', 'title': 'Smith v. Acme Corp', 'client': 'John Smith', 'attorney': 'Jane Doe', 'status': 'Active', 'nextDate': 'Mar 25'},
            {'key': 'l2', 'title': 'Estate Planning', 'client': 'Maria Garcia', 'attorney': 'Mike Chen', 'status': 'Pending', 'nextDate': 'Apr 1'},
            {'key': 'l3', 'title': 'Contract Dispute', 'client': 'Tech Startup Inc', 'attorney': 'Sarah Lee', 'status': 'Discovery', 'nextDate': 'Mar 30'},
            {'key': 'l4', 'title': 'Patent Filing', 'client': 'Innovation Labs', 'attorney': 'Tom Brown', 'status': 'Filing', 'nextDate': 'Apr 15'},
            {'key': 'l5', 'title': 'Real Estate Closing', 'client': 'Home Buyer LLC', 'attorney': 'Emily Wang', 'status': 'Closing', 'nextDate': 'Mar 20'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'case-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.client', 'dst': 'case-client', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.attorney', 'dst': 'case-attorney', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'case-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.nextDate', 'dst': 'case-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Cases', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('cases-list', 'each', {
              'src': 'cases',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('case-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('case-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('case-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('case-client', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('case-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('case-attorney', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('case-date', 'text', {'content': '', 'style': {'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _telecomApp => _doc(
        [
          _listCell('plans', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'data', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'features', 'ty': 'str'}, {'name': 'popular', 'ty': 'str'}], [
            {'key': 't1', 'name': 'Basic Plan', 'data': '5GB', 'price': '29/mo', 'features': 'Unlimited talk & text', 'popular': 'false'},
            {'key': 't2', 'name': 'Unlimited Starter', 'data': '15GB', 'price': '49/mo', 'features': 'Hotspot, SD streaming', 'popular': 'true'},
            {'key': 't3', 'name': 'Unlimited Plus', 'data': '50GB', 'price': '69/mo', 'features': 'HD streaming, 15GB hotspot', 'popular': 'false'},
            {'key': 't4', 'name': 'Unlimited Premium', 'data': 'Unlimited', 'price': '89/mo', 'features': '4K streaming, 30GB hotspot', 'popular': 'false'},
            {'key': 't5', 'name': 'Family Plan', 'data': '100GB shared', 'price': '149/mo', 'features': '4 lines, parental controls', 'popular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'plan-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.data', 'dst': 'plan-data', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'plan-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.features', 'dst': 'plan-features', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.popular', 'dst': 'plan-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Plans', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('plans-list', 'each', {
              'src': 'plans',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('plan-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('plan-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('plan-popular', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('plan-data', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
                  _n('plan-price', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                  _n('plan-features', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _energyApp => _doc(
        [
          _listCell('meters', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'usage', 'ty': 'str'}, {'name': 'cost', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'm1', 'name': 'Main Building', 'location': '123 Oak St', 'usage': '2,450 kWh', 'cost': '342', 'status': 'Normal'},
            {'key': 'm2', 'name': 'Warehouse A', 'location': '456 Pine Rd', 'usage': '1,820 kWh', 'cost': '254', 'status': 'High'},
            {'key': 'm3', 'name': 'Office Tower', 'location': '789 Elm Ave', 'usage': '3,100 kWh', 'cost': '434', 'status': 'Normal'},
            {'key': 'm4', 'name': 'Data Center', 'location': '321 Maple Dr', 'usage': '8,500 kWh', 'cost': '1,190', 'status': 'Critical'},
            {'key': 'm5', 'name': 'Retail Store', 'location': '654 Cedar Ln', 'usage': '980 kWh', 'cost': '137', 'status': 'Low'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'meter-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'meter-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.usage', 'dst': 'meter-usage', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cost', 'dst': 'meter-cost', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'meter-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Energy', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('meters-list', 'each', {
              'src': 'meters',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('meter-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('meter-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('meter-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('meter-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('meter-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('meter-usage', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('meter-cost', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _agricultureApp => _doc(
        [
          _listCell('crops', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'field', 'ty': 'str'}, {'name': 'area', 'ty': 'str'}, {'name': 'planted', 'ty': 'str'}, {'name': 'harvest', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'c1', 'name': 'Corn', 'field': 'North Field', 'area': '45 acres', 'planted': 'Apr 15', 'harvest': 'Sep 20', 'status': 'Growing'},
            {'key': 'c2', 'name': 'Soybeans', 'field': 'South Field', 'area': '30 acres', 'planted': 'May 1', 'harvest': 'Oct 15', 'status': 'Growing'},
            {'key': 'c3', 'name': 'Wheat', 'field': 'East Field', 'area': '60 acres', 'planted': 'Mar 10', 'harvest': 'Aug 1', 'status': 'Ready'},
            {'key': 'c4', 'name': 'Tomatoes', 'field': 'Greenhouse', 'area': '2 acres', 'planted': 'Feb 1', 'harvest': 'Jul 15', 'status': 'Harvesting'},
            {'key': 'c5', 'name': 'Lettuce', 'field': 'West Garden', 'area': '5 acres', 'planted': 'Mar 20', 'harvest': 'Jun 10', 'status': 'Planted'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'crop-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.field', 'dst': 'crop-field', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.area', 'dst': 'crop-area', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.planted', 'dst': 'crop-planted', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.harvest', 'dst': 'crop-harvest', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'crop-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Crops', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('crops-list', 'each', {
              'src': 'crops',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('crop-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('crop-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('crop-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('crop-field', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('crop-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('crop-area', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('crop-planted', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('crop-harvest', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _miningApp => _doc(
        [
          _listCell('sites', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'resource', 'ty': 'str'}, {'name': 'output', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 's1', 'name': 'Alpha Mine', 'location': 'Nevada, USA', 'resource': 'Gold', 'output': '2,400 oz/mo', 'status': 'Active'},
            {'key': 's2', 'name': 'Beta Quarry', 'location': 'Peru', 'resource': 'Copper', 'output': '15,000 tons/mo', 'status': 'Active'},
            {'key': 's3', 'name': 'Gamma Pit', 'location': 'Australia', 'resource': 'Iron Ore', 'output': '50,000 tons/mo', 'status': 'Maintenance'},
            {'key': 's4', 'name': 'Delta Shaft', 'location': 'South Africa', 'resource': 'Diamonds', 'output': '500 carats/mo', 'status': 'Active'},
            {'key': 's5', 'name': 'Epsilon Site', 'location': 'Canada', 'resource': 'Nickel', 'output': '8,000 tons/mo', 'status': 'Exploration'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'site-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'site-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.resource', 'dst': 'site-resource', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.output', 'dst': 'site-output', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'site-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Mining Sites', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sites-list', 'each', {
              'src': 'sites',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('site-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('site-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('site-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('site-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('site-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('site-resource', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('site-output', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _wasteApp => _doc(
        [
          _listCell('pickups', [{'name': 'key', 'ty': 'str'}, {'name': 'address', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'scheduled', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'weight', 'ty': 'str'}], [
            {'key': 'w1', 'address': '123 Oak Street', 'type': 'Recycling', 'scheduled': 'Tomorrow 8AM', 'status': 'Pending', 'weight': '45 lbs'},
            {'key': 'w2', 'address': '456 Pine Avenue', 'type': 'General', 'scheduled': 'Today 2PM', 'status': 'In Progress', 'weight': '120 lbs'},
            {'key': 'w3', 'address': '789 Elm Boulevard', 'type': 'Organic', 'scheduled': 'Wed 9AM', 'status': 'Completed', 'weight': '30 lbs'},
            {'key': 'w4', 'address': '321 Maple Drive', 'type': 'Hazardous', 'scheduled': 'Thu 10AM', 'status': 'Pending', 'weight': '15 lbs'},
            {'key': 'w5', 'address': '654 Cedar Lane', 'type': 'Recycling', 'scheduled': 'Fri 7AM', 'status': 'Scheduled', 'weight': '60 lbs'},
          ]),
        ],
        [
          {'src': '.address', 'dst': 'pickup-address', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'pickup-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.scheduled', 'dst': 'pickup-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'pickup-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.weight', 'dst': 'pickup-weight', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pickups', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pickups-list', 'each', {
              'src': 'pickups',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pickup-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pickup-address', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pickup-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('pickup-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('pickup-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pickup-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('pickup-weight', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _waterApp => _doc(
        [
          _listCell('accounts', [{'name': 'key', 'ty': 'str'}, {'name': 'customer', 'ty': 'str'}, {'name': 'address', 'ty': 'str'}, {'name': 'usage', 'ty': 'str'}, {'name': 'balance', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'wa1', 'customer': 'Alice Johnson', 'address': '123 River Rd', 'usage': '4,200 gal', 'balance': '67.50', 'status': 'Current'},
            {'key': 'wa2', 'customer': 'Bob Smith', 'address': '456 Lake St', 'usage': '3,100 gal', 'balance': '48.20', 'status': 'Current'},
            {'key': 'wa3', 'customer': 'Carol Davis', 'address': '789 Pond Ave', 'usage': '8,500 gal', 'balance': '124.80', 'status': 'Overdue'},
            {'key': 'wa4', 'customer': 'David Wilson', 'address': '321 Stream Dr', 'usage': '2,800 gal', 'balance': '41.30', 'status': 'Current'},
            {'key': 'wa5', 'customer': 'Eve Martinez', 'address': '654 Creek Ln', 'usage': '5,600 gal', 'balance': '82.10', 'status': 'Pending'},
          ]),
        ],
        [
          {'src': '.customer', 'dst': 'account-customer', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.address', 'dst': 'account-address', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.usage', 'dst': 'account-usage', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.balance', 'dst': 'account-balance', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'account-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Water Accounts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('accounts-list', 'each', {
              'src': 'accounts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('account-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('account-customer', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('account-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('account-address', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('account-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('account-usage', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('account-balance', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _oilGasApp => _doc(
        [
          _listCell('wells', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'field', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'production', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'og1', 'name': 'Eagle Ford 12-A', 'field': 'Eagle Ford Shale', 'type': 'Oil', 'production': '1,200 bbl/day', 'status': 'Producing'},
            {'key': 'og2', 'name': 'Permian Basin 7', 'field': 'Permian Basin', 'type': 'Gas', 'production': '8,500 Mcf/day', 'status': 'Producing'},
            {'key': 'og3', 'name': 'Bakken 23-C', 'field': 'Bakken Formation', 'type': 'Oil', 'production': '850 bbl/day', 'status': 'Injection'},
            {'key': 'og4', 'name': 'Haynesville 15', 'field': 'Haynesville Shale', 'type': 'Gas', 'production': '12,000 Mcf/day', 'status': 'Producing'},
            {'key': 'og5', 'name': 'DJ Basin 9-B', 'field': 'Denver-Julesburg', 'type': 'Oil', 'production': '0 bbl/day', 'status': 'Shut In'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'well-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.field', 'dst': 'well-field', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'well-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.production', 'dst': 'well-production', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'well-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Wells', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('wells-list', 'each', {
              'src': 'wells',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('well-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('well-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('well-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('well-field', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('well-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('well-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('well-production', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pharmaApp => _doc(
        [
          _listCell('drugs', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'stock', 'ty': 'str'}, {'name': 'expiry', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'p1', 'name': 'Amoxicillin 500mg', 'category': 'Antibiotic', 'stock': '2,400 units', 'expiry': 'Dec 2025', 'status': 'In Stock'},
            {'key': 'p2', 'name': 'Lisinopril 10mg', 'category': 'ACE Inhibitor', 'stock': '1,800 units', 'expiry': 'Mar 2026', 'status': 'In Stock'},
            {'key': 'p3', 'name': 'Metformin 850mg', 'category': 'Antidiabetic', 'stock': '150 units', 'expiry': 'Aug 2025', 'status': 'Low Stock'},
            {'key': 'p4', 'name': 'Atorvastatin 20mg', 'category': 'Statin', 'stock': '3,200 units', 'expiry': 'Jun 2026', 'status': 'In Stock'},
            {'key': 'p5', 'name': 'Omeprazole 20mg', 'category': 'PPI', 'stock': '0 units', 'expiry': 'Jan 2025', 'status': 'Out of Stock'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'drug-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'drug-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.stock', 'dst': 'drug-stock', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.expiry', 'dst': 'drug-expiry', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'drug-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Inventory', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('drugs-list', 'each', {
              'src': 'drugs',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('drug-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('drug-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('drug-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('drug-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('drug-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('drug-stock', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('drug-expiry', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _automotiveApp => _doc(
        [
          _listCell('vehicles', [{'name': 'key', 'ty': 'str'}, {'name': 'model', 'ty': 'str'}, {'name': 'year', 'ty': 'str'}, {'name': 'color', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'v1', 'model': 'Tesla Model 3', 'year': '2024', 'color': 'Pearl White', 'price': '42,990', 'status': 'Available'},
            {'key': 'v2', 'model': 'Ford F-150', 'year': '2023', 'color': 'Race Red', 'price': '55,000', 'status': 'Sold'},
            {'key': 'v3', 'model': 'BMW X5', 'year': '2024', 'color': 'Alpine White', 'price': '68,500', 'status': 'Available'},
            {'key': 'v4', 'model': 'Toyota Camry', 'year': '2023', 'color': 'Midnight Black', 'price': '32,000', 'status': 'Pending'},
            {'key': 'v5', 'model': 'Honda Civic', 'year': '2024', 'color': 'Lunar Silver', 'price': '28,500', 'status': 'Available'},
          ]),
        ],
        [
          {'src': '.model', 'dst': 'vehicle-model', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.year', 'dst': 'vehicle-year', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.color', 'dst': 'vehicle-color', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'vehicle-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'vehicle-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Inventory', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('vehicles-list', 'each', {
              'src': 'vehicles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('vehicle-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('vehicle-model', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('vehicle-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('vehicle-year', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('vehicle-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('vehicle-color', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('vehicle-price', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _maritimeApp => _doc(
        [
          _listCell('vessels', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'destination', 'ty': 'str'}, {'name': 'eta', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'm1', 'name': 'Pacific Voyager', 'type': 'Container Ship', 'destination': 'Shanghai', 'eta': 'Mar 25', 'status': 'En Route'},
            {'key': 'm2', 'name': 'Atlantic Titan', 'type': 'Bulk Carrier', 'destination': 'Rotterdam', 'eta': 'Apr 2', 'status': 'Loading'},
            {'key': 'm3', 'name': 'Arctic Runner', 'type': 'Tanker', 'destination': 'Houston', 'eta': 'Mar 30', 'status': 'En Route'},
            {'key': 'm4', 'name': 'Indian Star', 'type': 'Container Ship', 'destination': 'Singapore', 'eta': 'Apr 10', 'status': 'Departed'},
            {'key': 'm5', 'name': 'Mediterranean Sun', 'type': 'Ro-Ro', 'destination': 'Barcelona', 'eta': 'Mar 28', 'status': 'Docking'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'vessel-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'vessel-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.destination', 'dst': 'vessel-destination', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.eta', 'dst': 'vessel-eta', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'vessel-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Vessels', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('vessels-list', 'each', {
              'src': 'vessels',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('vessel-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('vessel-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('vessel-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('vessel-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('vessel-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('vessel-destination', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('vessel-eta', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _railwayApp => _doc(
        [
          _listCell('trains', [{'name': 'key', 'ty': 'str'}, {'name': 'number', 'ty': 'str'}, {'name': 'route', 'ty': 'str'}, {'name': 'departure', 'ty': 'str'}, {'name': 'arrival', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'r1', 'number': 'NE-1234', 'route': 'Boston - NYC', 'departure': '08:00', 'arrival': '12:15', 'status': 'On Time'},
            {'key': 'r2', 'number': 'SW-5678', 'route': 'Chicago - Denver', 'departure': '10:30', 'arrival': '22:45', 'status': 'Delayed'},
            {'key': 'r3', 'number': 'AC-9012', 'route': 'LA - San Francisco', 'departure': '14:00', 'arrival': '23:30', 'status': 'On Time'},
            {'key': 'r4', 'number': 'TX-3456', 'route': 'Dallas - Houston', 'departure': '07:15', 'arrival': '10:45', 'status': 'Boarding'},
            {'key': 'r5', 'number': 'FL-7890', 'route': 'Miami - Orlando', 'departure': '16:00', 'arrival': '19:30', 'status': 'Cancelled'},
          ]),
        ],
        [
          {'src': '.number', 'dst': 'train-number', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.route', 'dst': 'train-route', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.departure', 'dst': 'train-departure', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.arrival', 'dst': 'train-arrival', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'train-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Trains', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('trains-list', 'each', {
              'src': 'trains',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('train-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('train-number', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('train-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('train-route', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('train-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('train-departure', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('train-arrival', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _aviationApp => _doc(
        [
          _listCell('flights', [{'name': 'key', 'ty': 'str'}, {'name': 'flight', 'ty': 'str'}, {'name': 'origin', 'ty': 'str'}, {'name': 'destination', 'ty': 'str'}, {'name': 'departure', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'a1', 'flight': 'AA-1234', 'origin': 'JFK', 'destination': 'LAX', 'departure': '08:30', 'status': 'On Time'},
            {'key': 'a2', 'flight': 'UA-5678', 'origin': 'ORD', 'destination': 'SFO', 'departure': '10:15', 'status': 'Boarding'},
            {'key': 'a3', 'flight': 'DL-9012', 'origin': 'ATL', 'destination': 'MIA', 'departure': '12:45', 'status': 'Delayed'},
            {'key': 'a4', 'flight': 'SW-3456', 'origin': 'DEN', 'destination': 'SEA', 'departure': '14:00', 'status': 'On Time'},
            {'key': 'a5', 'flight': 'JB-7890', 'origin': 'BOS', 'destination': 'DCA', 'departure': '16:30', 'status': 'Cancelled'},
          ]),
        ],
        [
          {'src': '.flight', 'dst': 'flight-number', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.origin', 'dst': 'flight-origin', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.destination', 'dst': 'flight-destination', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.departure', 'dst': 'flight-departure', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'flight-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Flights', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('flights-list', 'each', {
              'src': 'flights',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('flight-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('flight-number', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('flight-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('flight-route', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('flight-origin', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('flight-destination', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('flight-departure', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _spaceApp => _doc(
        [
          _listCell('missions', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'vehicle', 'ty': 'str'}, {'name': 'destination', 'ty': 'str'}, {'name': 'launchDate', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 's1', 'name': 'Artemis III', 'vehicle': 'SLS Block 1', 'destination': 'Lunar South Pole', 'launchDate': 'Sep 2026', 'status': 'Planned'},
            {'key': 's2', 'name': 'Starlink Group 6-1', 'vehicle': 'Falcon 9', 'destination': 'LEO', 'launchDate': 'Mar 15', 'status': 'Launched'},
            {'key': 's3', 'name': 'Europa Clipper', 'vehicle': 'Falcon Heavy', 'destination': 'Jupiter Orbit', 'launchDate': 'Oct 2024', 'status': 'In Transit'},
            {'key': 's4', 'name': 'Crew-10', 'vehicle': 'Falcon 9', 'destination': 'ISS', 'launchDate': 'Jun 2025', 'status': 'Scheduled'},
            {'key': 's5', 'name': 'Psyche', 'vehicle': 'Falcon Heavy', 'destination': 'Asteroid Belt', 'launchDate': 'Oct 2023', 'status': 'Complete'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'mission-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.vehicle', 'dst': 'mission-vehicle', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.destination', 'dst': 'mission-destination', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.launchDate', 'dst': 'mission-launch', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'mission-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Missions', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('missions-list', 'each', {
              'src': 'missions',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('mission-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('mission-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('mission-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('mission-vehicle', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('mission-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('mission-destination', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('mission-launch', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _defenseApp => _doc(
        [
          _listCell('assets', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'readiness', 'ty': 'str'}], [
            {'key': 'd1', 'name': 'F-35A Lightning II', 'type': 'Fighter Jet', 'location': 'Ed AFB', 'status': 'Active', 'readiness': '95%'},
            {'key': 'd2', 'name': 'M1A2 Abrams', 'type': 'Main Battle Tank', 'location': 'Ft Hood', 'status': 'Active', 'readiness': '88%'},
            {'key': 'd3', 'name': 'USS Gerald R. Ford', 'type': 'Aircraft Carrier', 'location': 'Norfolk', 'status': 'Deployed', 'readiness': '100%'},
            {'key': 'd4', 'name': 'Patriot Battery', 'type': 'Air Defense', 'location': 'Ramstein', 'status': 'Standby', 'readiness': '92%'},
            {'key': 'd5', 'name': 'Virginia-class SSN', 'type': 'Attack Submarine', 'location': 'Pearl Harbor', 'status': 'Maintenance', 'readiness': '65%'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'asset-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'asset-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'asset-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'asset-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.readiness', 'dst': 'asset-readiness', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Assets', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('assets-list', 'each', {
              'src': 'assets',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('asset-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('asset-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('asset-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('asset-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('asset-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('asset-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('asset-readiness', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _cyberApp => _doc(
        [
          _listCell('alerts', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'source', 'ty': 'str'}, {'name': 'severity', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'c1', 'title': 'Suspicious Login Attempt', 'source': '192.168.1.45', 'severity': 'High', 'time': '10:23 AM', 'status': 'Open'},
            {'key': 'c2', 'title': 'Malware Detected', 'source': 'Workstation-12', 'severity': 'Critical', 'time': '09:15 AM', 'status': 'Investigating'},
            {'key': 'c3', 'title': 'DDoS Attack', 'source': 'External', 'severity': 'Critical', 'time': '08:00 AM', 'status': 'Mitigated'},
            {'key': 'c4', 'title': 'Phishing Email', 'source': 'email gateway', 'severity': 'Medium', 'time': '11:45 AM', 'status': 'Resolved'},
            {'key': 'c5', 'title': 'Unauthorized Access', 'source': 'API Gateway', 'severity': 'High', 'time': '07:30 AM', 'status': 'Open'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'alert-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.source', 'dst': 'alert-source', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.severity', 'dst': 'alert-severity', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'alert-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'alert-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Alerts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('alerts-list', 'each', {
              'src': 'alerts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('alert-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('alert-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('alert-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('alert-source', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('alert-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('alert-severity', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('alert-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _aiApp => _doc(
        [
          _listCell('models', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'accuracy', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'lastTrained', 'ty': 'str'}], [
            {'key': 'ai1', 'name': 'GPT-4 Turbo', 'type': 'LLM', 'accuracy': '94.2%', 'status': 'Production', 'lastTrained': 'Mar 2024'},
            {'key': 'ai2', 'name': 'ResNet-50', 'type': 'Computer Vision', 'accuracy': '96.8%', 'status': 'Training', 'lastTrained': 'Feb 2024'},
            {'key': 'ai3', 'name': 'Whisper v3', 'type': 'Speech Recognition', 'accuracy': '98.1%', 'status': 'Production', 'lastTrained': 'Jan 2024'},
            {'key': 'ai4', 'name': 'BERT Base', 'type': 'NLP', 'accuracy': '92.5%', 'status': 'Archived', 'lastTrained': 'Dec 2023'},
            {'key': 'ai5', 'name': 'YOLO v8', 'type': 'Object Detection', 'accuracy': '95.3%', 'status': 'Production', 'lastTrained': 'Mar 2024'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'model-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'model-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.accuracy', 'dst': 'model-accuracy', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'model-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastTrained', 'dst': 'model-trained', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Models', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('models-list', 'each', {
              'src': 'models',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('model-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('model-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('model-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('model-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('model-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('model-accuracy', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('model-trained', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _iotApp => _doc(
        [
          _listCell('devices', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'value', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'i1', 'name': 'Living Room Temp', 'type': 'Sensor', 'location': 'Home', 'value': '72F', 'status': 'Online'},
            {'key': 'i2', 'name': 'Smart Thermostat', 'type': 'Controller', 'location': 'Hallway', 'value': 'Auto', 'status': 'Online'},
            {'key': 'i3', 'name': 'Front Door Lock', 'type': 'Actuator', 'location': 'Entrance', 'value': 'Locked', 'status': 'Online'},
            {'key': 'i4', 'name': 'Garage Camera', 'type': 'Camera', 'location': 'Garage', 'value': 'Recording', 'status': 'Offline'},
            {'key': 'i5', 'name': 'Motion Detector', 'type': 'Sensor', 'location': 'Backyard', 'value': 'Clear', 'status': 'Online'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'device-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'device-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'device-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.value', 'dst': 'device-value', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'device-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Devices', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('devices-list', 'each', {
              'src': 'devices',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('device-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('device-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('device-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('device-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('device-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('device-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('device-value', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _biotechApp => _doc(
        [
          _listCell('samples', [{'name': 'key', 'ty': 'str'}, {'name': 'id', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'patient', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'result', 'ty': 'str'}], [
            {'key': 'b1', 'id': 'DNA-2024-001', 'type': 'Whole Genome', 'patient': 'P-4521', 'status': 'Processing', 'result': 'Pending'},
            {'key': 'b2', 'id': 'RNA-2024-015', 'type': 'Transcriptome', 'patient': 'P-3892', 'status': 'Complete', 'result': 'Normal'},
            {'key': 'b3', 'id': 'PRO-2024-007', 'type': 'Proteomics', 'patient': 'P-5103', 'status': 'Complete', 'result': 'Anomaly'},
            {'key': 'b4', 'id': 'MET-2024-022', 'type': 'Metabolomics', 'patient': 'P-2847', 'status': 'Queued', 'result': 'Pending'},
            {'key': 'b5', 'id': 'CELL-2024-011', 'type': 'Cell Culture', 'patient': 'P-6291', 'status': 'Processing', 'result': 'Pending'},
          ]),
        ],
        [
          {'src': '.id', 'dst': 'sample-id', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'sample-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.patient', 'dst': 'sample-patient', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'sample-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.result', 'dst': 'sample-result', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Samples', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('samples-list', 'each', {
              'src': 'samples',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('sample-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('sample-id', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('sample-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('sample-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('sample-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('sample-patient', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('sample-result', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _arvrApp => _doc(
        [
          _listCell('experiences', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'platform', 'ty': 'str'}, {'name': 'users', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'v1', 'name': 'Virtual Showroom', 'type': 'VR', 'platform': 'Quest 3', 'users': '1,240', 'status': 'Active'},
            {'key': 'v2', 'name': 'AR Product Preview', 'type': 'AR', 'platform': 'iOS ARKit', 'users': '3,500', 'status': 'Active'},
            {'key': 'v3', 'name': 'Training Simulation', 'type': 'VR', 'platform': 'HTC Vive', 'users': '890', 'status': 'Beta'},
            {'key': 'v4', 'name': 'Virtual Tour', 'type': 'VR', 'platform': 'WebXR', 'users': '2,100', 'status': 'Active'},
            {'key': 'v5', 'name': 'AR Navigation', 'type': 'AR', 'platform': 'Android ARCore', 'users': '5,200', 'status': 'Development'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'exp-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'exp-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.platform', 'dst': 'exp-platform', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.users', 'dst': 'exp-users', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'exp-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Experiences', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('experiences-list', 'each', {
              'src': 'experiences',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('exp-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('exp-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('exp-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('exp-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('exp-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('exp-platform', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('exp-users', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _hotelApp => _doc(
        [
          _listCell('rooms', [{'name': 'key', 'ty': 'str'}, {'name': 'number', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'guest', 'ty': 'str'}, {'name': 'checkIn', 'ty': 'str'}, {'name': 'checkOut', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'h1', 'number': '101', 'type': 'Standard', 'guest': 'John Smith', 'checkIn': 'Mar 20', 'checkOut': 'Mar 23', 'status': 'Occupied'},
            {'key': 'h2', 'number': '205', 'type': 'Deluxe', 'guest': 'Maria Garcia', 'checkIn': 'Mar 18', 'checkOut': 'Mar 22', 'status': 'Occupied'},
            {'key': 'h3', 'number': '310', 'type': 'Suite', 'guest': 'Robert Johnson', 'checkIn': 'Mar 21', 'checkOut': 'Mar 25', 'status': 'Reserved'},
            {'key': 'h4', 'number': '102', 'type': 'Standard', 'guest': '', 'checkIn': '', 'checkOut': '', 'status': 'Available'},
            {'key': 'h5', 'number': '208', 'type': 'Deluxe', 'guest': 'Emily Chen', 'checkIn': 'Mar 19', 'checkOut': 'Mar 24', 'status': 'Occupied'},
          ]),
        ],
        [
          {'src': '.number', 'dst': 'room-number', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'room-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.guest', 'dst': 'room-guest', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.checkIn', 'dst': 'room-checkin', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.checkOut', 'dst': 'room-checkout', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'room-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Rooms', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('rooms-list', 'each', {
              'src': 'rooms',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('room-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('room-number', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('room-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('room-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('room-guest', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('room-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('room-checkin', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('room-checkout', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _marketplaceApp => _doc(
        [
          _listCell('vendors', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'rating', 'ty': 'str'}, {'name': 'products', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'm1', 'name': 'Acme Corp', 'category': 'Electronics', 'rating': '4.8', 'products': '1,240', 'status': 'Active'},
            {'key': 'm2', 'name': 'Global Goods', 'category': 'Clothing', 'rating': '4.6', 'products': '890', 'status': 'Active'},
            {'key': 'm3', 'name': 'Tech Solutions', 'category': 'Software', 'rating': '4.9', 'products': '156', 'status': 'Pending'},
            {'key': 'm4', 'name': 'Home Essentials', 'category': 'Home', 'rating': '4.5', 'products': '2,100', 'status': 'Active'},
            {'key': 'm5', 'name': 'Sports World', 'category': 'Sports', 'rating': '4.7', 'products': '678', 'status': 'Suspended'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'vendor-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'vendor-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.rating', 'dst': 'vendor-rating', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.products', 'dst': 'vendor-products', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'vendor-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Vendors', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('vendors-list', 'each', {
              'src': 'vendors',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('vendor-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('vendor-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('vendor-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('vendor-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('vendor-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('vendor-rating', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('vendor-products', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _datingApp => _doc(
        [
          _listCell('profiles', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'age', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'match', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'd1', 'name': 'Emma Wilson', 'age': '28', 'location': 'San Francisco', 'match': '92%', 'status': 'New Match'},
            {'key': 'd2', 'name': 'James Chen', 'age': '32', 'location': 'New York', 'match': '88%', 'status': 'Message'},
            {'key': 'd3', 'name': 'Sofia Rodriguez', 'age': '26', 'location': 'Los Angeles', 'match': '95%', 'status': 'New Match'},
            {'key': 'd4', 'name': 'Michael Brown', 'age': '30', 'location': 'Chicago', 'match': '85%', 'status': 'Viewed'},
            {'key': 'd5', 'name': 'Isabella Martinez', 'age': '29', 'location': 'Miami', 'match': '91%', 'status': 'Liked'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'profile-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.age', 'dst': 'profile-age', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'profile-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.match', 'dst': 'profile-match', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'profile-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Matches', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('profiles-list', 'each', {
              'src': 'profiles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('profile-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('profile-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('profile-match', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('profile-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('profile-age', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('profile-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                  _n('profile-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _videoEditorApp => _doc(
        [
          _listCell('projects', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'resolution', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'progress', 'ty': 'str'}], [
            {'key': 'v1', 'title': 'Product Launch Video', 'duration': '3:45', 'resolution': '4K', 'status': 'Editing', 'progress': '65%'},
            {'key': 'v2', 'title': 'Team Interview Series', 'duration': '12:30', 'resolution': '1080p', 'status': 'Review', 'progress': '90%'},
            {'key': 'v3', 'title': 'Tutorial: Getting Started', 'duration': '8:15', 'resolution': '1080p', 'status': 'Rendering', 'progress': '45%'},
            {'key': 'v4', 'title': 'Customer Testimonial', 'duration': '2:20', 'resolution': '4K', 'status': 'Complete', 'progress': '100%'},
            {'key': 'v5', 'title': 'Social Media Clips', 'duration': '0:30', 'resolution': '720p', 'status': 'Draft', 'progress': '20%'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'project-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'project-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.resolution', 'dst': 'project-resolution', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'project-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.progress', 'dst': 'project-progress', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Projects', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('projects-list', 'each', {
              'src': 'projects',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('project-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('project-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('project-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('project-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('project-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('project-resolution', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('project-progress', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _photoEditorApp => _doc(
        [
          _listCell('photos', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'resolution', 'ty': 'str'}, {'name': 'filter', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'edited', 'ty': 'str'}], [
            {'key': 'p1', 'title': 'Beach Sunset', 'resolution': '4K', 'filter': 'Vivid', 'status': 'Edited', 'edited': 'Yes'},
            {'key': 'p2', 'title': 'Mountain View', 'resolution': '1080p', 'filter': 'Warm', 'status': 'Processing', 'edited': 'No'},
            {'key': 'p3', 'title': 'City Lights', 'resolution': '4K', 'filter': 'Cool', 'status': 'Edited', 'edited': 'Yes'},
            {'key': 'p4', 'title': 'Forest Path', 'resolution': '720p', 'filter': 'Natural', 'status': 'Pending', 'edited': 'No'},
            {'key': 'p5', 'title': 'Ocean Waves', 'resolution': '1080p', 'filter': 'Vivid', 'status': 'Edited', 'edited': 'Yes'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'photo-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.resolution', 'dst': 'photo-resolution', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filter', 'dst': 'photo-filter', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'photo-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.edited', 'dst': 'photo-edited', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Photos', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('photos-list', 'each', {
              'src': 'photos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('photo-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('photo-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('photo-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('photo-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('photo-resolution', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('photo-filter', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('photo-edited', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _musicProductionApp => _doc(
        [
          _listCell('tracks', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'artist', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'bpm', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 't1', 'title': 'Midnight Dreams', 'artist': 'Luna Nova', 'duration': '3:45', 'bpm': '128', 'status': 'Mixing'},
            {'key': 't2', 'title': 'Electric Sunrise', 'artist': 'The Voltage', 'duration': '4:12', 'bpm': '140', 'status': 'Mastering'},
            {'key': 't3', 'title': 'Ocean Breeze', 'artist': 'Coastal', 'duration': '3:28', 'bpm': '110', 'status': 'Recording'},
            {'key': 't4', 'title': 'Urban Jungle', 'artist': 'Metro Beats', 'duration': '5:01', 'bpm': '95', 'status': 'Arranging'},
            {'key': 't5', 'title': 'Starlight Serenade', 'artist': 'Cosmic Duo', 'duration': '4:33', 'bpm': '120', 'status': 'Complete'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'track-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.artist', 'dst': 'track-artist', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'track-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.bpm', 'dst': 'track-bpm', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'track-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Studio', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tracks-list', 'each', {
              'src': 'tracks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('track-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('track-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('track-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('track-artist', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('track-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('track-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('track-bpm', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _deliveryApp => _doc(
        [
          _listCell('orders', [{'name': 'key', 'ty': 'str'}, {'name': 'restaurant', 'ty': 'str'}, {'name': 'items', 'ty': 'str'}, {'name': 'total', 'ty': 'str'}, {'name': 'eta', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'f1', 'restaurant': 'Pizza Palace', 'items': '2 items', 'total': '24.50', 'eta': '25 min', 'status': 'Preparing'},
            {'key': 'f2', 'restaurant': 'Burger Barn', 'items': '1 item', 'total': '12.99', 'eta': '18 min', 'status': 'On the way'},
            {'key': 'f3', 'restaurant': 'Sushi Spot', 'items': '3 items', 'total': '42.00', 'eta': '35 min', 'status': 'Preparing'},
            {'key': 'f4', 'restaurant': 'Taco Town', 'items': '2 items', 'total': '18.75', 'eta': '12 min', 'status': 'Delivered'},
            {'key': 'f5', 'restaurant': 'Pasta Place', 'items': '1 item', 'total': '16.50', 'eta': '22 min', 'status': 'On the way'},
          ]),
        ],
        [
          {'src': '.restaurant', 'dst': 'order-restaurant', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.items', 'dst': 'order-items', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.total', 'dst': 'order-total', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.eta', 'dst': 'order-eta', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'order-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Orders', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('orders-list', 'each', {
              'src': 'orders',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('order-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('order-restaurant', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('order-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('order-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('order-items', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('order-total', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                      _n('order-eta', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _groceryApp => _doc(
        [
          _listCell('items', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'quantity', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'checked', 'ty': 'str'}], [
            {'key': 'g1', 'name': 'Organic Milk', 'category': 'Dairy', 'quantity': '2 gallons', 'price': '8.98', 'checked': 'false'},
            {'key': 'g2', 'name': 'Sourdough Bread', 'category': 'Bakery', 'quantity': '1 loaf', 'price': '5.49', 'checked': 'false'},
            {'key': 'g3', 'name': 'Free-Range Eggs', 'category': 'Dairy', 'quantity': '1 dozen', 'price': '6.99', 'checked': 'true'},
            {'key': 'g4', 'name': 'Avocados', 'category': 'Produce', 'quantity': '4 count', 'price': '5.96', 'checked': 'true'},
            {'key': 'g5', 'name': 'Chicken Breast', 'category': 'Meat', 'quantity': '2 lbs', 'price': '11.98', 'checked': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'item-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'item-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.quantity', 'dst': 'item-quantity', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'item-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.checked', 'dst': 'item-checked', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Shopping List', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('items-list', 'each', {
              'src': 'items',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('item-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('item-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('item-checked', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('item-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('item-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('item-quantity', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('item-price', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _meditationApp => _doc(
        [
          _listCell('sessions', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'difficulty', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}], [
            {'key': 'm1', 'title': 'Morning Mindfulness', 'duration': '10 min', 'type': 'Guided', 'difficulty': 'Beginner', 'completed': 'true'},
            {'key': 'm2', 'title': 'Deep Breathing', 'duration': '5 min', 'type': 'Breathwork', 'difficulty': 'Beginner', 'completed': 'true'},
            {'key': 'm3', 'title': 'Body Scan', 'duration': '20 min', 'type': 'Progressive', 'difficulty': 'Intermediate', 'completed': 'false'},
            {'key': 'm4', 'title': 'Loving Kindness', 'duration': '15 min', 'type': 'Guided', 'difficulty': 'Intermediate', 'completed': 'false'},
            {'key': 'm5', 'title': 'Sleep Stories', 'duration': '30 min', 'type': 'Story', 'difficulty': 'All Levels', 'completed': 'true'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'session-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'session-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'session-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.difficulty', 'dst': 'session-level', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'session-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Meditate', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sessions-list', 'each', {
              'src': 'sessions',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('session-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('session-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('session-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('session-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('session-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('session-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('session-level', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _mealPlanApp => _doc(
        [
          _listCell('meals', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'day', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}, {'name': 'prepTime', 'ty': 'str'}], [
            {'key': 'mp1', 'name': 'Avocado Toast', 'day': 'Monday', 'type': 'Breakfast', 'calories': '320', 'prepTime': '10 min'},
            {'key': 'mp2', 'name': 'Grilled Chicken Salad', 'day': 'Monday', 'type': 'Lunch', 'calories': '450', 'prepTime': '20 min'},
            {'key': 'mp3', 'name': 'Salmon with Vegetables', 'day': 'Monday', 'type': 'Dinner', 'calories': '550', 'prepTime': '30 min'},
            {'key': 'mp4', 'name': 'Greek Yogurt Parfait', 'day': 'Tuesday', 'type': 'Breakfast', 'calories': '280', 'prepTime': '5 min'},
            {'key': 'mp5', 'name': 'Quinoa Bowl', 'day': 'Tuesday', 'type': 'Lunch', 'calories': '420', 'prepTime': '25 min'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'meal-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.day', 'dst': 'meal-day', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'meal-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'meal-calories', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.prepTime', 'dst': 'meal-prep', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Meal Plan', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('meals-list', 'each', {
              'src': 'meals',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('meal-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('meal-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('meal-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('meal-day', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('meal-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('meal-calories', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('meal-prep', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _sleepTrackerApp => _doc(
        [
          _listCell('sleeps', [{'name': 'key', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'quality', 'ty': 'str'}, {'name': 'deepSleep', 'ty': 'str'}, {'name': 'score', 'ty': 'str'}], [
            {'key': 's1', 'date': 'Last Night', 'duration': '7h 42m', 'quality': 'Good', 'deepSleep': '2h 15m', 'score': '85'},
            {'key': 's2', 'date': '2 Nights Ago', 'duration': '6h 58m', 'quality': 'Fair', 'deepSleep': '1h 48m', 'score': '72'},
            {'key': 's3', 'date': '3 Nights Ago', 'duration': '8h 10m', 'quality': 'Excellent', 'deepSleep': '2h 32m', 'score': '91'},
            {'key': 's4', 'date': '4 Nights Ago', 'duration': '5h 45m', 'quality': 'Poor', 'deepSleep': '1h 20m', 'score': '58'},
            {'key': 's5', 'date': '5 Nights Ago', 'duration': '7h 20m', 'quality': 'Good', 'deepSleep': '2h 05m', 'score': '80'},
          ]),
        ],
        [
          {'src': '.date', 'dst': 'sleep-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'sleep-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.quality', 'dst': 'sleep-quality', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.deepSleep', 'dst': 'sleep-deep', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.score', 'dst': 'sleep-score', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Sleep', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sleeps-list', 'each', {
              'src': 'sleeps',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('sleep-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('sleep-date', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('sleep-score', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('sleep-quality', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('sleep-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('sleep-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('sleep-deep', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _waterTrackerApp => _doc(
        [
          _listCell('logs', [{'name': 'key', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'amount', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'streak', 'ty': 'str'}], [
            {'key': 'w1', 'time': '8:00 AM', 'amount': '250ml', 'type': 'Water', 'streak': '7 days'},
            {'key': 'w2', 'time': '10:30 AM', 'amount': '500ml', 'type': 'Water', 'streak': '7 days'},
            {'key': 'w3', 'time': '12:00 PM', 'amount': '300ml', 'type': 'Tea', 'streak': '7 days'},
            {'key': 'w4', 'time': '2:30 PM', 'amount': '450ml', 'type': 'Water', 'streak': '7 days'},
            {'key': 'w5', 'time': '5:00 PM', 'amount': '350ml', 'type': 'Juice', 'streak': '7 days'},
          ]),
        ],
        [
          {'src': '.time', 'dst': 'log-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.amount', 'dst': 'log-amount', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'log-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.streak', 'dst': 'log-streak', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Hydration', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('logs-list', 'each', {
              'src': 'logs',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('log-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('log-time', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('log-amount', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('log-type', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('log-streak', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _habitTrackerApp => _doc(
        [
          _listCell('habits', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'frequency', 'ty': 'str'}, {'name': 'streak', 'ty': 'str'}, {'name': 'target', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}], [
            {'key': 'h1', 'name': 'Morning Run', 'frequency': 'Daily', 'streak': '12 days', 'target': '5 km', 'completed': 'true'},
            {'key': 'h2', 'name': 'Read 30 min', 'frequency': 'Daily', 'streak': '8 days', 'target': '30 min', 'completed': 'true'},
            {'key': 'h3', 'name': 'Meditation', 'frequency': 'Daily', 'streak': '5 days', 'target': '10 min', 'completed': 'false'},
            {'key': 'h4', 'name': 'Drink 8 glasses', 'frequency': 'Daily', 'streak': '15 days', 'target': '8 glasses', 'completed': 'true'},
            {'key': 'h5', 'name': 'No Sugar', 'frequency': 'Weekdays', 'streak': '3 days', 'target': '0 sugar', 'completed': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'habit-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.frequency', 'dst': 'habit-frequency', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.streak', 'dst': 'habit-streak', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.target', 'dst': 'habit-target', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'habit-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Habits', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('habits-list', 'each', {
              'src': 'habits',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('habit-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('habit-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('habit-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('habit-frequency', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('habit-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('habit-streak', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('habit-target', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _petCareApp => _doc(
        [
          _listCell('pets', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'age', 'ty': 'str'}, {'name': 'weight', 'ty': 'str'}, {'name': 'nextVisit', 'ty': 'str'}], [
            {'key': 'p1', 'name': 'Buddy', 'type': 'Dog', 'age': '3 years', 'weight': '28 lbs', 'nextVisit': 'Mar 15'},
            {'key': 'p2', 'name': 'Whiskers', 'type': 'Cat', 'age': '5 years', 'weight': '12 lbs', 'nextVisit': 'Apr 02'},
            {'key': 'p3', 'name': 'Goldie', 'type': 'Fish', 'age': '1 year', 'weight': '0.2 lbs', 'nextVisit': 'N/A'},
            {'key': 'p4', 'name': 'Tweety', 'type': 'Bird', 'age': '2 years', 'weight': '0.1 lbs', 'nextVisit': 'May 10'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pet-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'pet-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.age', 'dst': 'pet-age', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.weight', 'dst': 'pet-weight', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.nextVisit', 'dst': 'pet-visit', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'My Pets', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pets-list', 'each', {
              'src': 'pets',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pet-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pet-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pet-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('pet-age', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pet-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pet-weight', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('pet-visit', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _budgetApp => _doc(
        [
          _listCell('categories', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'budgeted', 'ty': 'str'}, {'name': 'spent', 'ty': 'str'}, {'name': 'remaining', 'ty': 'str'}, {'name': 'percentUsed', 'ty': 'str'}], [
            {'key': 'b1', 'name': 'Groceries', 'budgeted': '600', 'spent': '425', 'remaining': '175', 'percentUsed': '71'},
            {'key': 'b2', 'name': 'Dining Out', 'budgeted': '300', 'spent': '280', 'remaining': '20', 'percentUsed': '93'},
            {'key': 'b3', 'name': 'Entertainment', 'budgeted': '200', 'spent': '95', 'remaining': '105', 'percentUsed': '48'},
            {'key': 'b4', 'name': 'Transportation', 'budgeted': '250', 'spent': '180', 'remaining': '70', 'percentUsed': '72'},
            {'key': 'b5', 'name': 'Shopping', 'budgeted': '400', 'spent': '450', 'remaining': '-50', 'percentUsed': '113'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'cat-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.budgeted', 'dst': 'cat-budgeted', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spent', 'dst': 'cat-spent', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.remaining', 'dst': 'cat-remaining', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.percentUsed', 'dst': 'cat-percent', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Budget', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('categories-list', 'each', {
              'src': 'categories',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('cat-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('cat-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('cat-percent', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('cat-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('cat-budgeted', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('cat-spent', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('cat-remaining', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _languageApp => _doc(
        [
          _listCell('lessons', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'level', 'ty': 'str'}, {'name': 'xp', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}, {'name': 'streak', 'ty': 'str'}], [
            {'key': 'l1', 'title': 'Greetings', 'level': 'Beginner', 'xp': '50', 'completed': 'true', 'streak': '7'},
            {'key': 'l2', 'title': 'Numbers', 'level': 'Beginner', 'xp': '75', 'completed': 'true', 'streak': '7'},
            {'key': 'l3', 'title': 'Colors', 'level': 'Beginner', 'xp': '60', 'completed': 'true', 'streak': '7'},
            {'key': 'l4', 'title': 'Family', 'level': 'Intermediate', 'xp': '100', 'completed': 'false', 'streak': '0'},
            {'key': 'l5', 'title': 'Food & Drink', 'level': 'Intermediate', 'xp': '120', 'completed': 'false', 'streak': '0'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'lesson-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.level', 'dst': 'lesson-level', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.xp', 'dst': 'lesson-xp', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'lesson-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.streak', 'dst': 'lesson-streak', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Learn Spanish', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('lessons-list', 'each', {
              'src': 'lessons',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('lesson-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('lesson-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('lesson-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('lesson-level', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('lesson-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('lesson-xp', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('lesson-streak', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _plantCareApp => _doc(
        [
          _listCell('plants', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'waterFreq', 'ty': 'str'}, {'name': 'lastWatered', 'ty': 'str'}], [
            {'key': 'pl1', 'name': 'Monstera', 'type': 'Tropical', 'location': 'Living Room', 'waterFreq': 'Weekly', 'lastWatered': '2 days ago'},
            {'key': 'pl2', 'name': 'Snake Plant', 'type': 'Succulent', 'location': 'Bedroom', 'waterFreq': 'Bi-weekly', 'lastWatered': '5 days ago'},
            {'key': 'pl3', 'name': 'Pothos', 'type': 'Vine', 'location': 'Kitchen', 'waterFreq': 'Weekly', 'lastWatered': '1 day ago'},
            {'key': 'pl4', 'name': 'Fiddle Leaf', 'type': 'Tree', 'location': 'Office', 'waterFreq': 'Weekly', 'lastWatered': '4 days ago'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'plant-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'plant-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'plant-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.waterFreq', 'dst': 'plant-water', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastWatered', 'dst': 'plant-last', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'My Plants', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('plants-list', 'each', {
              'src': 'plants',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('plant-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('plant-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('plant-type', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('plant-location', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('plant-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('plant-water', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('plant-last', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _workoutApp => _doc(
        [
          _listCell('workouts', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}], [
            {'key': 'w1', 'name': 'Morning Run', 'type': 'Cardio', 'duration': '30 min', 'calories': '320', 'completed': 'true'},
            {'key': 'w2', 'name': 'Push Day', 'type': 'Strength', 'duration': '45 min', 'calories': '280', 'completed': 'true'},
            {'key': 'w3', 'name': 'Yoga Flow', 'type': 'Flexibility', 'duration': '60 min', 'calories': '180', 'completed': 'false'},
            {'key': 'w4', 'name': 'HIIT Session', 'type': 'Cardio', 'duration': '20 min', 'calories': '400', 'completed': 'false'},
            {'key': 'w5', 'name': 'Pull Day', 'type': 'Strength', 'duration': '45 min', 'calories': '260', 'completed': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'workout-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'workout-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'workout-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'workout-calories', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'workout-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Workouts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('workouts-list', 'each', {
              'src': 'workouts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('workout-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('workout-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('workout-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('workout-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('workout-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('workout-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('workout-calories', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _newsReaderApp => _doc(
        [
          _listCell('articles', [{'name': 'key', 'ty': 'str'}, {'name': 'headline', 'ty': 'str'}, {'name': 'source', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'read', 'ty': 'str'}], [
            {'key': 'n1', 'headline': 'Tech Giants Report Record Earnings', 'source': 'TechCrunch', 'time': '2 hours ago', 'category': 'Technology', 'read': 'false'},
            {'key': 'n2', 'headline': 'Climate Summit Reaches New Agreement', 'source': 'Reuters', 'time': '4 hours ago', 'category': 'World', 'read': 'true'},
            {'key': 'n3', 'headline': 'Stock Market Hits All-Time High', 'source': 'Bloomberg', 'time': '6 hours ago', 'category': 'Business', 'read': 'false'},
            {'key': 'n4', 'headline': 'New AI Breakthrough in Healthcare', 'source': 'Wired', 'time': '8 hours ago', 'category': 'Science', 'read': 'false'},
            {'key': 'n5', 'headline': 'Olympic Games Begin Next Week', 'source': 'ESPN', 'time': '12 hours ago', 'category': 'Sports', 'read': 'true'},
          ]),
        ],
        [
          {'src': '.headline', 'dst': 'article-headline', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.source', 'dst': 'article-source', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'article-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'article-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.read', 'dst': 'article-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'News', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('articles-list', 'each', {
              'src': 'articles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('article-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('article-headline', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('article-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('article-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('article-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('article-source', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('article-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _goalTrackerApp => _doc(
        [
          _listCell('goals', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'progress', 'ty': 'str'}, {'name': 'target', 'ty': 'str'}, {'name': 'dueDate', 'ty': 'str'}], [
            {'key': 'g1', 'title': 'Read 24 books', 'category': 'Personal', 'progress': '12', 'target': '24', 'dueDate': 'Dec 31'},
            {'key': 'g2', 'title': 'Run 500 miles', 'category': 'Fitness', 'progress': '320', 'target': '500', 'dueDate': 'Dec 31'},
            {'key': 'g3', 'title': 'Save 0,000', 'category': 'Finance', 'progress': '7500', 'target': '10000', 'dueDate': 'Dec 31'},
            {'key': 'g4', 'title': 'Learn Spanish', 'category': 'Education', 'progress': '60', 'target': '100', 'dueDate': 'Jun 30'},
            {'key': 'g5', 'title': 'Lose 15 lbs', 'category': 'Health', 'progress': '8', 'target': '15', 'dueDate': 'Mar 15'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'goal-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'goal-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.progress', 'dst': 'goal-progress', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.target', 'dst': 'goal-target', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dueDate', 'dst': 'goal-due', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Goals', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('goals-list', 'each', {
              'src': 'goals',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('goal-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('goal-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('goal-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('goal-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('goal-progress', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('goal-target', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('goal-due', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _subscriptionApp => _doc(
        [
          _listCell('subs', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'plan', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'cycle', 'ty': 'str'}, {'name': 'nextBilling', 'ty': 'str'}], [
            {'key': 's1', 'name': 'Netflix', 'plan': 'Premium', 'price': '15.99', 'cycle': 'Monthly', 'nextBilling': 'Jan 15'},
            {'key': 's2', 'name': 'Spotify', 'plan': 'Family', 'price': '14.99', 'cycle': 'Monthly', 'nextBilling': 'Jan 20'},
            {'key': 's3', 'name': 'Adobe CC', 'plan': 'All Apps', 'price': '54.99', 'cycle': 'Monthly', 'nextBilling': 'Feb 01'},
            {'key': 's4', 'name': 'iCloud', 'plan': '200GB', 'price': '2.99', 'cycle': 'Monthly', 'nextBilling': 'Jan 10'},
            {'key': 's5', 'name': 'GitHub', 'plan': 'Pro', 'price': '4.00', 'cycle': 'Monthly', 'nextBilling': 'Jan 05'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'sub-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.plan', 'dst': 'sub-plan', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'sub-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cycle', 'dst': 'sub-cycle', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.nextBilling', 'dst': 'sub-next', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Subscriptions', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('subs-list', 'each', {
              'src': 'subs',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('sub-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('sub-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('sub-price', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('sub-plan', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('sub-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('sub-cycle', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('sub-next', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _focusTrackerApp => _doc(
        [
          _listCell('sessions', [{'name': 'key', 'ty': 'str'}, {'name': 'task', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'mode', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}, {'name': 'streak', 'ty': 'str'}], [
            {'key': 'f1', 'task': 'Write report', 'duration': '25 min', 'mode': 'Focus', 'completed': 'true', 'streak': '5'},
            {'key': 'f2', 'task': 'Code review', 'duration': '25 min', 'mode': 'Focus', 'completed': 'true', 'streak': '5'},
            {'key': 'f3', 'task': 'Email cleanup', 'duration': '15 min', 'mode': 'Focus', 'completed': 'true', 'streak': '5'},
            {'key': 'f4', 'task': 'Design mockups', 'duration': '25 min', 'mode': 'Focus', 'completed': 'false', 'streak': '0'},
            {'key': 'f5', 'task': 'Team standup', 'duration': '15 min', 'mode': 'Focus', 'completed': 'false', 'streak': '0'},
          ]),
        ],
        [
          {'src': '.task', 'dst': 'session-task', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'session-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.mode', 'dst': 'session-mode', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'session-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.streak', 'dst': 'session-streak', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Focus', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sessions-list', 'each', {
              'src': 'sessions',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('session-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('session-task', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('session-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('session-mode', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('session-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('session-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('session-streak', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _carMaintenanceApp => _doc(
        [
          _listCell('services', [{'name': 'key', 'ty': 'str'}, {'name': 'service', 'ty': 'str'}, {'name': 'mileage', 'ty': 'str'}, {'name': 'cost', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'nextDue', 'ty': 'str'}], [
            {'key': 'v1', 'service': 'Oil Change', 'mileage': '45,000', 'cost': '45.99', 'date': 'Jan 15, 2024', 'nextDue': '48,000'},
            {'key': 'v2', 'service': 'Tire Rotation', 'mileage': '42,000', 'cost': '29.99', 'date': 'Nov 10, 2023', 'nextDue': '47,000'},
            {'key': 'v3', 'service': 'Brake Pads', 'mileage': '38,000', 'cost': '189.99', 'date': 'Aug 22, 2023', 'nextDue': '50,000'},
            {'key': 'v4', 'service': 'Air Filter', 'mileage': '40,000', 'cost': '19.99', 'date': 'Sep 05, 2023', 'nextDue': '55,000'},
            {'key': 'v5', 'service': 'Battery Check', 'mileage': '44,000', 'cost': '0.00', 'date': 'Dec 18, 2023', 'nextDue': 'N/A'},
          ]),
        ],
        [
          {'src': '.service', 'dst': 'service-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.mileage', 'dst': 'service-mileage', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cost', 'dst': 'service-cost', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'service-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.nextDue', 'dst': 'service-next', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Car Maintenance', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('services-list', 'each', {
              'src': 'services',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('service-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('service-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('service-cost', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('service-mileage', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('service-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('service-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('service-next', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _movingApp => _doc(
        [
          _listCell('tasks', [{'name': 'key', 'ty': 'str'}, {'name': 'task', 'ty': 'str'}, {'name': 'room', 'ty': 'str'}, {'name': 'priority', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'dueDate', 'ty': 'str'}], [
            {'key': 'm1', 'task': 'Pack kitchen items', 'room': 'Kitchen', 'priority': 'High', 'status': 'Done', 'dueDate': 'Feb 01'},
            {'key': 'm2', 'task': 'Hire movers', 'room': 'General', 'priority': 'High', 'status': 'Done', 'dueDate': 'Jan 25'},
            {'key': 'm3', 'task': 'Change address', 'room': 'General', 'priority': 'Medium', 'status': 'In Progress', 'dueDate': 'Feb 05'},
            {'key': 'm4', 'task': 'Pack bedroom', 'room': 'Bedroom', 'priority': 'Medium', 'status': 'Pending', 'dueDate': 'Feb 10'},
            {'key': 'm5', 'task': 'Utility transfer', 'room': 'General', 'priority': 'Low', 'status': 'Pending', 'dueDate': 'Feb 15'},
          ]),
        ],
        [
          {'src': '.task', 'dst': 'task-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.room', 'dst': 'task-room', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.priority', 'dst': 'task-priority', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'task-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dueDate', 'dst': 'task-due', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Moving Planner', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tasks-list', 'each', {
              'src': 'tasks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('task-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('task-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('task-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('task-room', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('task-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('task-priority', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('task-due', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _weddingApp => _doc(
        [
          _listCell('tasks', [{'name': 'key', 'ty': 'str'}, {'name': 'task', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'vendor', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'dueDate', 'ty': 'str'}], [
            {'key': 'wd1', 'task': 'Book venue', 'category': 'Venue', 'vendor': 'Garden Estate', 'status': 'Done', 'dueDate': 'Jan 15'},
            {'key': 'wd2', 'task': 'Order cake', 'category': 'Food', 'vendor': 'Sweet Dreams', 'status': 'Done', 'dueDate': 'Feb 01'},
            {'key': 'wd3', 'task': 'Send invitations', 'category': 'Stationery', 'vendor': 'Paper Co', 'status': 'In Progress', 'dueDate': 'Feb 15'},
            {'key': 'wd4', 'task': 'Book photographer', 'category': 'Photos', 'vendor': 'Lens Studio', 'status': 'Pending', 'dueDate': 'Mar 01'},
            {'key': 'wd5', 'task': 'Order flowers', 'category': 'Decor', 'vendor': 'Bloom Shop', 'status': 'Pending', 'dueDate': 'Mar 15'},
          ]),
        ],
        [
          {'src': '.task', 'dst': 'wedding-task', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'wedding-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.vendor', 'dst': 'wedding-vendor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'wedding-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dueDate', 'dst': 'wedding-due', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Wedding Planner', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tasks-list', 'each', {
              'src': 'tasks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('wedding-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('wedding-task', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('wedding-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('wedding-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('wedding-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('wedding-vendor', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('wedding-due', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _volunteerApp => _doc(
        [
          _listCell('shifts', [{'name': 'key', 'ty': 'str'}, {'name': 'role', 'ty': 'str'}, {'name': 'organization', 'ty': 'str'}, {'name': 'hours', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}], [
            {'key': 'v1', 'role': 'Food Bank Helper', 'organization': 'City Food Bank', 'hours': '4', 'date': 'Jan 20', 'status': 'Completed'},
            {'key': 'v2', 'role': 'Tutor', 'organization': 'Learn Together', 'hours': '2', 'date': 'Jan 22', 'status': 'Completed'},
            {'key': 'v3', 'role': 'Park Cleanup', 'organization': 'Green City', 'hours': '3', 'date': 'Jan 28', 'status': 'Signed Up'},
            {'key': 'v4', 'role': 'Shelter Assistant', 'organization': 'Animal Haven', 'hours': '5', 'date': 'Feb 03', 'status': 'Signed Up'},
            {'key': 'v5', 'role': 'Event Setup', 'organization': 'Community Center', 'hours': '6', 'date': 'Feb 10', 'status': 'Open'},
          ]),
        ],
        [
          {'src': '.role', 'dst': 'shift-role', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.organization', 'dst': 'shift-org', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.hours', 'dst': 'shift-hours', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'shift-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'shift-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Volunteer', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('shifts-list', 'each', {
              'src': 'shifts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('shift-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('shift-role', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('shift-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('shift-org', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('shift-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('shift-hours', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('shift-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _portfolioApp => _doc(
        [
          _listCell('projects', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'year', 'ty': 'str'}, {'name': 'client', 'ty': 'str'}, {'name': 'featured', 'ty': 'str'}], [
            {'key': 'p1', 'title': 'E-commerce Redesign', 'category': 'Web Design', 'year': '2024', 'client': 'Shop Co', 'featured': 'true'},
            {'key': 'p2', 'title': 'Mobile Banking App', 'category': 'App Design', 'year': '2023', 'client': 'Finance Inc', 'featured': 'true'},
            {'key': 'p3', 'title': 'Brand Identity', 'category': 'Branding', 'year': '2023', 'client': 'StartupXYZ', 'featured': 'false'},
            {'key': 'p4', 'title': 'Dashboard UI', 'category': 'Web Design', 'year': '2022', 'client': 'DataCorp', 'featured': 'true'},
            {'key': 'p5', 'title': 'Marketing Site', 'category': 'Web Design', 'year': '2022', 'client': 'Agency ABC', 'featured': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'project-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'project-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.year', 'dst': 'project-year', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.client', 'dst': 'project-client', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.featured', 'dst': 'project-featured', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Portfolio', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('projects-list', 'each', {
              'src': 'projects',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('project-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('project-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('project-featured', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('project-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('project-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('project-year', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('project-client', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _socialMediaApp => _doc(
        [
          _listCell('posts', [{'name': 'key', 'ty': 'str'}, {'name': 'content', 'ty': 'str'}, {'name': 'platform', 'ty': 'str'}, {'name': 'scheduled', 'ty': 'str'}, {'name': 'status', 'ty': 'str'}, {'name': 'engagement', 'ty': 'str'}], [
            {'key': 'sm1', 'content': 'New product launch!', 'platform': 'Instagram', 'scheduled': 'Jan 20, 10:00 AM', 'status': 'Published', 'engagement': '1.2K'},
            {'key': 'sm2', 'content': 'Behind the scenes', 'platform': 'Twitter', 'scheduled': 'Jan 21, 2:00 PM', 'status': 'Scheduled', 'engagement': '-'},
            {'key': 'sm3', 'content': 'Customer spotlight', 'platform': 'Facebook', 'scheduled': 'Jan 22, 11:00 AM', 'status': 'Draft', 'engagement': '-'},
            {'key': 'sm4', 'content': 'Tips & tricks', 'platform': 'LinkedIn', 'scheduled': 'Jan 23, 9:00 AM', 'status': 'Scheduled', 'engagement': '-'},
            {'key': 'sm5', 'content': 'Sale announcement', 'platform': 'Instagram', 'scheduled': 'Jan 24, 12:00 PM', 'status': 'Draft', 'engagement': '-'},
          ]),
        ],
        [
          {'src': '.content', 'dst': 'post-content', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.platform', 'dst': 'post-platform', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.scheduled', 'dst': 'post-scheduled', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.status', 'dst': 'post-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.engagement', 'dst': 'post-engagement', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Social Media', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('posts-list', 'each', {
              'src': 'posts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('post-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('post-content', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('post-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('post-platform', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('post-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('post-scheduled', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('post-engagement', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _stockMarketApp => _doc(
        [
          _listCell('stocks', [{'name': 'key', 'ty': 'str'}, {'name': 'symbol', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'change', 'ty': 'str'}, {'name': 'shares', 'ty': 'str'}], [
            {'key': 'st1', 'symbol': 'AAPL', 'name': 'Apple Inc.', 'price': '185.92', 'change': '+2.34', 'shares': '50'},
            {'key': 'st2', 'symbol': 'GOOGL', 'name': 'Alphabet', 'price': '141.80', 'change': '-1.20', 'shares': '25'},
            {'key': 'st3', 'symbol': 'MSFT', 'name': 'Microsoft', 'price': '378.91', 'change': '+5.67', 'shares': '30'},
            {'key': 'st4', 'symbol': 'AMZN', 'name': 'Amazon', 'price': '153.42', 'change': '+0.89', 'shares': '40'},
            {'key': 'st5', 'symbol': 'TSLA', 'name': 'Tesla', 'price': '248.50', 'change': '-3.45', 'shares': '15'},
          ]),
        ],
        [
          {'src': '.symbol', 'dst': 'stock-symbol', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.name', 'dst': 'stock-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'stock-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.change', 'dst': 'stock-change', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.shares', 'dst': 'stock-shares', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Portfolio', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('stocks-list', 'each', {
              'src': 'stocks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('stock-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('stock-symbol', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('stock-price', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('stock-name', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('stock-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('stock-change', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('stock-shares', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pomodoroApp => _doc(
        [
          _listCell('sessions', [{'name': 'key', 'ty': 'str'}, {'name': 'task', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'breakTime', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}, {'name': 'round', 'ty': 'str'}], [
            {'key': 'po1', 'task': 'Write proposal', 'duration': '25 min', 'breakTime': '5 min', 'completed': 'true', 'round': '1'},
            {'key': 'po2', 'task': 'Code review', 'duration': '25 min', 'breakTime': '5 min', 'completed': 'true', 'round': '2'},
            {'key': 'po3', 'task': 'Design mockups', 'duration': '25 min', 'breakTime': '5 min', 'completed': 'false', 'round': '3'},
            {'key': 'po4', 'task': 'Email follow-ups', 'duration': '25 min', 'breakTime': '5 min', 'completed': 'false', 'round': '4'},
          ]),
        ],
        [
          {'src': '.task', 'dst': 'session-task', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'session-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.breakTime', 'dst': 'session-break', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'session-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.round', 'dst': 'session-round', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pomodoro', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sessions-list', 'each', {
              'src': 'sessions',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('session-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('session-task', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('session-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('session-round', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('session-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('session-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('session-break', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _whiteNoiseApp => _doc(
        [
          _listCell('sounds', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'isPlaying', 'ty': 'str'}, {'name': 'volume', 'ty': 'str'}], [
            {'key': 'wn1', 'name': 'Rain', 'category': 'Nature', 'duration': '60 min', 'isPlaying': 'true', 'volume': '70'},
            {'key': 'wn2', 'name': 'Ocean Waves', 'category': 'Nature', 'duration': '45 min', 'isPlaying': 'false', 'volume': '50'},
            {'key': 'wn3', 'name': 'Forest', 'category': 'Nature', 'duration': '30 min', 'isPlaying': 'false', 'volume': '60'},
            {'key': 'wn4', 'name': 'White Noise', 'category': 'Ambient', 'duration': '120 min', 'isPlaying': 'false', 'volume': '40'},
            {'key': 'wn5', 'name': 'Fireplace', 'category': 'Ambient', 'duration': '90 min', 'isPlaying': 'false', 'volume': '55'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'sound-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'sound-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'sound-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPlaying', 'dst': 'sound-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.volume', 'dst': 'sound-volume', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Sounds', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sounds-list', 'each', {
              'src': 'sounds',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('sound-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('sound-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('sound-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('sound-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('sound-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('sound-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('sound-volume', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _emailApp => _doc(
        [
          _listCell('emails', [{'name': 'key', 'ty': 'str'}, {'name': 'sender', 'ty': 'str'}, {'name': 'subject', 'ty': 'str'}, {'name': 'preview', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'read', 'ty': 'str'}], [
            {'key': 'e1', 'sender': 'John Doe', 'subject': 'Project Update', 'preview': 'Here is the latest update on the project...', 'time': '10:30 AM', 'read': 'false'},
            {'key': 'e2', 'sender': 'Sarah Smith', 'subject': 'Meeting Tomorrow', 'preview': 'Just confirming our meeting for tomorrow...', 'time': '9:15 AM', 'read': 'true'},
            {'key': 'e3', 'sender': 'Team Lead', 'subject': 'Sprint Review', 'preview': 'Please prepare your sprint review...', 'time': 'Yesterday', 'read': 'true'},
            {'key': 'e4', 'sender': 'Support', 'subject': 'Ticket #1234', 'preview': 'Your support ticket has been resolved...', 'time': 'Yesterday', 'read': 'false'},
            {'key': 'e5', 'sender': 'Newsletter', 'subject': 'Weekly Digest', 'preview': 'Here is your weekly digest...', 'time': 'Mon', 'read': 'true'},
          ]),
        ],
        [
          {'src': '.sender', 'dst': 'email-sender', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.subject', 'dst': 'email-subject', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.preview', 'dst': 'email-preview', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'email-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.read', 'dst': 'email-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Inbox', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('emails-list', 'each', {
              'src': 'emails',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('email-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('email-sender', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('email-status', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('email-subject', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('email-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('email-preview', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('email-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _mapsApp => _doc(
        [
          _listCell('places', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'address', 'ty': 'str'}, {'name': 'distance', 'ty': 'str'}, {'name': 'rating', 'ty': 'str'}], [
            {'key': 'm1', 'name': 'Central Park', 'category': 'Park', 'address': 'New York, NY', 'distance': '0.5 mi', 'rating': '4.8'},
            {'key': 'm2', 'name': 'Coffee House', 'category': 'Cafe', 'address': '123 Main St', 'distance': '0.2 mi', 'rating': '4.5'},
            {'key': 'm3', 'name': 'Grocery Store', 'category': 'Shopping', 'address': '456 Oak Ave', 'distance': '0.8 mi', 'rating': '4.2'},
            {'key': 'm4', 'name': 'Library', 'category': 'Education', 'address': '789 Elm St', 'distance': '1.2 mi', 'rating': '4.7'},
            {'key': 'm5', 'name': 'Restaurant', 'category': 'Food', 'address': '321 Pine Rd', 'distance': '0.3 mi', 'rating': '4.6'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'place-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'place-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.address', 'dst': 'place-address', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.distance', 'dst': 'place-distance', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.rating', 'dst': 'place-rating', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Nearby', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('places-list', 'each', {
              'src': 'places',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('place-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('place-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('place-rating', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('place-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('place-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('place-address', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('place-distance', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _calculatorApp => _doc(
        [
          _listCell('history', [{'name': 'key', 'ty': 'str'}, {'name': 'expression', 'ty': 'str'}, {'name': 'result', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'timestamp', 'ty': 'str'}], [
            {'key': 'c1', 'expression': '125 + 375', 'result': '500', 'type': 'Basic', 'timestamp': '10:30 AM'},
            {'key': 'c2', 'expression': 'sqrt(144)', 'result': '12', 'type': 'Scientific', 'timestamp': '10:25 AM'},
            {'key': 'c3', 'expression': '15 * 8', 'result': '120', 'type': 'Basic', 'timestamp': '10:20 AM'},
            {'key': 'c4', 'expression': '2^10', 'result': '1024', 'type': 'Scientific', 'timestamp': '10:15 AM'},
            {'key': 'c5', 'expression': '100 / 4', 'result': '25', 'type': 'Basic', 'timestamp': '10:10 AM'},
          ]),
        ],
        [
          {'src': '.expression', 'dst': 'calc-expression', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.result', 'dst': 'calc-result', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'calc-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.timestamp', 'dst': 'calc-time', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Calculator', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('history-list', 'each', {
              'src': 'history',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('calc-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('calc-expression', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('calc-result', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('calc-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('calc-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _journalApp => _doc(
        [
          _listCell('entries', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'mood', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'wordCount', 'ty': 'str'}, {'name': 'isPrivate', 'ty': 'str'}], [
            {'key': 'j1', 'title': 'A Great Day', 'mood': 'Happy', 'date': 'Jan 20', 'wordCount': '350', 'isPrivate': 'false'},
            {'key': 'j2', 'title': 'Reflection', 'mood': 'Thoughtful', 'date': 'Jan 19', 'wordCount': '520', 'isPrivate': 'true'},
            {'key': 'j3', 'title': 'New Beginnings', 'mood': 'Excited', 'date': 'Jan 18', 'wordCount': '280', 'isPrivate': 'false'},
            {'key': 'j4', 'title': 'Challenges', 'mood': 'Determined', 'date': 'Jan 17', 'wordCount': '410', 'isPrivate': 'true'},
            {'key': 'j5', 'title': 'Gratitude', 'mood': 'Grateful', 'date': 'Jan 16', 'wordCount': '190', 'isPrivate': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'entry-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.mood', 'dst': 'entry-mood', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'entry-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.wordCount', 'dst': 'entry-words', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPrivate', 'dst': 'entry-private', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Journal', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('entries-list', 'each', {
              'src': 'entries',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('entry-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('entry-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('entry-private', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('entry-mood', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('entry-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('entry-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('entry-words', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _qrCodeApp => _doc(
        [
          _listCell('codes', [{'name': 'key', 'ty': 'str'}, {'name': 'label', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'data', 'ty': 'str'}, {'name': 'created', 'ty': 'str'}, {'name': 'scans', 'ty': 'str'}], [
            {'key': 'q1', 'label': 'My Website', 'type': 'URL', 'data': 'https://example.com', 'created': 'Jan 20', 'scans': '45'},
            {'key': 'q2', 'label': 'WiFi Password', 'type': 'WiFi', 'data': 'SSID: HomeNet', 'created': 'Jan 18', 'scans': '12'},
            {'key': 'q3', 'label': 'Contact Card', 'type': 'vCard', 'data': 'John Doe', 'created': 'Jan 15', 'scans': '8'},
            {'key': 'q4', 'label': 'Event Ticket', 'type': 'Event', 'data': 'Concert 2024', 'created': 'Jan 12', 'scans': '23'},
            {'key': 'q5', 'label': 'Payment', 'type': 'Payment', 'data': 'PayPal Link', 'created': 'Jan 10', 'scans': '5'},
          ]),
        ],
        [
          {'src': '.label', 'dst': 'qr-label', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'qr-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.data', 'dst': 'qr-data', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.created', 'dst': 'qr-created', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.scans', 'dst': 'qr-scans', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'QR Codes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('codes-list', 'each', {
              'src': 'codes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('qr-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('qr-label', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('qr-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('qr-data', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('qr-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('qr-created', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('qr-scans', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _voiceRecorderApp => _doc(
        [
          _listCell('recordings', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'isPlaying', 'ty': 'str'}], [
            {'key': 'r1', 'title': 'Meeting Notes', 'duration': '5:32', 'size': '2.4 MB', 'date': 'Jan 20', 'isPlaying': 'false'},
            {'key': 'r2', 'title': 'Interview', 'duration': '12:45', 'size': '5.8 MB', 'date': 'Jan 18', 'isPlaying': 'false'},
            {'key': 'r3', 'title': 'Lecture', 'duration': '45:00', 'size': '20.1 MB', 'date': 'Jan 15', 'isPlaying': 'false'},
            {'key': 'r4', 'title': 'Voice Memo', 'duration': '1:23', 'size': '0.6 MB', 'date': 'Jan 12', 'isPlaying': 'false'},
            {'key': 'r5', 'title': 'Brainstorm', 'duration': '8:15', 'size': '3.7 MB', 'date': 'Jan 10', 'isPlaying': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'recording-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'recording-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'recording-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'recording-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPlaying', 'dst': 'recording-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Recordings', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('recordings-list', 'each', {
              'src': 'recordings',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('recording-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('recording-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('recording-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('recording-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('recording-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('recording-size', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('recording-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pdfReaderApp => _doc(
        [
          _listCell('documents', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'author', 'ty': 'str'}, {'name': 'pages', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'lastOpened', 'ty': 'str'}], [
            {'key': 'p1', 'title': 'Project Report', 'author': 'John Doe', 'pages': '24', 'size': '2.4 MB', 'lastOpened': 'Jan 20'},
            {'key': 'p2', 'title': 'User Manual', 'author': 'Tech Corp', 'pages': '156', 'size': '8.2 MB', 'lastOpened': 'Jan 18'},
            {'key': 'p3', 'title': 'Research Paper', 'author': 'Dr. Smith', 'pages': '12', 'size': '1.1 MB', 'lastOpened': 'Jan 15'},
            {'key': 'p4', 'title': 'Invoice Template', 'author': 'Finance', 'pages': '2', 'size': '0.3 MB', 'lastOpened': 'Jan 12'},
            {'key': 'p5', 'title': 'Contract', 'author': 'Legal', 'pages': '8', 'size': '0.9 MB', 'lastOpened': 'Jan 10'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'pdf-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.author', 'dst': 'pdf-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.pages', 'dst': 'pdf-pages', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'pdf-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastOpened', 'dst': 'pdf-last', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Documents', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('documents-list', 'each', {
              'src': 'documents',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pdf-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pdf-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pdf-pages', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('pdf-author', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pdf-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pdf-size', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('pdf-last', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _flashlightApp => _doc(
        [
          _listCell('modes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'brightness', 'ty': 'str'}, {'name': 'color', 'ty': 'str'}, {'name': 'isActive', 'ty': 'str'}, {'name': 'battery', 'ty': 'str'}], [
            {'key': 'f1', 'name': 'Standard', 'brightness': '100%', 'color': 'White', 'isActive': 'true', 'battery': '85'},
            {'key': 'f2', 'name': 'Dim', 'brightness': '30%', 'color': 'White', 'isActive': 'false', 'battery': '85'},
            {'key': 'f3', 'name': 'Strobe', 'brightness': '100%', 'color': 'White', 'isActive': 'false', 'battery': '85'},
            {'key': 'f4', 'name': 'SOS', 'brightness': '100%', 'color': 'Red', 'isActive': 'false', 'battery': '85'},
            {'key': 'f5', 'name': 'Color', 'brightness': '75%', 'color': 'Blue', 'isActive': 'false', 'battery': '85'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'mode-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.brightness', 'dst': 'mode-brightness', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.color', 'dst': 'mode-color', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isActive', 'dst': 'mode-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.battery', 'dst': 'mode-battery', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Flashlight', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('modes-list', 'each', {
              'src': 'modes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('mode-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('mode-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('mode-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('mode-color', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('mode-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('mode-brightness', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('mode-battery', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _compassApp => _doc(
        [
          _listCell('locations', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'direction', 'ty': 'str'}, {'name': 'distance', 'ty': 'str'}, {'name': 'bearing', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}], [
            {'key': 'cp1', 'name': 'Home', 'direction': 'NW', 'distance': '2.5 mi', 'bearing': '315°', 'type': 'Saved'},
            {'key': 'cp2', 'name': 'Work', 'direction': 'NE', 'distance': '5.2 mi', 'bearing': '45°', 'type': 'Saved'},
            {'key': 'cp3', 'name': 'Park', 'direction': 'SW', 'distance': '1.8 mi', 'bearing': '225°', 'type': 'Recent'},
            {'key': 'cp4', 'name': 'Store', 'direction': 'SE', 'distance': '0.8 mi', 'bearing': '135°', 'type': 'Recent'},
            {'key': 'cp5', 'name': 'Gym', 'direction': 'N', 'distance': '3.1 mi', 'bearing': '0°', 'type': 'Saved'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'loc-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.direction', 'dst': 'loc-direction', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.distance', 'dst': 'loc-distance', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.bearing', 'dst': 'loc-bearing', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'loc-type', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Compass', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('locations-list', 'each', {
              'src': 'locations',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('loc-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('loc-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('loc-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('loc-direction', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('loc-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('loc-distance', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('loc-bearing', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _levelApp => _doc(
        [
          _listCell('measurements', [{'name': 'key', 'ty': 'str'}, {'name': 'label', 'ty': 'str'}, {'name': 'angle', 'ty': 'str'}, {'name': 'surface', 'ty': 'str'}, {'name': 'isLevel', 'ty': 'str'}, {'name': 'timestamp', 'ty': 'str'}], [
            {'key': 'l1', 'label': 'Shelf', 'angle': '0.2°', 'surface': 'Wood', 'isLevel': 'true', 'timestamp': '10:30 AM'},
            {'key': 'l2', 'label': 'Picture Frame', 'angle': '1.5°', 'surface': 'Wall', 'isLevel': 'false', 'timestamp': '10:25 AM'},
            {'key': 'l3', 'label': 'Table', 'angle': '0.0°', 'surface': 'Floor', 'isLevel': 'true', 'timestamp': '10:20 AM'},
            {'key': 'l4', 'label': 'Countertop', 'angle': '0.8°', 'surface': 'Granite', 'isLevel': 'false', 'timestamp': '10:15 AM'},
            {'key': 'l5', 'label': 'Desk', 'angle': '0.1°', 'surface': 'Wood', 'isLevel': 'true', 'timestamp': '10:10 AM'},
          ]),
        ],
        [
          {'src': '.label', 'dst': 'measure-label', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.angle', 'dst': 'measure-angle', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.surface', 'dst': 'measure-surface', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isLevel', 'dst': 'measure-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.timestamp', 'dst': 'measure-time', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Level', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('measurements-list', 'each', {
              'src': 'measurements',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('measure-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('measure-label', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('measure-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('measure-angle', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('measure-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('measure-surface', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('measure-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _mirrorApp => _doc(
        [
          _listCell('photos', [{'name': 'key', 'ty': 'str'}, {'name': 'caption', 'ty': 'str'}, {'name': 'filter', 'ty': 'str'}, {'name': 'resolution', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'm1', 'caption': 'Morning Selfie', 'filter': 'Natural', 'resolution': '1080p', 'date': 'Jan 20', 'isFavorite': 'true'},
            {'key': 'm2', 'caption': 'Gym Check', 'filter': 'Warm', 'resolution': '4K', 'date': 'Jan 18', 'isFavorite': 'false'},
            {'key': 'm3', 'caption': 'Outfit of the Day', 'filter': 'Cool', 'resolution': '1080p', 'date': 'Jan 15', 'isFavorite': 'true'},
            {'key': 'm4', 'caption': 'Makeup Test', 'filter': 'Vivid', 'resolution': '720p', 'date': 'Jan 12', 'isFavorite': 'false'},
            {'key': 'm5', 'caption': 'Quick Mirror', 'filter': 'Natural', 'resolution': '1080p', 'date': 'Jan 10', 'isFavorite': 'false'},
          ]),
        ],
        [
          {'src': '.caption', 'dst': 'photo-caption', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filter', 'dst': 'photo-filter', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.resolution', 'dst': 'photo-resolution', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'photo-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'photo-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Mirror', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('photos-list', 'each', {
              'src': 'photos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('photo-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('photo-caption', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('photo-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('photo-filter', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('photo-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('photo-resolution', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('photo-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _stopwatchApp => _doc(
        [
          _listCell('laps', [{'name': 'key', 'ty': 'str'}, {'name': 'lap', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'split', 'ty': 'str'}, {'name': 'total', 'ty': 'str'}, {'name': 'isBest', 'ty': 'str'}], [
            {'key': 's1', 'lap': 'Lap 1', 'time': '1:23.45', 'split': '1:23.45', 'total': '1:23.45', 'isBest': 'false'},
            {'key': 's2', 'lap': 'Lap 2', 'time': '1:18.32', 'split': '1:18.32', 'total': '2:41.77', 'isBest': 'true'},
            {'key': 's3', 'lap': 'Lap 3', 'time': '1:21.08', 'split': '1:21.08', 'total': '4:02.85', 'isBest': 'false'},
            {'key': 's4', 'lap': 'Lap 4', 'time': '1:19.56', 'split': '1:19.56', 'total': '5:22.41', 'isBest': 'false'},
            {'key': 's5', 'lap': 'Lap 5', 'time': '1:20.12', 'split': '1:20.12', 'total': '6:42.53', 'isBest': 'false'},
          ]),
        ],
        [
          {'src': '.lap', 'dst': 'lap-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'lap-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.split', 'dst': 'lap-split', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.total', 'dst': 'lap-total', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isBest', 'dst': 'lap-best', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Stopwatch', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('laps-list', 'each', {
              'src': 'laps',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('lap-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('lap-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('lap-best', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('lap-time', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('lap-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('lap-split', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('lap-total', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _converterApp => _doc(
        [
          _listCell('conversions', [{'name': 'key', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'fromUnit', 'ty': 'str'}, {'name': 'toUnit', 'ty': 'str'}, {'name': 'factor', 'ty': 'str'}, {'name': 'lastUsed', 'ty': 'str'}], [
            {'key': 'cv1', 'category': 'Length', 'fromUnit': 'Meters', 'toUnit': 'Feet', 'factor': '3.281', 'lastUsed': 'Jan 20'},
            {'key': 'cv2', 'category': 'Weight', 'fromUnit': 'Kilograms', 'toUnit': 'Pounds', 'factor': '2.205', 'lastUsed': 'Jan 18'},
            {'key': 'cv3', 'category': 'Temperature', 'fromUnit': 'Celsius', 'toUnit': 'Fahrenheit', 'factor': '°F', 'lastUsed': 'Jan 15'},
            {'key': 'cv4', 'category': 'Volume', 'fromUnit': 'Liters', 'toUnit': 'Gallons', 'factor': '0.264', 'lastUsed': 'Jan 12'},
            {'key': 'cv5', 'category': 'Speed', 'fromUnit': 'km/h', 'toUnit': 'mph', 'factor': '0.621', 'lastUsed': 'Jan 10'},
          ]),
        ],
        [
          {'src': '.category', 'dst': 'conv-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.fromUnit', 'dst': 'conv-from', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.toUnit', 'dst': 'conv-to', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.factor', 'dst': 'conv-factor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastUsed', 'dst': 'conv-last', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Converter', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('conversions-list', 'each', {
              'src': 'conversions',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('conv-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('conv-category', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('conv-factor', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                  _n('conv-from', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('conv-to', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('conv-last', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _dictionaryApp => _doc(
        [
          _listCell('words', [{'name': 'key', 'ty': 'str'}, {'name': 'word', 'ty': 'str'}, {'name': 'partOfSpeech', 'ty': 'str'}, {'name': 'definition', 'ty': 'str'}, {'name': 'difficulty', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'd1', 'word': 'Ephemeral', 'partOfSpeech': 'Adjective', 'definition': 'Lasting for a very short time', 'difficulty': 'Advanced', 'isFavorite': 'true'},
            {'key': 'd2', 'word': 'Ubiquitous', 'partOfSpeech': 'Adjective', 'definition': 'Present, appearing, or found everywhere', 'difficulty': 'Advanced', 'isFavorite': 'false'},
            {'key': 'd3', 'word': 'Serendipity', 'partOfSpeech': 'Noun', 'definition': 'The occurrence of events by chance in a happy way', 'difficulty': 'Intermediate', 'isFavorite': 'true'},
            {'key': 'd4', 'word': 'Eloquent', 'partOfSpeech': 'Adjective', 'definition': 'Fluent or persuasive in speaking or writing', 'difficulty': 'Intermediate', 'isFavorite': 'false'},
            {'key': 'd5', 'word': 'Resilient', 'partOfSpeech': 'Adjective', 'definition': 'Able to withstand or recover quickly from difficulties', 'difficulty': 'Beginner', 'isFavorite': 'false'},
          ]),
        ],
        [
          {'src': '.word', 'dst': 'word-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.partOfSpeech', 'dst': 'word-speech', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.definition', 'dst': 'word-definition', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.difficulty', 'dst': 'word-level', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'word-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Dictionary', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('words-list', 'each', {
              'src': 'words',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('word-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('word-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('word-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('word-speech', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('word-definition', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('word-level', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _translationApp => _doc(
        [
          _listCell('phrases', [{'name': 'key', 'ty': 'str'}, {'name': 'original', 'ty': 'str'}, {'name': 'translated', 'ty': 'str'}, {'name': 'fromLang', 'ty': 'str'}, {'name': 'toLang', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 't1', 'original': 'Hello', 'translated': 'Hola', 'fromLang': 'English', 'toLang': 'Spanish', 'isFavorite': 'true'},
            {'key': 't2', 'original': 'Goodbye', 'translated': 'Au revoir', 'fromLang': 'English', 'toLang': 'French', 'isFavorite': 'false'},
            {'key': 't3', 'original': 'Thank you', 'translated': 'Danke', 'fromLang': 'English', 'toLang': 'German', 'isFavorite': 'true'},
            {'key': 't4', 'original': 'Good morning', 'translated': 'Buenos días', 'fromLang': 'English', 'toLang': 'Spanish', 'isFavorite': 'false'},
            {'key': 't5', 'original': 'How are you?', 'translated': 'Comment allez-vous?', 'fromLang': 'English', 'toLang': 'French', 'isFavorite': 'false'},
          ]),
        ],
        [
          {'src': '.original', 'dst': 'phrase-original', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.translated', 'dst': 'phrase-translated', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.fromLang', 'dst': 'phrase-from', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.toLang', 'dst': 'phrase-to', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'phrase-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Translate', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('phrases-list', 'each', {
              'src': 'phrases',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('phrase-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('phrase-original', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('phrase-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('phrase-translated', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('phrase-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('phrase-from', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('phrase-to', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _wikiApp => _doc(
        [
          _listCell('articles', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'summary', 'ty': 'str'}, {'name': 'readTime', 'ty': 'str'}, {'name': 'isBookmarked', 'ty': 'str'}], [
            {'key': 'w1', 'title': 'Quantum Computing', 'category': 'Technology', 'summary': 'The study of computation systems that use quantum phenomena', 'readTime': '8 min', 'isBookmarked': 'true'},
            {'key': 'w2', 'title': 'Renaissance Art', 'category': 'History', 'summary': 'A period of European cultural, artistic, and economic rebirth', 'readTime': '12 min', 'isBookmarked': 'false'},
            {'key': 'w3', 'title': 'Climate Change', 'category': 'Science', 'summary': 'Long-term shifts in global temperatures and weather patterns', 'readTime': '10 min', 'isBookmarked': 'true'},
            {'key': 'w4', 'title': 'Ancient Rome', 'category': 'History', 'summary': 'A civilization that began on the Italian Peninsula', 'readTime': '15 min', 'isBookmarked': 'false'},
            {'key': 'w5', 'title': 'Machine Learning', 'category': 'Technology', 'summary': 'A subset of AI that enables systems to learn from data', 'readTime': '9 min', 'isBookmarked': 'true'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'article-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'article-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.summary', 'dst': 'article-summary', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.readTime', 'dst': 'article-readtime', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isBookmarked', 'dst': 'article-bookmark', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Wiki', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('articles-list', 'each', {
              'src': 'articles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('article-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('article-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('article-bookmark', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('article-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('article-summary', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('article-readtime', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _workoutPlannerApp => _doc(
        [
          _listCell('workouts', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'exercises', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}], [
            {'key': 'wp1', 'name': 'Upper Body', 'type': 'Strength', 'duration': '45 min', 'exercises': '8 exercises', 'completed': 'true'},
            {'key': 'wp2', 'name': 'HIIT Cardio', 'type': 'Cardio', 'duration': '30 min', 'exercises': '12 exercises', 'completed': 'false'},
            {'key': 'wp3', 'name': 'Leg Day', 'type': 'Strength', 'duration': '50 min', 'exercises': '10 exercises', 'completed': 'false'},
            {'key': 'wp4', 'name': 'Yoga Flow', 'type': 'Flexibility', 'duration': '60 min', 'exercises': '15 exercises', 'completed': 'true'},
            {'key': 'wp5', 'name': 'Core Blast', 'type': 'Core', 'duration': '20 min', 'exercises': '6 exercises', 'completed': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'workout-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'workout-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'workout-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.exercises', 'dst': 'workout-exercises', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'workout-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Workouts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('workouts-list', 'each', {
              'src': 'workouts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('workout-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('workout-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('workout-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('workout-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('workout-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('workout-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('workout-exercises', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );


  static Map<String, dynamic> get _budgetTrackerApp => _doc(
        [
          _listCell('expenses', [{'name': 'key', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'description', 'ty': 'str'}, {'name': 'amount', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'isRecurring', 'ty': 'str'}], [
            {'key': 'bt1', 'category': 'Housing', 'description': 'Monthly Rent', 'amount': '\\,500', 'date': 'Jan 1', 'isRecurring': 'true'},
            {'key': 'bt2', 'category': 'Food', 'description': 'Groceries', 'amount': '\', 'date': 'Jan 5', 'isRecurring': 'true'},
            {'key': 'bt3', 'category': 'Transport', 'description': 'Gas', 'amount': '\ ', 'date': 'Jan 8', 'isRecurring': 'false'},
            {'key': 'bt4', 'category': 'Entertainment', 'description': 'Streaming Services', 'amount': '\', 'date': 'Jan 10', 'isRecurring': 'true'},
            {'key': 'bt5', 'category': 'Utilities', 'description': 'Electric Bill', 'amount': '\', 'date': 'Jan 15', 'isRecurring': 'true'},
          ]),
        ],
        [
          {'src': '.category', 'dst': 'expense-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.description', 'dst': 'expense-description', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.amount', 'dst': 'expense-amount', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'expense-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isRecurring', 'dst': 'expense-recurring', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Budget', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('expenses-list', 'each', {
              'src': 'expenses',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('expense-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('expense-category', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('expense-amount', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('expense-description', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('expense-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('expense-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('expense-recurring', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _clockApp => _doc(
        [
          _listCell('timezones', [{'name': 'key', 'ty': 'str'}, {'name': 'city', 'ty': 'str'}, {'name': 'timezone', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'offset', 'ty': 'str'}, {'name': 'isHome', 'ty': 'str'}], [
            {'key': 'cl1', 'city': 'New York', 'timezone': 'EST', 'time': '10:30 AM', 'offset': 'UTC-5', 'isHome': 'true'},
            {'key': 'cl2', 'city': 'London', 'timezone': 'GMT', 'time': '3:30 PM', 'offset': 'UTC+0', 'isHome': 'false'},
            {'key': 'cl3', 'city': 'Tokyo', 'timezone': 'JST', 'time': '12:30 AM', 'offset': 'UTC+9', 'isHome': 'false'},
            {'key': 'cl4', 'city': 'Sydney', 'timezone': 'AEST', 'time': '2:30 AM', 'offset': 'UTC+11', 'isHome': 'false'},
            {'key': 'cl5', 'city': 'Dubai', 'timezone': 'GST', 'time': '7:30 PM', 'offset': 'UTC+4', 'isHome': 'false'},
          ]),
        ],
        [
          {'src': '.city', 'dst': 'clock-city', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.timezone', 'dst': 'clock-timezone', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'clock-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.offset', 'dst': 'clock-offset', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isHome', 'dst': 'clock-home', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'World Clock', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('timezones-list', 'each', {
              'src': 'timezones',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('clock-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('clock-city', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('clock-home', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('clock-time', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('clock-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('clock-timezone', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('clock-offset', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _barcodeScannerApp => _doc(
        [
          _listCell('scans', [{'name': 'key', 'ty': 'str'}, {'name': 'product', 'ty': 'str'}, {'name': 'barcode', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'scanDate', 'ty': 'str'}], [
            {'key': 'bc1', 'product': 'Organic Milk', 'barcode': '012345678901', 'category': 'Dairy', 'price': '4.99', 'scanDate': 'Jan 20'},
            {'key': 'bc2', 'product': 'Whole Wheat Bread', 'barcode': '098765432109', 'category': 'Bakery', 'price': '3.49', 'scanDate': 'Jan 18'},
            {'key': 'bc3', 'product': 'Free Range Eggs', 'barcode': '054321678901', 'category': 'Dairy', 'price': '5.99', 'scanDate': 'Jan 15'},
            {'key': 'bc4', 'product': 'Almond Butter', 'barcode': '011223344556', 'category': 'Pantry', 'price': '8.99', 'scanDate': 'Jan 12'},
            {'key': 'bc5', 'product': 'Greek Yogurt', 'barcode': '066778899001', 'category': 'Dairy', 'price': '2.49', 'scanDate': 'Jan 10'},
          ]),
        ],
        [
          {'src': '.product', 'dst': 'scan-product', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.barcode', 'dst': 'scan-barcode', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'scan-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'scan-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.scanDate', 'dst': 'scan-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Scanner', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('scans-list', 'each', {
              'src': 'scans',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('scan-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('scan-product', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('scan-price', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('scan-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('scan-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('scan-barcode', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('scan-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _passwordManagerApp => _doc(
        [
          _listCell('passwords', [{'name': 'key', 'ty': 'str'}, {'name': 'site', 'ty': 'str'}, {'name': 'username', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'strength', 'ty': 'str'}, {'name': 'lastChanged', 'ty': 'str'}], [
            {'key': 'pw1', 'site': 'Google', 'username': 'user@gmail.com', 'category': 'Email', 'strength': 'Strong', 'lastChanged': 'Jan 20'},
            {'key': 'pw2', 'site': 'GitHub', 'username': 'devuser', 'category': 'Developer', 'strength': 'Strong', 'lastChanged': 'Jan 18'},
            {'key': 'pw3', 'site': 'Netflix', 'username': 'viewer@email.com', 'category': 'Entertainment', 'strength': 'Medium', 'lastChanged': 'Jan 15'},
            {'key': 'pw4', 'site': 'Bank of America', 'username': 'account123', 'category': 'Finance', 'strength': 'Strong', 'lastChanged': 'Jan 12'},
            {'key': 'pw5', 'site': 'Amazon', 'username': 'shopper@email.com', 'category': 'Shopping', 'strength': 'Weak', 'lastChanged': 'Jan 10'},
          ]),
        ],
        [
          {'src': '.site', 'dst': 'pw-site', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.username', 'dst': 'pw-username', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'pw-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.strength', 'dst': 'pw-strength', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastChanged', 'dst': 'pw-changed', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Passwords', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('passwords-list', 'each', {
              'src': 'passwords',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pw-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pw-site', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pw-strength', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pw-username', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pw-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pw-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('pw-changed', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _rssReaderApp => _doc(
        [
          _listCell('feeds', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'source', 'ty': 'str'}, {'name': 'summary', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'isRead', 'ty': 'str'}], [
            {'key': 'rss1', 'title': 'Flutter 3.0 Released', 'source': 'Google Dev Blog', 'summary': 'Major new features for cross-platform development', 'time': '2 hours ago', 'isRead': 'false'},
            {'key': 'rss2', 'title': 'AI in Mobile Apps', 'source': 'TechCrunch', 'summary': 'How artificial intelligence is transforming mobile experiences', 'time': '5 hours ago', 'isRead': 'true'},
            {'key': 'rss3', 'title': 'The Future of Web Development', 'source': 'Smashing Magazine', 'summary': 'Emerging trends and technologies shaping the web', 'time': '1 day ago', 'isRead': 'false'},
            {'key': 'rss4', 'title': 'Design Systems at Scale', 'source': 'UX Collective', 'summary': 'Building and maintaining design systems for large teams', 'time': '2 days ago', 'isRead': 'true'},
            {'key': 'rss5', 'title': 'Cloud Computing Trends', 'source': 'AWS Blog', 'summary': 'Latest developments in cloud infrastructure and services', 'time': '3 days ago', 'isRead': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'feed-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.source', 'dst': 'feed-source', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.summary', 'dst': 'feed-summary', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'feed-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isRead', 'dst': 'feed-read', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Feed', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('feeds-list', 'each', {
              'src': 'feeds',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('feed-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('feed-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('feed-read', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('feed-source', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('feed-summary', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('feed-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _focusApp => _doc(
        [
          _listCell('sessions', [{'name': 'key', 'ty': 'str'}, {'name': 'task', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'distractions', 'ty': 'str'}, {'name': 'completed', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}], [
            {'key': 'fc1', 'task': 'Write blog post', 'duration': '45 min', 'distractions': '2', 'completed': 'true', 'date': 'Jan 20'},
            {'key': 'fc2', 'task': 'Code review', 'duration': '30 min', 'distractions': '5', 'completed': 'true', 'date': 'Jan 19'},
            {'key': 'fc3', 'task': 'Design mockups', 'duration': '60 min', 'distractions': '1', 'completed': 'true', 'date': 'Jan 18'},
            {'key': 'fc4', 'task': 'Read research paper', 'duration': '25 min', 'distractions': '8', 'completed': 'false', 'date': 'Jan 17'},
            {'key': 'fc5', 'task': 'Practice coding', 'duration': '50 min', 'distractions': '3', 'completed': 'true', 'date': 'Jan 16'},
          ]),
        ],
        [
          {'src': '.task', 'dst': 'session-task', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'session-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.distractions', 'dst': 'session-distractions', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.completed', 'dst': 'session-status', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'session-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Focus', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sessions-list', 'each', {
              'src': 'sessions',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('session-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('session-task', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('session-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('session-duration', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('session-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('session-distractions', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('session-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _documentScannerApp => _doc(
        [
          _listCell('documents', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'pages', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}], [
            {'key': 'ds1', 'name': 'Contract Agreement', 'type': 'PDF', 'pages': '5 pages', 'size': '2.3 MB', 'date': 'Jan 20'},
            {'key': 'ds2', 'name': 'Receipt - Grocery', 'type': 'Image', 'pages': '1 page', 'size': '0.5 MB', 'date': 'Jan 18'},
            {'key': 'ds3', 'name': 'Business Card', 'type': 'Image', 'pages': '1 page', 'size': '0.3 MB', 'date': 'Jan 15'},
            {'key': 'ds4', 'name': 'Tax Document 2023', 'type': 'PDF', 'pages': '12 pages', 'size': '5.1 MB', 'date': 'Jan 12'},
            {'key': 'ds5', 'name': 'Medical Records', 'type': 'PDF', 'pages': '8 pages', 'size': '3.7 MB', 'date': 'Jan 10'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'doc-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'doc-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.pages', 'dst': 'doc-pages', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'doc-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'doc-date', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Documents', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('documents-list', 'each', {
              'src': 'documents',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('doc-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('doc-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('doc-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('doc-pages', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('doc-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('doc-size', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('doc-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _ebookReaderApp => _doc(
        [
          _listCell('books', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'author', 'ty': 'str'}, {'name': 'progress', 'ty': 'str'}, {'name': 'pages', 'ty': 'str'}, {'name': 'lastRead', 'ty': 'str'}], [
            {'key': 'eb1', 'title': 'The Great Gatsby', 'author': 'F. Scott Fitzgerald', 'progress': '65%', 'pages': '180 pages', 'lastRead': 'Jan 20'},
            {'key': 'eb2', 'title': '1984', 'author': 'George Orwell', 'progress': '30%', 'pages': '328 pages', 'lastRead': 'Jan 18'},
            {'key': 'eb3', 'title': 'To Kill a Mockingbird', 'author': 'Harper Lee', 'progress': '100%', 'pages': '281 pages', 'lastRead': 'Jan 15'},
            {'key': 'eb4', 'title': 'Pride and Prejudice', 'author': 'Jane Austen', 'progress': '45%', 'pages': '432 pages', 'lastRead': 'Jan 12'},
            {'key': 'eb5', 'title': 'The Catcher in the Rye', 'author': 'J.D. Salinger', 'progress': '0%', 'pages': '234 pages', 'lastRead': 'Never'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'book-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.author', 'dst': 'book-author', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.progress', 'dst': 'book-progress', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.pages', 'dst': 'book-pages', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.lastRead', 'dst': 'book-lastread', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'My Books', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('books-list', 'each', {
              'src': 'books',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('book-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('book-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('book-progress', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('book-author', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('book-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('book-pages', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('book-lastread', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _magazineApp => _doc(
        [
          _listCell('issues', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'publication', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'isBookmarked', 'ty': 'str'}], [
            {'key': 'mg1', 'title': 'The Future of AI', 'publication': 'Tech Today', 'date': 'Jan 2024', 'category': 'Technology', 'isBookmarked': 'true'},
            {'key': 'mg2', 'title': 'Sustainable Living', 'publication': 'Green World', 'date': 'Dec 2023', 'category': 'Lifestyle', 'isBookmarked': 'false'},
            {'key': 'mg3', 'title': 'Modern Architecture', 'publication': 'Design Weekly', 'date': 'Jan 2024', 'category': 'Design', 'isBookmarked': 'true'},
            {'key': 'mg4', 'title': 'Space Exploration', 'publication': 'Science Now', 'date': 'Nov 2023', 'category': 'Science', 'isBookmarked': 'false'},
            {'key': 'mg5', 'title': 'Culinary Arts', 'publication': 'Food & Culture', 'date': 'Jan 2024', 'category': 'Food', 'isBookmarked': 'true'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'issue-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.publication', 'dst': 'issue-publication', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'issue-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'issue-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isBookmarked', 'dst': 'issue-bookmark', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Magazines', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('issues-list', 'each', {
              'src': 'issues',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('issue-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('issue-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('issue-bookmark', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('issue-publication', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('issue-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('issue-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('issue-category', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _radioApp => _doc(
        [
          _listCell('stations', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'genre', 'ty': 'str'}, {'name': 'frequency', 'ty': 'str'}, {'name': 'listeners', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'rd1', 'name': 'Jazz FM', 'genre': 'Jazz', 'frequency': '89.1 MHz', 'listeners': '12K', 'isFavorite': 'true'},
            {'key': 'rd2', 'name': 'Rock Radio', 'genre': 'Rock', 'frequency': '92.5 MHz', 'listeners': '25K', 'isFavorite': 'false'},
            {'key': 'rd3', 'name': 'Classical Wave', 'genre': 'Classical', 'frequency': '95.3 MHz', 'listeners': '8K', 'isFavorite': 'true'},
            {'key': 'rd4', 'name': 'Pop Hits', 'genre': 'Pop', 'frequency': '101.7 MHz', 'listeners': '45K', 'isFavorite': 'false'},
            {'key': 'rd5', 'name': 'News Talk', 'genre': 'News', 'frequency': '104.5 MHz', 'listeners': '18K', 'isFavorite': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'station-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.genre', 'dst': 'station-genre', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.frequency', 'dst': 'station-frequency', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.listeners', 'dst': 'station-listeners', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'station-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Radio', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('stations-list', 'each', {
              'src': 'stations',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('station-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('station-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('station-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('station-genre', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('station-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('station-frequency', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('station-listeners', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _liveStreamingApp => _doc(
        [
          _listCell('streams', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'streamer', 'ty': 'str'}, {'name': 'viewers', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'isLive', 'ty': 'str'}], [
            {'key': 'ls1', 'title': 'Gaming Marathon', 'streamer': 'ProGamer123', 'viewers': '12.5K', 'category': 'Gaming', 'isLive': 'true'},
            {'key': 'ls2', 'title': 'Cooking Show', 'streamer': 'ChefMaster', 'viewers': '8.2K', 'category': 'Food', 'isLive': 'true'},
            {'key': 'ls3', 'title': 'Music Jam Session', 'streamer': 'MusicLover', 'viewers': '5.1K', 'category': 'Music', 'isLive': 'false'},
            {'key': 'ls4', 'title': 'Tech Talk', 'streamer': 'TechGuru', 'viewers': '15.3K', 'category': 'Technology', 'isLive': 'true'},
            {'key': 'ls5', 'title': 'Art Tutorial', 'streamer': 'ArtistPro', 'viewers': '3.7K', 'category': 'Art', 'isLive': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'stream-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.streamer', 'dst': 'stream-streamer', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.viewers', 'dst': 'stream-viewers', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'stream-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isLive', 'dst': 'stream-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Live Streams', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('streams-list', 'each', {
              'src': 'streams',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('stream-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('stream-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('stream-status', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('stream-streamer', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('stream-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('stream-viewers', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('stream-category', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _webinarApp => _doc(
        [
          _listCell('webinars', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'presenter', 'ty': 'str'}, {'name': 'attendees', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'isUpcoming', 'ty': 'str'}], [
            {'key': 'wn1', 'title': 'AI in Healthcare', 'presenter': 'Dr. Sarah Chen', 'attendees': '250', 'date': 'Jan 25', 'isUpcoming': 'true'},
            {'key': 'wn2', 'title': 'Future of Work', 'presenter': 'Mark Johnson', 'attendees': '180', 'date': 'Jan 28', 'isUpcoming': 'true'},
            {'key': 'wn3', 'title': 'Sustainable Tech', 'presenter': 'Lisa Park', 'attendees': '320', 'date': 'Feb 1', 'isUpcoming': 'true'},
            {'key': 'wn4', 'title': 'Data Privacy', 'presenter': 'James Wilson', 'attendees': '150', 'date': 'Feb 5', 'isUpcoming': 'false'},
            {'key': 'wn5', 'title': 'Cloud Computing', 'presenter': 'Anna Lee', 'attendees': '200', 'date': 'Feb 10', 'isUpcoming': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'webinar-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.presenter', 'dst': 'webinar-presenter', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.attendees', 'dst': 'webinar-attendees', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'webinar-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isUpcoming', 'dst': 'webinar-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Webinars', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('webinars-list', 'each', {
              'src': 'webinars',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('webinar-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('webinar-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('webinar-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('webinar-presenter', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('webinar-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('webinar-attendees', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('webinar-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _conferenceApp => _doc(
        [
          _listCell('conferences', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'location', 'ty': 'str'}, {'name': 'date', 'ty': 'str'}, {'name': 'attendees', 'ty': 'str'}, {'name': 'isRegistered', 'ty': 'str'}], [
            {'key': 'cf1', 'name': 'Tech Summit 2024', 'location': 'San Francisco', 'date': 'Mar 15-17', 'attendees': '5,000', 'isRegistered': 'true'},
            {'key': 'cf2', 'name': 'Design Conference', 'location': 'New York', 'date': 'Apr 20-22', 'attendees': '2,500', 'isRegistered': 'false'},
            {'key': 'cf3', 'name': 'AI World Forum', 'location': 'London', 'date': 'May 10-12', 'attendees': '3,200', 'isRegistered': 'true'},
            {'key': 'cf4', 'name': 'Startup Expo', 'location': 'Berlin', 'date': 'Jun 5-7', 'attendees': '1,800', 'isRegistered': 'false'},
            {'key': 'cf5', 'name': 'Cloud Computing Conf', 'location': 'Tokyo', 'date': 'Jul 18-20', 'attendees': '4,100', 'isRegistered': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'conf-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.location', 'dst': 'conf-location', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.date', 'dst': 'conf-date', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.attendees', 'dst': 'conf-attendees', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isRegistered', 'dst': 'conf-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Conferences', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('conferences-list', 'each', {
              'src': 'conferences',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('conf-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('conf-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('conf-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('conf-location', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('conf-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('conf-date', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('conf-attendees', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _meetingApp => _doc(
        [
          _listCell('meetings', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'organizer', 'ty': 'str'}, {'name': 'time', 'ty': 'str'}, {'name': 'participants', 'ty': 'str'}, {'name': 'isUpcoming', 'ty': 'str'}], [
            {'key': 'mt1', 'title': 'Weekly Standup', 'organizer': 'Sarah Chen', 'time': '9:00 AM', 'participants': '8', 'isUpcoming': 'true'},
            {'key': 'mt2', 'title': 'Product Review', 'organizer': 'Mike Johnson', 'time': '2:00 PM', 'participants': '12', 'isUpcoming': 'true'},
            {'key': 'mt3', 'title': 'Design Sync', 'organizer': 'Lisa Park', 'time': '11:00 AM', 'participants': '6', 'isUpcoming': 'false'},
            {'key': 'mt4', 'title': 'Client Call', 'organizer': 'James Wilson', 'time': '3:30 PM', 'participants': '4', 'isUpcoming': 'true'},
            {'key': 'mt5', 'title': 'Team Lunch', 'organizer': 'Anna Lee', 'time': '12:30 PM', 'participants': '15', 'isUpcoming': 'false'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'meeting-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.organizer', 'dst': 'meeting-organizer', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.time', 'dst': 'meeting-time', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.participants', 'dst': 'meeting-participants', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isUpcoming', 'dst': 'meeting-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Meetings', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('meetings-list', 'each', {
              'src': 'meetings',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('meeting-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('meeting-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('meeting-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('meeting-organizer', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('meeting-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('meeting-time', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('meeting-participants', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _nutritionApp => _doc(
        [
          _listCell('meals', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'carbs', 'ty': 'str'}, {'name': 'fat', 'ty': 'str'}], [
            {'key': 'nt1', 'name': 'Grilled Chicken Salad', 'calories': '350', 'protein': '35g', 'carbs': '15g', 'fat': '12g'},
            {'key': 'nt2', 'name': 'Oatmeal with Berries', 'calories': '280', 'protein': '10g', 'carbs': '45g', 'fat': '6g'},
            {'key': 'nt3', 'name': 'Salmon with Vegetables', 'calories': '420', 'protein': '40g', 'carbs': '20g', 'fat': '18g'},
            {'key': 'nt4', 'name': 'Greek Yogurt Parfait', 'calories': '220', 'protein': '20g', 'carbs': '30g', 'fat': '5g'},
            {'key': 'nt5', 'name': 'Avocado Toast', 'calories': '310', 'protein': '12g', 'carbs': '35g', 'fat': '15g'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'meal-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'meal-calories', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'meal-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.carbs', 'dst': 'meal-carbs', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.fat', 'dst': 'meal-fat', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Nutrition', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('meals-list', 'each', {
              'src': 'meals',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('meal-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('meal-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('meal-calories', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('meal-protein', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('meal-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('meal-carbs', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('meal-fat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _dietApp => _doc(
        [
          _listCell('diets', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'goal', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'difficulty', 'ty': 'str'}, {'name': 'isActive', 'ty': 'str'}], [
            {'key': 'dt1', 'name': 'Keto Diet', 'goal': 'Weight Loss', 'duration': '30 days', 'difficulty': 'Hard', 'isActive': 'true'},
            {'key': 'dt2', 'name': 'Mediterranean', 'goal': 'Heart Health', 'duration': 'Ongoing', 'difficulty': 'Easy', 'isActive': 'false'},
            {'key': 'dt3', 'name': 'Intermittent Fasting', 'goal': 'Weight Loss', 'duration': '16:8 schedule', 'difficulty': 'Medium', 'isActive': 'true'},
            {'key': 'dt4', 'name': 'Plant Based', 'goal': 'Sustainability', 'duration': 'Ongoing', 'difficulty': 'Medium', 'isActive': 'false'},
            {'key': 'dt5', 'name': 'Paleo Diet', 'goal': 'Whole Foods', 'duration': '21 days', 'difficulty': 'Hard', 'isActive': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'diet-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.goal', 'dst': 'diet-goal', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'diet-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.difficulty', 'dst': 'diet-difficulty', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isActive', 'dst': 'diet-status', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Diets', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('diets-list', 'each', {
              'src': 'diets',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('diet-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('diet-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('diet-status', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('diet-goal', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('diet-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('diet-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('diet-difficulty', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _smoothieApp => _doc(
        [
          _listCell('smoothies', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'ingredients', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}, {'name': 'prepTime', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'sm1', 'name': 'Berry Blast', 'ingredients': 'Mixed berries, banana, yogurt', 'calories': '220', 'prepTime': '5 min', 'isFavorite': 'true'},
            {'key': 'sm2', 'name': 'Green Machine', 'ingredients': 'Spinach, banana, almond milk', 'calories': '180', 'prepTime': '4 min', 'isFavorite': 'false'},
            {'key': 'sm3', 'name': 'Tropical Paradise', 'ingredients': 'Mango, pineapple, coconut milk', 'calories': '250', 'prepTime': '6 min', 'isFavorite': 'true'},
            {'key': 'sm4', 'name': 'Protein Power', 'ingredients': 'Peanut butter, banana, protein powder', 'calories': '320', 'prepTime': '5 min', 'isFavorite': 'false'},
            {'key': 'sm5', 'name': 'Chocolate Dream', 'ingredients': 'Cocoa, banana, almond butter', 'calories': '280', 'prepTime': '4 min', 'isFavorite': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'smoothie-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.ingredients', 'dst': 'smoothie-ingredients', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'smoothie-calories', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.prepTime', 'dst': 'smoothie-prep', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'smoothie-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Smoothies', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('smoothies-list', 'each', {
              'src': 'smoothies',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('smoothie-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('smoothie-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('smoothie-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('smoothie-ingredients', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('smoothie-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('smoothie-calories', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0'}}),
                      _n('smoothie-prep', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _coffeeApp => _doc(
        [
          _listCell('drinks', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'cf1', 'name': 'Cappuccino', 'type': 'Espresso', 'size': 'Medium', 'price': '4.50', 'isFavorite': 'true'},
            {'key': 'cf2', 'name': 'Latte', 'type': 'Espresso', 'size': 'Large', 'price': '5.00', 'isFavorite': 'false'},
            {'key': 'cf3', 'name': 'Cold Brew', 'type': 'Cold Coffee', 'size': 'Medium', 'price': '4.00', 'isFavorite': 'true'},
            {'key': 'cf4', 'name': 'Mocha', 'type': 'Espresso', 'size': 'Small', 'price': '4.75', 'isFavorite': 'false'},
            {'key': 'cf5', 'name': 'Americano', 'type': 'Espresso', 'size': 'Large', 'price': '3.50', 'isFavorite': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'drink-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'drink-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'drink-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'drink-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'drink-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Coffee', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('drinks-list', 'each', {
              'src': 'drinks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('drink-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('drink-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('drink-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('drink-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('drink-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('drink-size', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('drink-price', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _teaApp => _doc(
        [
          _listCell('teas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'caffeine', 'ty': 'str'}, {'name': 'brewTime', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'te1', 'name': 'Green Tea', 'type': 'Green', 'caffeine': 'Low', 'brewTime': '2-3 min', 'isFavorite': 'true'},
            {'key': 'te2', 'name': 'Earl Grey', 'type': 'Black', 'caffeine': 'Medium', 'brewTime': '3-5 min', 'isFavorite': 'false'},
            {'key': 'te3', 'name': 'Chamomile', 'type': 'Herbal', 'caffeine': 'None', 'brewTime': '5-7 min', 'isFavorite': 'true'},
            {'key': 'te4', 'name': 'Oolong', 'type': 'Oolong', 'caffeine': 'Medium', 'brewTime': '3-5 min', 'isFavorite': 'false'},
            {'key': 'te5', 'name': 'Peppermint', 'type': 'Herbal', 'caffeine': 'None', 'brewTime': '5-7 min', 'isFavorite': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'tea-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'tea-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.caffeine', 'dst': 'tea-caffeine', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.brewTime', 'dst': 'tea-brew', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'tea-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tea Collection', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('teas-list', 'each', {
              'src': 'teas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tea-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('tea-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('tea-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('tea-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('tea-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tea-caffeine', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('tea-brew', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _bakeryApp => _doc(
        [
          _listCell('pastries', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'freshness', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bk1', 'name': 'Croissant', 'type': 'Pastry', 'price': '3.50', 'freshness': 'Fresh today', 'isPopular': 'true'},
            {'key': 'bk2', 'name': 'Sourdough Bread', 'type': 'Bread', 'price': '6.00', 'freshness': 'Fresh today', 'isPopular': 'true'},
            {'key': 'bk3', 'name': 'Blueberry Muffin', 'type': 'Muffin', 'price': '2.75', 'freshness': 'Fresh today', 'isPopular': 'false'},
            {'key': 'bk4', 'name': 'Chocolate Cake', 'type': 'Cake', 'price': '4.50', 'freshness': 'Made yesterday', 'isPopular': 'true'},
            {'key': 'bk5', 'name': 'Bagel', 'type': 'Bread', 'price': '2.00', 'freshness': 'Fresh today', 'isPopular': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pastry-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'pastry-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'pastry-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.freshness', 'dst': 'pastry-fresh', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'pastry-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Bakery', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pastries-list', 'each', {
              'src': 'pastries',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pastry-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pastry-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pastry-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pastry-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('pastry-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pastry-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('pastry-fresh', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pizzaApp => _doc(
        [
          _listCell('pizzas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'toppings', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pz1', 'name': 'Margherita', 'toppings': 'Tomato, mozzarella, basil', 'size': 'Medium', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'pz2', 'name': 'Pepperoni', 'toppings': 'Pepperoni, cheese, tomato sauce', 'size': 'Large', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'pz3', 'name': 'Vegetarian', 'toppings': 'Mushrooms, peppers, olives, onions', 'size': 'Medium', 'price': '13.99', 'isPopular': 'false'},
            {'key': 'pz4', 'name': 'Hawaiian', 'toppings': 'Ham, pineapple, cheese', 'size': 'Large', 'price': '15.99', 'isPopular': 'false'},
            {'key': 'pz5', 'name': 'BBQ Chicken', 'toppings': 'Chicken, BBQ sauce, red onions', 'size': 'Large', 'price': '16.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pizza-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.toppings', 'dst': 'pizza-toppings', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'pizza-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'pizza-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'pizza-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pizza', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pizzas-list', 'each', {
              'src': 'pizzas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pizza-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pizza-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pizza-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pizza-toppings', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pizza-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pizza-size', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('pizza-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _sushiApp => _doc(
        [
          _listCell('rolls', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'ingredients', 'ty': 'str'}, {'name': 'pieces', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'su1', 'name': 'California Roll', 'ingredients': 'Crab, avocado, cucumber', 'pieces': '8 pieces', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'su2', 'name': 'Spicy Tuna', 'ingredients': 'Tuna, spicy sauce, cucumber', 'pieces': '6 pieces', 'price': '10.99', 'isPopular': 'true'},
            {'key': 'su3', 'name': 'Salmon Nigiri', 'ingredients': 'Fresh salmon over rice', 'pieces': '4 pieces', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'su4', 'name': 'Dragon Roll', 'ingredients': 'Eel, avocado, cucumber', 'pieces': '8 pieces', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'su5', 'name': 'Rainbow Roll', 'ingredients': 'Assorted fish, avocado, crab', 'pieces': '8 pieces', 'price': '14.99', 'isPopular': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'roll-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.ingredients', 'dst': 'roll-ingredients', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.pieces', 'dst': 'roll-pieces', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'roll-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'roll-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Sushi', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('rolls-list', 'each', {
              'src': 'rolls',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('roll-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('roll-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('roll-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('roll-ingredients', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('roll-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('roll-pieces', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('roll-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _burgerApp => _doc(
        [
          _listCell('burgers', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'toppings', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bg1', 'name': 'Classic Cheeseburger', 'toppings': 'Beef, cheese, lettuce, tomato', 'size': 'Regular', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'bg2', 'name': 'Bacon BBQ', 'toppings': 'Beef, bacon, BBQ sauce, onion rings', 'size': 'Large', 'price': '11.99', 'isPopular': 'true'},
            {'key': 'bg3', 'name': 'Mushroom Swiss', 'toppings': 'Beef, mushrooms, swiss cheese', 'size': 'Regular', 'price': '9.99', 'isPopular': 'false'},
            {'key': 'bg4', 'name': 'Veggie Burger', 'toppings': 'Veggie patty, avocado, sprouts', 'size': 'Regular', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'bg5', 'name': 'Double Stack', 'toppings': 'Double beef, double cheese, pickles', 'size': 'Large', 'price': '13.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'burger-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.toppings', 'dst': 'burger-toppings', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'burger-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'burger-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'burger-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Burgers', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('burgers-list', 'each', {
              'src': 'burgers',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('burger-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('burger-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('burger-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('burger-toppings', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('burger-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('burger-size', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('burger-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _saladApp => _doc(
        [
          _listCell('salads', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'ingredients', 'ty': 'str'}, {'name': 'dressing', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sd1', 'name': 'Caesar Salad', 'ingredients': 'Romaine, croutons, parmesan', 'dressing': 'Caesar', 'calories': '350', 'isPopular': 'true'},
            {'key': 'sd2', 'name': 'Greek Salad', 'ingredients': 'Cucumber, tomato, feta, olives', 'dressing': 'Oregano vinaigrette', 'calories': '280', 'isPopular': 'false'},
            {'key': 'sd3', 'name': 'Cobb Salad', 'ingredients': 'Chicken, bacon, egg, avocado', 'dressing': 'Ranch', 'calories': '450', 'isPopular': 'true'},
            {'key': 'sd4', 'name': 'Caprese', 'ingredients': 'Tomato, mozzarella, basil', 'dressing': 'Balsamic', 'calories': '320', 'isPopular': 'false'},
            {'key': 'sd5', 'name': 'Asian Sesame', 'ingredients': 'Mixed greens, almonds, mandarin', 'dressing': 'Sesame ginger', 'calories': '300', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'salad-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.ingredients', 'dst': 'salad-ingredients', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dressing', 'dst': 'salad-dressing', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'salad-calories', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'salad-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Salads', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('salads-list', 'each', {
              'src': 'salads',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('salad-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('salad-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('salad-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('salad-ingredients', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('salad-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('salad-dressing', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('salad-calories', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _soupApp => _doc(
        [
          _listCell('soups', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'ingredients', 'ty': 'str'}, {'name': 'temperature', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sp1', 'name': 'Tomato Basil', 'ingredients': 'Tomatoes, basil, cream', 'temperature': 'Hot', 'price': '6.99', 'isPopular': 'true'},
            {'key': 'sp2', 'name': 'Chicken Noodle', 'ingredients': 'Chicken, noodles, vegetables', 'temperature': 'Hot', 'price': '7.99', 'isPopular': 'true'},
            {'key': 'sp3', 'name': 'French Onion', 'ingredients': 'Onions, beef broth, cheese', 'temperature': 'Hot', 'price': '8.99', 'isPopular': 'false'},
            {'key': 'sp4', 'name': 'Gazpacho', 'ingredients': 'Tomatoes, cucumber, peppers', 'temperature': 'Cold', 'price': '5.99', 'isPopular': 'false'},
            {'key': 'sp5', 'name': 'Mushroom Cream', 'ingredients': 'Mushrooms, cream, thyme', 'temperature': 'Hot', 'price': '7.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'soup-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.ingredients', 'dst': 'soup-ingredients', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.temperature', 'dst': 'soup-temp', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'soup-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'soup-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Soups', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('soups-list', 'each', {
              'src': 'soups',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('soup-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('soup-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('soup-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('soup-ingredients', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('soup-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('soup-temp', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('soup-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _sandwichApp => _doc(
        [
          _listCell('sandwiches', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'fillings', 'ty': 'str'}, {'name': 'bread', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sw1', 'name': 'Club Sandwich', 'fillings': 'Turkey, bacon, lettuce, tomato', 'bread': 'White', 'price': '9.99', 'isPopular': 'true'},
            {'key': 'sw2', 'name': 'BLT', 'fillings': 'Bacon, lettuce, tomato, mayo', 'bread': 'Sourdough', 'price': '8.49', 'isPopular': 'true'},
            {'key': 'sw3', 'name': 'Reuben', 'fillings': 'Corned beef, sauerkraut, swiss', 'bread': 'Rye', 'price': '10.99', 'isPopular': 'false'},
            {'key': 'sw4', 'name': 'Veggie Delight', 'fillings': 'Avocado, cucumber, sprouts', 'bread': 'Whole wheat', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'sw5', 'name': 'Italian Sub', 'fillings': 'Salami, ham, provolone, peppers', 'bread': 'Italian roll', 'price': '11.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'sandwich-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.fillings', 'dst': 'sandwich-fillings', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.bread', 'dst': 'sandwich-bread', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'sandwich-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'sandwich-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Sandwiches', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sandwiches-list', 'each', {
              'src': 'sandwiches',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('sandwich-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('sandwich-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('sandwich-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('sandwich-fillings', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('sandwich-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('sandwich-bread', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('sandwich-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _tacoApp => _doc(
        [
          _listCell('tacos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'shell', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'tc1', 'name': 'Carne Asada', 'filling': 'Grilled steak, cilantro, onions', 'shell': 'Corn', 'price': '3.99', 'isPopular': 'true'},
            {'key': 'tc2', 'name': 'Al Pastor', 'filling': 'Marinated pork, pineapple, cilantro', 'shell': 'Corn', 'price': '3.49', 'isPopular': 'true'},
            {'key': 'tc3', 'name': 'Fish Taco', 'filling': 'Battered fish, cabbage, lime crema', 'shell': 'Flour', 'price': '4.49', 'isPopular': 'false'},
            {'key': 'tc4', 'name': 'Chicken Tinga', 'filling': 'Shredded chicken, chipotle, avocado', 'shell': 'Corn', 'price': '3.79', 'isPopular': 'true'},
            {'key': 'tc5', 'name': 'Veggie', 'filling': 'Black beans, corn, peppers, cheese', 'shell': 'Flour', 'price': '2.99', 'isPopular': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'taco-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'taco-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.shell', 'dst': 'taco-shell', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'taco-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'taco-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tacos', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tacos-list', 'each', {
              'src': 'tacos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('taco-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('taco-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('taco-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('taco-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('taco-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('taco-shell', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('taco-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _donutApp => _doc(
        [
          _listCell('donuts', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'dn1', 'name': 'Glazed', 'topping': 'Sugar glaze', 'filling': 'None', 'price': '1.99', 'isPopular': 'true'},
            {'key': 'dn2', 'name': 'Chocolate Frosted', 'topping': 'Chocolate frosting', 'filling': 'None', 'price': '2.49', 'isPopular': 'true'},
            {'key': 'dn3', 'name': 'Boston Cream', 'topping': 'Chocolate glaze', 'filling': 'Custard', 'price': '2.99', 'isPopular': 'false'},
            {'key': 'dn4', 'name': 'Jelly Filled', 'topping': 'Powdered sugar', 'filling': 'Strawberry jelly', 'price': '2.79', 'isPopular': 'false'},
            {'key': 'dn5', 'name': 'Maple Bacon', 'topping': 'Maple glaze', 'filling': 'Bacon bits', 'price': '3.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'donut-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'donut-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'donut-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'donut-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'donut-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Donuts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('donuts-list', 'each', {
              'src': 'donuts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('donut-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('donut-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('donut-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('donut-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('donut-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('donut-filling', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('donut-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _friesApp => _doc(
        [
          _listCell('fries', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'fr1', 'name': 'Classic Fries', 'style': 'Straight cut', 'topping': 'Salt', 'size': 'Large', 'isPopular': 'true'},
            {'key': 'fr2', 'name': 'Curly Fries', 'style': 'Spiral cut', 'topping': 'Cajun spice', 'size': 'Medium', 'isPopular': 'true'},
            {'key': 'fr3', 'name': 'Sweet Potato', 'style': 'Waffle cut', 'topping': 'Cinnamon sugar', 'size': 'Medium', 'isPopular': 'false'},
            {'key': 'fr4', 'name': 'Cheese Fries', 'style': 'Straight cut', 'topping': 'Cheddar cheese', 'size': 'Large', 'isPopular': 'true'},
            {'key': 'fr5', 'name': 'Garlic Parmesan', 'style': 'Crinkle cut', 'topping': 'Garlic, parmesan', 'size': 'Medium', 'isPopular': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'fries-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'fries-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'fries-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'fries-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'fries-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Fries', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('fries-list', 'each', {
              'src': 'fries',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('fries-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('fries-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('fries-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('fries-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('fries-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('fries-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('fries-size', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _wingsApp => _doc(
        [
          _listCell('wings', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'flavor', 'ty': 'str'}, {'name': 'heat', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'wg1', 'name': 'Buffalo Wings', 'flavor': 'Classic buffalo', 'heat': 'Medium', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'wg2', 'name': 'Honey BBQ', 'flavor': 'Sweet and smoky', 'heat': 'Mild', 'price': '11.99', 'isPopular': 'true'},
            {'key': 'wg3', 'name': 'Garlic Parmesan', 'flavor': 'Garlic and cheese', 'heat': 'Mild', 'price': '13.49', 'isPopular': 'false'},
            {'key': 'wg4', 'name': 'Ghost Pepper', 'flavor': 'Extremely spicy', 'heat': 'Extreme', 'price': '14.99', 'isPopular': 'false'},
            {'key': 'wg5', 'name': 'Lemon Pepper', 'flavor': 'Citrus and pepper', 'heat': 'Mild', 'price': '12.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'wings-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.flavor', 'dst': 'wings-flavor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.heat', 'dst': 'wings-heat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'wings-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'wings-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Wings', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('wings-list', 'each', {
              'src': 'wings',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('wings-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('wings-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('wings-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('wings-flavor', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('wings-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('wings-heat', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0'}}),
                      _n('wings-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pastaApp => _doc(
        [
          _listCell('pastas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'noodle', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pt1', 'name': 'Spaghetti Bolognese', 'sauce': 'Meat sauce', 'noodle': 'Spaghetti', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'pt2', 'name': 'Fettuccine Alfredo', 'sauce': 'Creamy alfredo', 'noodle': 'Fettuccine', 'price': '13.99', 'isPopular': 'true'},
            {'key': 'pt3', 'name': 'Penne Arrabbiata', 'sauce': 'Spicy tomato', 'noodle': 'Penne', 'price': '12.99', 'isPopular': 'false'},
            {'key': 'pt4', 'name': 'Linguine Carbonara', 'sauce': 'Egg and bacon', 'noodle': 'Linguine', 'price': '15.49', 'isPopular': 'false'},
            {'key': 'pt5', 'name': 'Mac and Cheese', 'sauce': 'Cheddar cheese', 'noodle': 'Elbow macaroni', 'price': '10.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pasta-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'pasta-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.noodle', 'dst': 'pasta-noodle', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'pasta-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'pasta-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pasta', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pastas-list', 'each', {
              'src': 'pastas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pasta-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pasta-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pasta-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pasta-sauce', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pasta-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pasta-noodle', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('pasta-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _steakApp => _doc(
        [
          _listCell('steaks', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'cut', 'ty': 'str'}, {'name': 'doneness', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'st1', 'name': 'Ribeye', 'cut': 'Ribeye', 'doneness': 'Medium rare', 'price': '32.99', 'isPopular': 'true'},
            {'key': 'st2', 'name': 'Filet Mignon', 'cut': 'Tenderloin', 'doneness': 'Medium', 'price': '42.99', 'isPopular': 'true'},
            {'key': 'st3', 'name': 'New York Strip', 'cut': 'Strip loin', 'doneness': 'Medium well', 'price': '28.99', 'isPopular': 'false'},
            {'key': 'st4', 'name': 'T-Bone', 'cut': 'Short loin', 'doneness': 'Rare', 'price': '36.99', 'isPopular': 'false'},
            {'key': 'st5', 'name': 'Sirloin', 'cut': 'Top sirloin', 'doneness': 'Well done', 'price': '24.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'steak-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cut', 'dst': 'steak-cut', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.doneness', 'dst': 'steak-doneness', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'steak-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'steak-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Steaks', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('steaks-list', 'each', {
              'src': 'steaks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('steak-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('steak-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('steak-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('steak-cut', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('steak-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('steak-doneness', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('steak-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _lobsterApp => _doc(
        [
          _listCell('lobsters', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'weight', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'lb1', 'name': 'Whole Lobster', 'style': 'Steamed', 'weight': '1.5 lb', 'price': '34.99', 'isPopular': 'true'},
            {'key': 'lb2', 'name': 'Lobster Tail', 'style': 'Grilled', 'weight': '8 oz', 'price': '28.99', 'isPopular': 'true'},
            {'key': 'lb3', 'name': 'Lobster Roll', 'style': 'New England style', 'weight': '6 oz', 'price': '22.99', 'isPopular': 'false'},
            {'key': 'lb4', 'name': 'Lobster Mac', 'style': 'Baked with cheese', 'weight': '12 oz', 'price': '26.99', 'isPopular': 'false'},
            {'key': 'lb5', 'name': 'Lobster Bisque', 'style': 'Creamy soup', 'weight': '16 oz', 'price': '14.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'lobster-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'lobster-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.weight', 'dst': 'lobster-weight', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'lobster-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'lobster-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Lobster', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('lobsters-list', 'each', {
              'src': 'lobsters',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('lobster-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('lobster-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('lobster-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('lobster-style', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('lobster-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('lobster-weight', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('lobster-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _sakeApp => _doc(
        [
          _listCell('sakes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'region', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sk1', 'name': 'Junmai Daiginjo', 'type': 'Premium', 'region': 'Niigata', 'price': '45.00', 'isPopular': 'true'},
            {'key': 'sk2', 'name': 'Honjozo', 'type': 'Classic', 'region': 'Hyogo', 'price': '28.00', 'isPopular': 'true'},
            {'key': 'sk3', 'name': 'Nigori', 'type': 'Unfiltered', 'region': 'Kyoto', 'price': '32.00', 'isPopular': 'false'},
            {'key': 'sk4', 'name': 'Ginjo', 'type': 'Fragrant', 'region': 'Hiroshima', 'price': '38.00', 'isPopular': 'false'},
            {'key': 'sk5', 'name': 'Tokubetsu', 'type': 'Special', 'region': 'Akita', 'price': '52.00', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'sake-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'sake-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.region', 'dst': 'sake-region', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'sake-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'sake-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Sake', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('sakes-list', 'each', {
              'src': 'sakes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('sake-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('sake-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('sake-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('sake-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('sake-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('sake-region', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('sake-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _ramenApp => _doc(
        [
          _listCell('ramens', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'broth', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'rm1', 'name': 'Tonkotsu Ramen', 'broth': 'Pork bone', 'topping': 'Chashu, egg', 'price': '13.99', 'isPopular': 'true'},
            {'key': 'rm2', 'name': 'Shoyu Ramen', 'broth': 'Soy sauce', 'topping': 'Nori, scallions', 'price': '12.49', 'isPopular': 'true'},
            {'key': 'rm3', 'name': 'Miso Ramen', 'broth': 'Miso', 'topping': 'Corn, butter', 'price': '14.49', 'isPopular': 'false'},
            {'key': 'rm4', 'name': 'Shio Ramen', 'broth': 'Salt', 'topping': 'Bamboo shoots', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'rm5', 'name': 'Spicy Tan Tan', 'broth': 'Sesame spicy', 'topping': 'Ground pork', 'price': '15.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'ramen-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.broth', 'dst': 'ramen-broth', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'ramen-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'ramen-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'ramen-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Ramen', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('ramens-list', 'each', {
              'src': 'ramens',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ramen-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('ramen-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('ramen-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('ramen-broth', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('ramen-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('ramen-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('ramen-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _curryApp => _doc(
        [
          _listCell('curries', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'origin', 'ty': 'str'}, {'name': 'spice', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'cr1', 'name': 'Chicken Tikka Masala', 'origin': 'Indian', 'spice': 'Medium', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'cr2', 'name': 'Japanese Curry', 'origin': 'Japanese', 'spice': 'Mild', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'cr3', 'name': 'Green Curry', 'origin': 'Thai', 'spice': 'Hot', 'price': '13.99', 'isPopular': 'false'},
            {'key': 'cr4', 'name': 'Rogan Josh', 'origin': 'Kashmir', 'spice': 'Medium', 'price': '15.99', 'isPopular': 'false'},
            {'key': 'cr5', 'name': 'Massaman Curry', 'origin': 'Thai', 'spice': 'Mild', 'price': '16.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'curry-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.origin', 'dst': 'curry-origin', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spice', 'dst': 'curry-spice', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'curry-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'curry-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Curry', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('curries-list', 'each', {
              'src': 'curries',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('curry-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('curry-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('curry-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('curry-origin', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('curry-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('curry-spice', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0'}}),
                      _n('curry-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _bbqApp => _doc(
        [
          _listCell('bbq', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'meat', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bq1', 'name': 'Texas Brisket', 'meat': 'Beef brisket', 'sauce': 'Spicy vinegar', 'price': '22.99', 'isPopular': 'true'},
            {'key': 'bq2', 'name': 'Pulled Pork', 'meat': 'Pork shoulder', 'sauce': 'Carolina mustard', 'price': '18.99', 'isPopular': 'true'},
            {'key': 'bq3', 'name': 'Smoked Ribs', 'meat': 'Pork ribs', 'sauce': 'Kansas City sweet', 'price': '24.99', 'isPopular': 'false'},
            {'key': 'bq4', 'name': 'BBQ Chicken', 'meat': 'Half chicken', 'sauce': 'Alabama white', 'price': '16.99', 'isPopular': 'false'},
            {'key': 'bq5', 'name': 'Burnt Ends', 'meat': 'Brisket point', 'sauce': 'Original', 'price': '26.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'bbq-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.meat', 'dst': 'bbq-meat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'bbq-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'bbq-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'bbq-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'BBQ', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('bbq-list', 'each', {
              'src': 'bbq',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('bbq-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('bbq-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('bbq-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('bbq-meat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('bbq-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('bbq-sauce', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('bbq-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pieApp => _doc(
        [
          _listCell('pies', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'crust', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pi1', 'name': 'Apple Pie', 'filling': 'Spiced apples', 'crust': 'Double', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'pi2', 'name': 'Cherry Pie', 'filling': 'Tart cherries', 'crust': 'Lattice', 'price': '9.49', 'isPopular': 'true'},
            {'key': 'pi3', 'name': 'Pecan Pie', 'filling': 'Pecans, caramel', 'crust': 'Single', 'price': '10.99', 'isPopular': 'false'},
            {'key': 'pi4', 'name': 'Pumpkin Pie', 'filling': 'Pumpkin custard', 'crust': 'Graham cracker', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'pi5', 'name': 'Key Lime Pie', 'filling': 'Key lime curd', 'crust': 'Graham cracker', 'price': '9.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pie-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'pie-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.crust', 'dst': 'pie-crust', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'pie-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'pie-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pies', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pies-list', 'each', {
              'src': 'pies',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pie-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pie-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pie-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pie-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pie-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pie-crust', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('pie-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _icecreamApp => _doc(
        [
          _listCell('icecreams', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'flavor', 'ty': 'str'}, {'name': 'serving', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ic1', 'name': 'Vanilla Bean', 'flavor': 'Classic vanilla', 'serving': 'Scoop', 'price': '4.99', 'isPopular': 'true'},
            {'key': 'ic2', 'name': 'Chocolate Fudge', 'flavor': 'Rich chocolate', 'serving': 'Sundae', 'price': '6.99', 'isPopular': 'true'},
            {'key': 'ic3', 'name': 'Strawberry Swirl', 'flavor': 'Strawberry', 'serving': 'Cone', 'price': '5.49', 'isPopular': 'false'},
            {'key': 'ic4', 'name': 'Mint Chip', 'flavor': 'Mint chocolate chip', 'serving': 'Milkshake', 'price': '7.49', 'isPopular': 'false'},
            {'key': 'ic5', 'name': 'Salted Caramel', 'flavor': 'Caramel with sea salt', 'serving': 'Scoop', 'price': '5.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'icecream-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.flavor', 'dst': 'icecream-flavor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.serving', 'dst': 'icecream-serving', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'icecream-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'icecream-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Ice Cream', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('icecreams-list', 'each', {
              'src': 'icecreams',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('icecream-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('icecream-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('icecream-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('icecream-flavor', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('icecream-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('icecream-serving', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('icecream-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _spaApp => _doc(
        [
          _listCell('spaServices', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'category', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sp1', 'name': 'Swedish Massage', 'category': 'Massage', 'duration': '60 min', 'price': '120.00', 'isPopular': 'true'},
            {'key': 'sp2', 'name': 'Hot Stone Therapy', 'category': 'Massage', 'duration': '90 min', 'price': '150.00', 'isPopular': 'true'},
            {'key': 'sp3', 'name': 'Hydrating Facial', 'category': 'Facial', 'duration': '45 min', 'price': '85.00', 'isPopular': 'false'},
            {'key': 'sp4', 'name': 'Aromatherapy', 'category': 'Wellness', 'duration': '30 min', 'price': '65.00', 'isPopular': 'false'},
            {'key': 'sp5', 'name': 'Body Scrub', 'category': 'Body', 'duration': '60 min', 'price': '95.00', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'spa-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.category', 'dst': 'spa-category', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'spa-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'spa-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'spa-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Spa Services', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('spa-list', 'each', {
              'src': 'spaServices',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('spa-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('spa-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('spa-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('spa-category', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('spa-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('spa-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('spa-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _yogaApp => _doc(
        [
          _listCell('classes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'level', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'yg1', 'name': 'Vinyasa Flow', 'style': 'Vinyasa', 'level': 'Intermediate', 'price': '25.00', 'isPopular': 'true'},
            {'key': 'yg2', 'name': 'Hatha Yoga', 'style': 'Hatha', 'level': 'Beginner', 'price': '20.00', 'isPopular': 'true'},
            {'key': 'yg3', 'name': 'Power Yoga', 'style': 'Power', 'level': 'Advanced', 'price': '30.00', 'isPopular': 'false'},
            {'key': 'yg4', 'name': 'Yin Yoga', 'style': 'Yin', 'level': 'All levels', 'price': '22.00', 'isPopular': 'false'},
            {'key': 'yg5', 'name': 'Hot Yoga', 'style': 'Bikram', 'level': 'Intermediate', 'price': '28.00', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'yoga-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'yoga-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.level', 'dst': 'yoga-level', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'yoga-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'yoga-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Yoga Classes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('classes-list', 'each', {
              'src': 'classes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('yoga-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('yoga-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('yoga-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('yoga-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('yoga-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('yoga-level', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('yoga-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _bubbleteaApp => _doc(
        [
          _listCell('teas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'flavor', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bt1', 'name': 'Classic Milk Tea', 'flavor': 'Black tea, milk', 'topping': 'Tapioca pearls', 'price': '5.99', 'isPopular': 'true'},
            {'key': 'bt2', 'name': 'Taro Milk Tea', 'flavor': 'Taro, coconut milk', 'topping': 'Boba', 'price': '6.49', 'isPopular': 'true'},
            {'key': 'bt3', 'name': 'Matcha Latte', 'flavor': 'Matcha, oat milk', 'topping': 'Red bean', 'price': '6.99', 'isPopular': 'false'},
            {'key': 'bt4', 'name': 'Brown Sugar', 'flavor': 'Brown sugar, fresh milk', 'topping': 'Tapioca', 'price': '5.49', 'isPopular': 'true'},
            {'key': 'bt5', 'name': 'Fruit Tea', 'flavor': 'Green tea, passion fruit', 'topping': 'Aloe vera', 'price': '4.99', 'isPopular': 'false'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'tea-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.flavor', 'dst': 'tea-flavor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'tea-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'tea-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'tea-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Bubble Tea', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('teas-list', 'each', {
              'src': 'teas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tea-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('tea-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('tea-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('tea-flavor', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('tea-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tea-topping', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('tea-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _cocktailsApp => _doc(
        [
          _listCell('drinks', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'base', 'ty': 'str'}, {'name': 'mixer', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ck1', 'name': 'Mojito', 'base': 'White rum', 'mixer': 'Lime, mint, soda', 'price': '12.00', 'isPopular': 'true'},
            {'key': 'ck2', 'name': 'Old Fashioned', 'base': 'Bourbon', 'mixer': 'Bitters, sugar, orange', 'price': '14.00', 'isPopular': 'true'},
            {'key': 'ck3', 'name': 'Margarita', 'base': 'Tequila', 'mixer': 'Triple sec, lime', 'price': '11.00', 'isPopular': 'false'},
            {'key': 'ck4', 'name': 'Espresso Martini', 'base': 'Vodka', 'mixer': 'Coffee, Kahlua', 'price': '13.00', 'isPopular': 'false'},
            {'key': 'ck5', 'name': 'Aperol Spritz', 'base': 'Aperol', 'mixer': 'Prosecco, soda', 'price': '10.00', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'cocktail-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.base', 'dst': 'cocktail-base', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.mixer', 'dst': 'cocktail-mixer', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'cocktail-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'cocktail-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Cocktails', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('drinks-list', 'each', {
              'src': 'drinks',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('cocktail-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('cocktail-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('cocktail-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('cocktail-base', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('cocktail-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('cocktail-mixer', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('cocktail-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _wineApp => _doc(
        [
          _listCell('wines', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'varietal', 'ty': 'str'}, {'name': 'region', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'wn1', 'name': 'Cabernet Sauvignon', 'varietal': 'Red', 'region': 'Napa Valley', 'price': '45.00', 'isPopular': 'true'},
            {'key': 'wn2', 'name': 'Chardonnay', 'varietal': 'White', 'region': 'Burgundy', 'price': '38.00', 'isPopular': 'true'},
            {'key': 'wn3', 'name': 'Pinot Noir', 'varietal': 'Red', 'region': 'Oregon', 'price': '42.00', 'isPopular': 'false'},
            {'key': 'wn4', 'name': 'Sauvignon Blanc', 'varietal': 'White', 'region': 'Marlborough', 'price': '32.00', 'isPopular': 'false'},
            {'key': 'wn5', 'name': 'Champagne Brut', 'varietal': 'Sparkling', 'region': 'Champagne', 'price': '65.00', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'wine-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.varietal', 'dst': 'wine-varietal', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.region', 'dst': 'wine-region', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'wine-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'wine-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Wine', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('wines-list', 'each', {
              'src': 'wines',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('wine-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('wine-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('wine-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('wine-varietal', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('wine-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('wine-region', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('wine-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );


  static Map<String, dynamic> get _breakfastApp => _doc(
        [
          _listCell('items', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'side', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bf1', 'name': 'Pancakes', 'type': 'Sweet', 'side': 'Bacon, syrup', 'price': '9.99', 'isPopular': 'true'},
            {'key': 'bf2', 'name': 'Eggs Benedict', 'type': 'Savory', 'side': 'Hash browns', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'bf3', 'name': 'French Toast', 'type': 'Sweet', 'side': 'Fruit, cream', 'price': '10.49', 'isPopular': 'false'},
            {'key': 'bf4', 'name': 'Omelette', 'type': 'Savory', 'side': 'Toast, greens', 'price': '11.49', 'isPopular': 'false'},
            {'key': 'bf5', 'name': 'Avocado Toast', 'type': 'Healthy', 'side': 'Poached egg', 'price': '8.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'breakfast-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'breakfast-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.side', 'dst': 'breakfast-side', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'breakfast-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'breakfast-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Breakfast', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('items-list', 'each', {
              'src': 'items',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('breakfast-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('breakfast-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('breakfast-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('breakfast-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('breakfast-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('breakfast-side', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('breakfast-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _dessertApp => _doc(
        [
          _listCell('desserts', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ds1', 'name': 'Chocolate Cake', 'type': 'Cake', 'topping': 'Frosting, berries', 'price': '7.99', 'isPopular': 'true'},
            {'key': 'ds2', 'name': 'Cheesecake', 'type': 'Cake', 'topping': 'Strawberry sauce', 'price': '6.99', 'isPopular': 'true'},
            {'key': 'ds3', 'name': 'Tiramisu', 'type': 'Italian', 'topping': 'Cocoa, mascarpone', 'price': '8.49', 'isPopular': 'false'},
            {'key': 'ds4', 'name': 'Brownie Sundae', 'type': 'Sundae', 'topping': 'Ice cream, nuts', 'price': '5.99', 'isPopular': 'false'},
            {'key': 'ds5', 'name': 'Creme Brulee', 'type': 'French', 'topping': 'Caramelized sugar', 'price': '9.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'dessert-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'dessert-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'dessert-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'dessert-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'dessert-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Desserts', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('desserts-list', 'each', {
              'src': 'desserts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('dessert-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('dessert-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('dessert-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('dessert-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('dessert-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('dessert-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('dessert-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );


  static Map<String, dynamic> get _phoApp => _doc(
        [
          _listCell('phos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'size', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ph1', 'name': 'Pho Bo', 'protein': 'Beef brisket', 'size': 'Large', 'price': '13.99', 'isPopular': 'true'},
            {'key': 'ph2', 'name': 'Pho Ga', 'protein': 'Chicken', 'size': 'Medium', 'price': '11.99', 'isPopular': 'true'},
            {'key': 'ph3', 'name': 'Pho Tai', 'protein': 'Rare steak', 'size': 'Large', 'price': '14.49', 'isPopular': 'false'},
            {'key': 'ph4', 'name': 'Pho Chay', 'protein': 'Tofu, vegetables', 'size': 'Medium', 'price': '10.99', 'isPopular': 'false'},
            {'key': 'ph5', 'name': 'Pho Dac Biet', 'protein': 'Mixed beef', 'size': 'Large', 'price': '15.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pho-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'pho-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.size', 'dst': 'pho-size', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'pho-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'pho-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pho', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('phos-list', 'each', {
              'src': 'phos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pho-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pho-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pho-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pho-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pho-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pho-size', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('pho-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _burritoApp => _doc(
        [
          _listCell('burritos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'salsa', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'br1', 'name': 'Carne Asada', 'filling': 'Grilled steak, rice, beans', 'salsa': 'Pico de gallo', 'price': '10.99', 'isPopular': 'true'},
            {'key': 'br2', 'name': 'Chicken Burrito', 'filling': 'Shredded chicken, cheese', 'salsa': 'Green salsa', 'price': '9.49', 'isPopular': 'true'},
            {'key': 'br3', 'name': 'Bean & Cheese', 'filling': 'Black beans, rice, cheese', 'salsa': 'Mild red', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'br4', 'name': 'California', 'filling': 'Carne asada, fries, cheese', 'salsa': 'Guacamole', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'br5', 'name': 'Fish Burrito', 'filling': 'Battered fish, cabbage', 'salsa': 'Chipotle crema', 'price': '10.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'burrito-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'burrito-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.salsa', 'dst': 'burrito-salsa', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'burrito-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'burrito-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Burritos', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('burritos-list', 'each', {
              'src': 'burritos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('burrito-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('burrito-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('burrito-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('burrito-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('burrito-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('burrito-salsa', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('burrito-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pokeApp => _doc(
        [
          _listCell('bowls', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'fish', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pk1', 'name': 'Ahi Poke', 'fish': 'Ahi tuna', 'sauce': 'Shoyu, sesame', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'pk2', 'name': 'Salmon Poke', 'fish': 'Atlantic salmon', 'sauce': 'Spicy mayo', 'price': '13.49', 'isPopular': 'true'},
            {'key': 'pk3', 'name': 'Shrimp Poke', 'fish': 'Shrimp', 'sauce': 'Ponzu, cucumber', 'price': '12.99', 'isPopular': 'false'},
            {'key': 'pk4', 'name': 'Tofu Poke', 'fish': 'Tofu, firm', 'sauce': 'Ginger, scallion', 'price': '11.49', 'isPopular': 'false'},
            {'key': 'pk5', 'name': 'Mix Bowl', 'fish': 'Ahi & salmon', 'sauce': 'House special', 'price': '15.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'poke-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.fish', 'dst': 'poke-fish', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'poke-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'poke-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'poke-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Poke', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('bowls-list', 'each', {
              'src': 'bowls',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('poke-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('poke-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('poke-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('poke-fish', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('poke-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('poke-sauce', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('poke-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _bagelApp => _doc(
        [
          _listCell('bagels', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'schmear', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bg1', 'name': 'Everything', 'type': 'Classic', 'schmear': 'Cream cheese', 'price': '3.99', 'isPopular': 'true'},
            {'key': 'bg2', 'name': 'Sesame Seed', 'type': 'Toasted', 'schmear': 'Butter', 'price': '3.49', 'isPopular': 'true'},
            {'key': 'bg3', 'name': 'Cinnamon Raisin', 'type': 'Sweet', 'schmear': 'Honey walnut', 'price': '4.29', 'isPopular': 'false'},
            {'key': 'bg4', 'name': 'Salt', 'type': 'New York', 'schmear': 'Lox spread', 'price': '4.99', 'isPopular': 'false'},
            {'key': 'bg5', 'name': 'Poppy Seed', 'type': 'Baked', 'schmear': 'Strawberry cream', 'price': '3.79', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'bagel-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'bagel-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.schmear', 'dst': 'bagel-schmear', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'bagel-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'bagel-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Bagels', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('bagels-list', 'each', {
              'src': 'bagels',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('bagel-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('bagel-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('bagel-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('bagel-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('bagel-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('bagel-schmear', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('bagel-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _dumplingsApp => _doc(
        [
          _listCell('dumplings', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'dm1', 'name': 'Pork Gyoza', 'filling': 'Pork, cabbage', 'style': 'Pan-fried', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'dm2', 'name': 'Shumai', 'filling': 'Shrimp, pork', 'style': 'Steamed', 'price': '7.99', 'isPopular': 'true'},
            {'key': 'dm3', 'name': 'Xiao Long Bao', 'filling': 'Pork, soup', 'style': 'Steamed', 'price': '9.49', 'isPopular': 'false'},
            {'key': 'dm4', 'name': 'Potstickers', 'filling': 'Chicken, vegetable', 'style': 'Pan-fried', 'price': '8.49', 'isPopular': 'false'},
            {'key': 'dm5', 'name': 'Mandu', 'filling': 'Beef, tofu', 'style': 'Fried', 'price': '7.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'dumpling-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'dumpling-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'dumpling-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'dumpling-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'dumpling-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Dumplings', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('dumplings-list', 'each', {
              'src': 'dumplings',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('dumpling-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('dumpling-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('dumpling-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('dumpling-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('dumpling-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('dumpling-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('dumpling-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _waffleApp => _doc(
        [
          _listCell('waffles', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'wf1', 'name': 'Belgian Waffle', 'style': 'Classic', 'topping': 'Whipped cream, berries', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'wf2', 'name': 'Chicken & Waffles', 'style': 'Savory', 'topping': 'Maple syrup, butter', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'wf3', 'name': 'Strawberry Delight', 'style': 'Sweet', 'topping': 'Fresh strawberries', 'price': '9.49', 'isPopular': 'false'},
            {'key': 'wf4', 'name': 'Chocolate Chip', 'style': 'Indulgent', 'topping': 'Chocolate sauce', 'price': '9.99', 'isPopular': 'false'},
            {'key': 'wf5', 'name': 'Red Velvet', 'style': 'Southern', 'topping': 'Cream cheese frosting', 'price': '10.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'waffle-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'waffle-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'waffle-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'waffle-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'waffle-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Waffles', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('waffles-list', 'each', {
              'src': 'waffles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('waffle-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('waffle-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('waffle-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('waffle-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('waffle-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('waffle-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('waffle-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _nachosApp => _doc(
        [
          _listCell('nachos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'toppings', 'ty': 'str'}, {'name': 'cheese', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'nc1', 'name': 'Loaded Nachos', 'toppings': 'Beef, jalapenos, sour cream', 'cheese': 'Cheddar, queso', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'nc2', 'name': 'Chicken Nachos', 'toppings': 'Shredded chicken, pico', 'cheese': 'Monterey jack', 'price': '11.49', 'isPopular': 'true'},
            {'key': 'nc3', 'name': 'Veggie Nachos', 'toppings': 'Black beans, corn, peppers', 'cheese': 'Queso blanco', 'price': '9.99', 'isPopular': 'false'},
            {'key': 'nc4', 'name': 'Supreme', 'toppings': 'Everything, guacamole', 'cheese': 'Three cheese blend', 'price': '14.49', 'isPopular': 'false'},
            {'key': 'nc5', 'name': 'Street Corn Nachos', 'toppings': 'Elote, cotija, chili', 'cheese': 'Cotija', 'price': '10.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'nachos-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.toppings', 'dst': 'nachos-toppings', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cheese', 'dst': 'nachos-cheese', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'nachos-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'nachos-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Nachos', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('nachos-list', 'each', {
              'src': 'nachos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('nachos-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('nachos-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('nachos-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('nachos-toppings', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('nachos-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('nachos-cheese', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('nachos-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _cookiesApp => _doc(
        [
          _listCell('cookies', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ck1', 'name': 'Chocolate Chip', 'type': 'Classic', 'topping': 'Sea salt', 'price': '2.99', 'isPopular': 'true'},
            {'key': 'ck2', 'name': 'Snickerdoodle', 'type': 'Cinnamon', 'topping': 'Sugar crust', 'price': '2.49', 'isPopular': 'true'},
            {'key': 'ck3', 'name': 'Oatmeal Raisin', 'type': 'Chewy', 'topping': 'Walnuts', 'price': '2.79', 'isPopular': 'false'},
            {'key': 'ck4', 'name': 'Macadamia White', 'type': 'Gourmet', 'topping': 'White chocolate', 'price': '3.49', 'isPopular': 'false'},
            {'key': 'ck5', 'name': 'Double Fudge', 'type': 'Decadent', 'topping': 'Brownie bits', 'price': '3.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'cookie-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'cookie-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'cookie-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'cookie-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'cookie-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Cookies', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('cookies-list', 'each', {
              'src': 'cookies',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('cookie-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('cookie-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('cookie-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('cookie-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('cookie-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('cookie-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('cookie-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _quesadillaApp => _doc(
        [
          _listCell('quesadillas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'cheese', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'qd1', 'name': 'Chicken Quesadilla', 'filling': 'Grilled chicken, peppers', 'cheese': 'Monterey jack', 'price': '10.99', 'isPopular': 'true'},
            {'key': 'qd2', 'name': 'Steak Quesadilla', 'filling': 'Carne asada, onions', 'cheese': 'Pepper jack', 'price': '12.49', 'isPopular': 'true'},
            {'key': 'qd3', 'name': 'Veggie', 'filling': 'Mushrooms, spinach', 'cheese': 'Oaxaca', 'price': '9.99', 'isPopular': 'false'},
            {'key': 'qd4', 'name': 'Shrimp', 'filling': 'Grilled shrimp, avocado', 'cheese': 'Cotija', 'price': '13.99', 'isPopular': 'false'},
            {'key': 'qd5', 'name': 'Chicken Tortilla', 'filling': 'Chicken, salsa verde', 'cheese': 'Queso fresco', 'price': '11.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'quesadilla-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'quesadilla-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cheese', 'dst': 'quesadilla-cheese', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'quesadilla-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'quesadilla-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Quesadillas', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('quesadillas-list', 'each', {
              'src': 'quesadillas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('quesadilla-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('quesadilla-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('quesadilla-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('quesadilla-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('quesadilla-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('quesadilla-cheese', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('quesadilla-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _flatbreadApp => _doc(
        [
          _listCell('flatbreads', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'topping', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'fb1', 'name': 'Margherita', 'topping': 'Tomato, mozzarella, basil', 'sauce': 'Olive oil', 'price': '11.99', 'isPopular': 'true'},
            {'key': 'fb2', 'name': 'BBQ Chicken', 'topping': 'Chicken, red onions', 'sauce': 'BBQ', 'price': '13.49', 'isPopular': 'true'},
            {'key': 'fb3', 'name': 'Mediterranean', 'topping': 'Feta, olives, artichoke', 'sauce': 'Hummus', 'price': '12.99', 'isPopular': 'false'},
            {'key': 'fb4', 'name': 'Pesto Veggie', 'topping': 'Roasted peppers, zucchini', 'sauce': 'Pesto', 'price': '11.49', 'isPopular': 'false'},
            {'key': 'fb5', 'name': 'Meat Lovers', 'topping': 'Pepperoni, sausage, bacon', 'sauce': 'Marinara', 'price': '14.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'flatbread-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.topping', 'dst': 'flatbread-topping', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'flatbread-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'flatbread-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'flatbread-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Flatbreads', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('flatbreads-list', 'each', {
              'src': 'flatbreads',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('flatbread-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('flatbread-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('flatbread-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('flatbread-topping', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('flatbread-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('flatbread-sauce', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('flatbread-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _fondueApp => _doc(
        [
          _listCell('fondues', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'cheese', 'ty': 'str'}, {'name': 'bread', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'fn1', 'name': 'Classic Swiss', 'cheese': 'Gruyere, emmental', 'bread': 'Sourdough cubes', 'price': '18.99', 'isPopular': 'true'},
            {'key': 'fn2', 'name': 'Cheddar Ale', 'cheese': 'Sharp cheddar, beer', 'bread': 'Pretzel bites', 'price': '16.99', 'isPopular': 'true'},
            {'key': 'fn3', 'name': 'Chocolate', 'cheese': 'Dark, milk, white', 'bread': 'Strawberries, marshmallows', 'price': '14.99', 'isPopular': 'false'},
            {'key': 'fn4', 'name': 'Raclette', 'cheese': 'Melted raclette', 'bread': 'Potatoes, cornichons', 'price': '21.99', 'isPopular': 'false'},
            {'key': 'fn5', 'name': 'Bourguignonne', 'cheese': 'Hot oil, beef tenderloin', 'bread': 'Dipping sauces', 'price': '24.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'fondue-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cheese', 'dst': 'fondue-cheese', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.bread', 'dst': 'fondue-bread', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'fondue-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'fondue-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Fondue', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('fondues-list', 'each', {
              'src': 'fondues',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('fondue-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('fondue-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('fondue-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('fondue-cheese', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('fondue-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('fondue-bread', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('fondue-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _shawarmaApp => _doc(
        [
          _listCell('shawarmas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'meat', 'ty': 'str'}, {'name': 'wrap', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sw1', 'name': 'Chicken Shawarma', 'meat': 'Marinated chicken', 'wrap': 'Pita, garlic sauce', 'price': '10.99', 'isPopular': 'true'},
            {'key': 'sw2', 'name': 'Lamb Shawarma', 'meat': 'Spiced lamb', 'wrap': 'Lamb, tahini', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'sw3', 'name': 'Falafel Wrap', 'meat': 'Crispy falafel', 'wrap': 'Hummus, pickles', 'price': '9.49', 'isPopular': 'false'},
            {'key': 'sw4', 'name': 'Beef Shawarma', 'meat': 'Seasoned beef', 'wrap': 'Onions, tomatoes', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'sw5', 'name': 'Mixed Plate', 'meat': 'Chicken & lamb', 'wrap': 'Rice, salad', 'price': '14.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'shawarma-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.meat', 'dst': 'shawarma-meat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.wrap', 'dst': 'shawarma-wrap', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'shawarma-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'shawarma-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Shawarma', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('shawarmas-list', 'each', {
              'src': 'shawarmas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('shawarma-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('shawarma-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('shawarma-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('shawarma-meat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('shawarma-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('shawarma-wrap', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('shawarma-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _poutineApp => _doc(
        [
          _listCell('poutines', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'toppings', 'ty': 'str'}, {'name': 'gravy', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pt1', 'name': 'Classic Poutine', 'toppings': 'Cheese curds', 'gravy': 'Traditional brown', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'pt2', 'name': 'Smoked Meat', 'toppings': 'Montreal smoked meat', 'gravy': 'Rich beef', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'pt3', 'name': 'Chicken Poutine', 'toppings': 'Grilled chicken, peppers', 'gravy': 'Chicken gravy', 'price': '11.49', 'isPopular': 'false'},
            {'key': 'pt4', 'name': 'Veggie', 'toppings': 'Mushrooms, onions', 'gravy': 'Vegetable', 'price': '9.99', 'isPopular': 'false'},
            {'key': 'pt5', 'name': 'Loaded', 'toppings': 'Bacon, sour cream, chives', 'gravy': 'Pork gravy', 'price': '13.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'poutine-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.toppings', 'dst': 'poutine-toppings', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.gravy', 'dst': 'poutine-gravy', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'poutine-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'poutine-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Poutine', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('poutines-list', 'each', {
              'src': 'poutines',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('poutine-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('poutine-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('poutine-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('poutine-toppings', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('poutine-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('poutine-gravy', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('poutine-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _gyroApp => _doc(
        [
          _listCell('gyros', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'meat', 'ty': 'str'}, {'name': 'tzatziki', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'gy1', 'name': 'Lamb Gyro', 'meat': 'Seasoned lamb', 'tzatziki': 'Traditional, cucumber', 'price': '11.99', 'isPopular': 'true'},
            {'key': 'gy2', 'name': 'Chicken Gyro', 'meat': 'Grilled chicken', 'tzatziki': 'Creamy, dill', 'price': '10.49', 'isPopular': 'true'},
            {'key': 'gy3', 'name': 'Beef Gyro', 'meat': 'Spiced beef', 'tzatziki': 'Tangy, garlic', 'price': '10.99', 'isPopular': 'false'},
            {'key': 'gy4', 'name': 'Falafel Gyro', 'meat': 'Crispy falafel', 'tzatziki': 'Herbed', 'price': '9.49', 'isPopular': 'false'},
            {'key': 'gy5', 'name': 'Mixed Grill', 'meat': 'Lamb & chicken', 'tzatziki': 'House special', 'price': '13.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'gyro-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.meat', 'dst': 'gyro-meat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.tzatziki', 'dst': 'gyro-tzatziki', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'gyro-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'gyro-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Gyros', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('gyros-list', 'each', {
              'src': 'gyros',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('gyro-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('gyro-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('gyro-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('gyro-meat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('gyro-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('gyro-tzatziki', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('gyro-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _crepesApp => _doc(
        [
          _listCell('crepes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'sweet', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'cr1', 'name': 'Nutella Banana', 'filling': 'Nutella, banana, cream', 'sweet': 'Yes', 'price': '7.99', 'isPopular': 'true'},
            {'key': 'cr2', 'name': 'Ham & Cheese', 'filling': 'Ham, swiss, egg', 'sweet': 'No', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'cr3', 'name': 'Strawberry', 'filling': 'Strawberries, whipped cream', 'sweet': 'Yes', 'price': '7.49', 'isPopular': 'false'},
            {'key': 'cr4', 'name': 'Savory Veggie', 'filling': 'Spinach, mushrooms, feta', 'sweet': 'No', 'price': '8.49', 'isPopular': 'false'},
            {'key': 'cr5', 'name': 'Lemon Sugar', 'filling': 'Lemon juice, powdered sugar', 'sweet': 'Yes', 'price': '6.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'crepe-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'crepe-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sweet', 'dst': 'crepe-sweet', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'crepe-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'crepe-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Crepes', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('crepes-list', 'each', {
              'src': 'crepes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('crepe-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('crepe-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('crepe-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('crepe-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('crepe-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('crepe-sweet', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('crepe-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _pierogiApp => _doc(
        [
          _listCell('pierogis', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pr1', 'name': 'Potato & Cheese', 'filling': 'Potato, cheddar', 'sauce': 'Sour cream', 'price': '9.99', 'isPopular': 'true'},
            {'key': 'pr2', 'name': 'Sauerkraut', 'filling': 'Sauerkraut, mushroom', 'sauce': 'Caramelized onion', 'price': '10.49', 'isPopular': 'true'},
            {'key': 'pr3', 'name': 'Meat', 'filling': 'Ground beef, pork', 'sauce': 'Mushroom gravy', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'pr4', 'name': 'Blueberry', 'filling': 'Fresh blueberries', 'sauce': 'Powdered sugar', 'price': '8.99', 'isPopular': 'false'},
            {'key': 'pr5', 'name': 'Spinach Feta', 'filling': 'Spinach, feta', 'sauce': 'Olive oil, garlic', 'price': '10.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'pierogi-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'pierogi-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'pierogi-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'pierogi-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'pierogi-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pierogi', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('pierogis-list', 'each', {
              'src': 'pierogis',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('pierogi-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('pierogi-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('pierogi-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('pierogi-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('pierogi-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('pierogi-sauce', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('pierogi-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _tandooriApp => _doc(
        [
          _listCell('dishes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'spice', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'td1', 'name': 'Chicken Tikka', 'protein': 'Chicken', 'spice': 'Medium', 'price': '13.99', 'isPopular': 'true'},
            {'key': 'td2', 'name': 'Seekh Kebab', 'protein': 'Ground lamb', 'spice': 'Hot', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'td3', 'name': 'Paneer Tikka', 'protein': 'Cottage cheese', 'spice': 'Mild', 'price': '12.49', 'isPopular': 'false'},
            {'key': 'td4', 'name': 'Tandoori Salmon', 'protein': 'Atlantic salmon', 'spice': 'Medium', 'price': '17.99', 'isPopular': 'false'},
            {'key': 'td5', 'name': 'Mixed Grill', 'protein': 'Chicken & lamb', 'spice': 'Custom', 'price': '19.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'tandoori-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'tandoori-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spice', 'dst': 'tandoori-spice', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'tandoori-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'tandoori-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tandoori', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('dishes-list', 'each', {
              'src': 'dishes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tandoori-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('tandoori-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('tandoori-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('tandoori-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('tandoori-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tandoori-spice', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0'}}),
                      _n('tandoori-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _risottoApp => _doc(
        [
          _listCell('risottos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'main', 'ty': 'str'}, {'name': 'cheese', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'rs1', 'name': 'Mushroom Risotto', 'main': 'Wild mushrooms', 'cheese': 'Parmesan', 'price': '16.99', 'isPopular': 'true'},
            {'key': 'rs2', 'name': 'Seafood Risotto', 'main': 'Shrimp, mussels', 'cheese': 'Pecorino', 'price': '19.99', 'isPopular': 'true'},
            {'key': 'rs3', 'name': 'Asparagus', 'main': 'Fresh asparagus', 'cheese': 'Gorgonzola', 'price': '15.49', 'isPopular': 'false'},
            {'key': 'rs4', 'name': 'Saffron Milanese', 'main': 'Saffron, bone marrow', 'cheese': 'Mascarpone', 'price': '18.49', 'isPopular': 'false'},
            {'key': 'rs5', 'name': 'Truffle', 'main': 'Black truffle shavings', 'cheese': 'Fontina', 'price': '24.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'risotto-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.main', 'dst': 'risotto-main', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cheese', 'dst': 'risotto-cheese', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'risotto-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'risotto-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Risotto', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('risottos-list', 'each', {
              'src': 'risottos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('risotto-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('risotto-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('risotto-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('risotto-main', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('risotto-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('risotto-cheese', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('risotto-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _paellaApp => _doc(
        [
          _listCell('paellas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'main', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pl1', 'name': 'Valenciana', 'main': 'Chicken, rabbit, beans', 'style': 'Traditional', 'price': '22.99', 'isPopular': 'true'},
            {'key': 'pl2', 'name': 'Seafood', 'main': 'Shrimp, mussels, squid', 'style': 'Coastal', 'price': '26.99', 'isPopular': 'true'},
            {'key': 'pl3', 'name': 'Vegetarian', 'main': 'Artichokes, peppers', 'style': 'Garden', 'price': '18.99', 'isPopular': 'false'},
            {'key': 'pl4', 'name': 'Mixed', 'main': 'Chicken, seafood', 'style': 'Special', 'price': '24.99', 'isPopular': 'false'},
            {'key': 'pl5', 'name': 'Black Rice', 'main': 'Squid ink, shrimp', 'style': 'Arròs negre', 'price': '28.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'paella-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.main', 'dst': 'paella-main', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'paella-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'paella-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'paella-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Paella', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('paellas-list', 'each', {
              'src': 'paellas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('paella-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('paella-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('paella-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('paella-main', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('paella-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('paella-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('paella-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _bibimbapApp => _doc(
        [
          _listCell('bowls', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'spice', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bb1', 'name': 'Beef Bibimbap', 'protein': 'Bulgogi beef', 'spice': 'Gochujang', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'bb2', 'name': 'Chicken', 'protein': 'Spiced chicken', 'spice': 'Mild', 'price': '13.49', 'isPopular': 'true'},
            {'key': 'bb3', 'name': 'Tofu', 'protein': 'Crispy tofu', 'spice': 'Medium', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'bb4', 'name': 'Spicy Pork', 'protein': 'Jeyuk', 'spice': 'Hot', 'price': '14.49', 'isPopular': 'false'},
            {'key': 'bb5', 'name': 'Dolsot', 'protein': 'Mixed, stone pot', 'spice': 'Extra hot', 'price': '16.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'bibimbap-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'bibimbap-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spice', 'dst': 'bibimbap-spice', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'bibimbap-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'bibimbap-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Bibimbap', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('bowls-list', 'each', {
              'src': 'bowls',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('bibimbap-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('bibimbap-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('bibimbap-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('bibimbap-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('bibimbap-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('bibimbap-spice', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0'}}),
                      _n('bibimbap-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _cevicheApp => _doc(
        [
          _listCell('ceviches', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'seafood', 'ty': 'str'}, {'name': 'citrus', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'cv1', 'name': 'Classic Ceviche', 'seafood': 'Sea bass', 'citrus': 'Lime, onion', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'cv2', 'name': 'Shrimp', 'seafood': 'Tiger shrimp', 'citrus': 'Lime, mango', 'price': '16.49', 'isPopular': 'true'},
            {'key': 'cv3', 'name': 'Tuna', 'seafood': 'Ahi tuna', 'citrus': 'Sesame, ginger', 'price': '18.99', 'isPopular': 'false'},
            {'key': 'cv4', 'name': 'Mixedto', 'seafood': 'Octopus, shrimp', 'citrus': 'Leche de tigre', 'price': '17.49', 'isPopular': 'false'},
            {'key': 'cv5', 'name': 'Mango Habanero', 'seafood': 'Mahi mahi', 'citrus': 'Mango, habanero', 'price': '15.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'ceviche-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.seafood', 'dst': 'ceviche-seafood', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.citrus', 'dst': 'ceviche-citrus', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'ceviche-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'ceviche-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Ceviche', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('ceviches-list', 'each', {
              'src': 'ceviches',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('ceviche-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('ceviche-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('ceviche-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('ceviche-seafood', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('ceviche-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('ceviche-citrus', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('ceviche-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _gumboApp => _doc(
        [
          _listCell('gumbos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'base', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'gm1', 'name': 'Chicken & Andouille', 'base': 'Dark roux', 'protein': 'Chicken, sausage', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'gm2', 'name': 'Seafood', 'base': 'Light roux', 'protein': 'Shrimp, crab', 'price': '17.99', 'isPopular': 'true'},
            {'key': 'gm3', 'name': 'Gumbo Zherbes', 'base': 'Greens', 'protein': 'Mixed vegetables', 'price': '12.99', 'isPopular': 'false'},
            {'key': 'gm4', 'name': 'Creole', 'base': 'Tomato', 'protein': 'Chicken, shrimp', 'price': '15.49', 'isPopular': 'false'},
            {'key': 'gm5', 'name': 'Okra', 'base': 'Brown roux', 'protein': 'Sausage, okra', 'price': '13.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'gumbo-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.base', 'dst': 'gumbo-base', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'gumbo-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'gumbo-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'gumbo-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Gumbo', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('gumbos-list', 'each', {
              'src': 'gumbos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('gumbo-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('gumbo-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('gumbo-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('gumbo-base', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('gumbo-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('gumbo-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('gumbo-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _kimchiApp => _doc(
        [
          _listCell('kimchis', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'main', 'ty': 'str'}, {'name': 'ferment', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'km1', 'name': 'Baechu Kimchi', 'main': 'Napa cabbage', 'ferment': '3 days', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'km2', 'name': 'KKakdugi', 'main': 'Radish cubes', 'ferment': '5 days', 'price': '9.49', 'isPopular': 'true'},
            {'key': 'km3', 'name': 'Oi Sobagi', 'main': 'Cucumber', 'ferment': '2 days', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'km4', 'name': 'Chonggak', 'main': 'Ponytail radish', 'ferment': '7 days', 'price': '10.49', 'isPopular': 'false'},
            {'key': 'km5', 'name': 'Baek Kimchi', 'main': 'White, no chili', 'ferment': '1 day', 'price': '8.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'kimchi-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.main', 'dst': 'kimchi-main', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.ferment', 'dst': 'kimchi-ferment', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'kimchi-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'kimchi-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Kimchi', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('kimchis-list', 'each', {
              'src': 'kimchis',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('kimchi-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('kimchi-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('kimchi-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('kimchi-main', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('kimchi-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('kimchi-ferment', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('kimchi-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _jambalayaApp => _doc(
        [
          _listCell('jambalayas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'jb1', 'name': 'Creole Jambalaya', 'style': 'Red', 'protein': 'Chicken, shrimp', 'price': '14.99', 'isPopular': 'true'},
            {'key': 'jb2', 'name': 'Cajun', 'style': 'Brown', 'protein': 'Andouille, chicken', 'price': '15.49', 'isPopular': 'true'},
            {'key': 'jb3', 'name': 'White', 'style': 'No tomato', 'protein': 'Chicken only', 'price': '13.99', 'isPopular': 'false'},
            {'key': 'jb4', 'name': 'Seafood', 'style': 'Creole', 'protein': 'Shrimp, crab', 'price': '18.99', 'isPopular': 'false'},
            {'key': 'jb5', 'name': 'Dirty Rice', 'style': 'Cajun', 'protein': 'Giblets, pork', 'price': '12.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'jambalaya-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'jambalaya-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'jambalaya-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'jambalaya-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'jambalaya-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Jambalaya', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('jambalayas-list', 'each', {
              'src': 'jambalayas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('jambalaya-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('jambalaya-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('jambalaya-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('jambalaya-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('jambalaya-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('jambalaya-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('jambalaya-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _teriyakiApp => _doc(
        [
          _listCell('teriyakis', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'glaze', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'tr1', 'name': 'Chicken Teriyaki', 'protein': 'Grilled chicken', 'glaze': 'Sweet soy', 'price': '13.99', 'isPopular': 'true'},
            {'key': 'tr2', 'name': 'Salmon Teriyaki', 'protein': 'Atlantic salmon', 'glaze': 'Ginger soy', 'price': '16.99', 'isPopular': 'true'},
            {'key': 'tr3', 'name': 'Beef Teriyaki', 'protein': 'Marinated beef', 'glaze': 'Garlic soy', 'price': '15.49', 'isPopular': 'false'},
            {'key': 'tr4', 'name': 'Tofu Bowl', 'protein': 'Crispy tofu', 'glaze': 'Miso glaze', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'tr5', 'name': 'Spicy Chicken', 'protein': 'Chicken thigh', 'glaze': 'Spicy mayo', 'price': '14.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'teriyaki-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'teriyaki-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.glaze', 'dst': 'teriyaki-glaze', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'teriyaki-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'teriyaki-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Teriyaki', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('teriyakis-list', 'each', {
              'src': 'teriyakis',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('teriyaki-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('teriyaki-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('teriyaki-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('teriyaki-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('teriyaki-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('teriyaki-glaze', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('teriyaki-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _satayApp => _doc(
        [
          _listCell('satays', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'meat', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'st1', 'name': 'Chicken Satay', 'meat': 'Chicken thigh', 'sauce': 'Peanut sauce', 'price': '9.99', 'isPopular': 'true'},
            {'key': 'st2', 'name': 'Beef Satay', 'meat': 'Marinated beef', 'sauce': 'Sweet soy', 'price': '10.99', 'isPopular': 'true'},
            {'key': 'st3', 'name': 'Lamb Satay', 'meat': 'Spiced lamb', 'sauce': 'Mint yogurt', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'st4', 'name': 'Tofu Satay', 'meat': 'Firm tofu', 'sauce': 'Spicy peanut', 'price': '8.49', 'isPopular': 'false'},
            {'key': 'st5', 'name': 'Prawn Satay', 'meat': 'Tiger prawns', 'sauce': 'Coconut curry', 'price': '12.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'satay-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.meat', 'dst': 'satay-meat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'satay-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'satay-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'satay-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Satay', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('satays-list', 'each', {
              'src': 'satays',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('satay-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('satay-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('satay-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('satay-meat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('satay-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('satay-sauce', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('satay-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _padthaiApp => _doc(
        [
          _listCell('noodles', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'protein', 'ty': 'str'}, {'name': 'spice', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'pt1', 'name': 'Pad Thai', 'protein': 'Shrimp, tofu', 'spice': 'Medium', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'pt2', 'name': 'Drunken Noodles', 'protein': 'Chicken, basil', 'spice': 'Hot', 'price': '13.49', 'isPopular': 'true'},
            {'key': 'pt3', 'name': 'See Ew', 'protein': 'Beef, broccoli', 'spice': 'Mild', 'price': '12.49', 'isPopular': 'false'},
            {'key': 'pt4', 'name': 'Drunken Shrimp', 'protein': 'Shrimp, wide noodles', 'spice': 'Extra hot', 'price': '14.99', 'isPopular': 'false'},
            {'key': 'pt5', 'name': 'Pad Kee Mao', 'protein': 'Mixed vegetables', 'spice': 'Medium', 'price': '11.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'padthai-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.protein', 'dst': 'padthai-protein', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spice', 'dst': 'padthai-spice', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'padthai-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'padthai-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Pad Thai', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('noodles-list', 'each', {
              'src': 'noodles',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('padthai-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('padthai-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('padthai-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('padthai-protein', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('padthai-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('padthai-spice', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0'}}),
                      _n('padthai-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _croissantApp => _doc(
        [
          _listCell('croissants', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'origin', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'cr1', 'name': 'Plain Croissant', 'filling': 'None, buttery', 'origin': 'French', 'price': '3.49', 'isPopular': 'true'},
            {'key': 'cr2', 'name': 'Almond', 'filling': 'Almond cream', 'origin': 'French', 'price': '4.29', 'isPopular': 'true'},
            {'key': 'cr3', 'name': 'Chocolate', 'filling': 'Dark chocolate', 'origin': 'Pain au chocolat', 'price': '3.99', 'isPopular': 'false'},
            {'key': 'cr4', 'name': 'Ham & Cheese', 'filling': 'Ham, gruyere', 'origin': 'Savory', 'price': '4.99', 'isPopular': 'false'},
            {'key': 'cr5', 'name': 'Pistachio', 'filling': 'Pistachio cream', 'origin': 'Italian', 'price': '4.79', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'croissant-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'croissant-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.origin', 'dst': 'croissant-origin', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'croissant-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'croissant-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Croissants', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('croissants-list', 'each', {
              'src': 'croissants',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('croissant-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('croissant-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('croissant-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('croissant-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('croissant-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('croissant-origin', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('croissant-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _baklavaApp => _doc(
        [
          _listCell('baklavas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'nut', 'ty': 'str'}, {'name': 'syrup', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'bk1', 'name': 'Pistachio', 'nut': 'Pistachios', 'syrup': 'Honey', 'price': '6.99', 'isPopular': 'true'},
            {'key': 'bk2', 'name': 'Walnut', 'nut': 'Walnuts', 'syrup': 'Sugar', 'price': '5.99', 'isPopular': 'true'},
            {'key': 'bk3', 'name': 'Cashew', 'nut': 'Cashews', 'syrup': 'Rose water', 'price': '7.49', 'isPopular': 'false'},
            {'key': 'bk4', 'name': 'Mixed Nut', 'nut': 'Mixed', 'syrup': 'Orange blossom', 'price': '8.49', 'isPopular': 'false'},
            {'key': 'bk5', 'name': 'Chocolate', 'nut': 'Hazelnuts', 'syrup': 'Chocolate', 'price': '7.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'baklava-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.nut', 'dst': 'baklava-nut', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.syrup', 'dst': 'baklava-syrup', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'baklava-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'baklava-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Baklava', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('baklavas-list', 'each', {
              'src': 'baklavas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('baklava-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('baklava-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('baklava-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('baklava-nut', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('baklava-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('baklava-syrup', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('baklava-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _tempuraApp => _doc(
        [
          _listCell('tempuras', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'ingredient', 'ty': 'str'}, {'name': 'sauce', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'tp1', 'name': 'Shrimp Tempura', 'ingredient': 'Tiger shrimp', 'sauce': 'Tentsuyu', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'tp2', 'name': 'Vegetable', 'ingredient': 'Sweet potato, pepper', 'sauce': 'Matcha salt', 'price': '9.99', 'isPopular': 'true'},
            {'key': 'tp3', 'name': 'Fish', 'ingredient': 'White fish', 'sauce': 'Ponzu', 'price': '14.49', 'isPopular': 'false'},
            {'key': 'tp4', 'name': 'Mixed', 'ingredient': 'Shrimp & veggies', 'sauce': 'Curry salt', 'price': '13.49', 'isPopular': 'false'},
            {'key': 'tp5', 'name': 'Soft Shell Crab', 'ingredient': 'Whole crab', 'sauce': 'Yuzu mayo', 'price': '18.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'tempura-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.ingredient', 'dst': 'tempura-ingredient', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.sauce', 'dst': 'tempura-sauce', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'tempura-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'tempura-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tempura', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tempuras-list', 'each', {
              'src': 'tempuras',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tempura-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('tempura-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('tempura-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('tempura-ingredient', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('tempura-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tempura-sauce', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('tempura-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _kebabApp => _doc(
        [
          _listCell('kebabs', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'meat', 'ty': 'str'}, {'name': 'bread', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'kb1', 'name': 'Doner Kebab', 'meat': 'Lamb & beef', 'bread': 'Pita, salad', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'kb2', 'name': 'Shish Kebab', 'meat': 'Cubed lamb', 'bread': 'Rice, onion', 'price': '14.49', 'isPopular': 'true'},
            {'key': 'kb3', 'name': 'Chicken Shish', 'meat': 'Marinated chicken', 'bread': 'Bulgur, tomato', 'price': '11.99', 'isPopular': 'false'},
            {'key': 'kb4', 'name': 'Kofte', 'meat': 'Ground lamb', 'bread': 'Lavash, herbs', 'price': '13.49', 'isPopular': 'false'},
            {'key': 'kb5', 'name': 'Mixed Grill', 'meat': 'Lamb & chicken', 'bread': 'Full plate', 'price': '17.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'kebab-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.meat', 'dst': 'kebab-meat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.bread', 'dst': 'kebab-bread', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'kebab-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'kebab-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Kebabs', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('kebabs-list', 'each', {
              'src': 'kebabs',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('kebab-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('kebab-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('kebab-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('kebab-meat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('kebab-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('kebab-bread', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('kebab-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _arepaApp => _doc(
        [
          _listCell('arepas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'style', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ar1', 'name': 'Reina Pepiada', 'filling': 'Chicken, avocado', 'style': 'Grilled', 'price': '9.99', 'isPopular': 'true'},
            {'key': 'ar2', 'name': 'Pabellon', 'filling': 'Shredded beef, beans', 'style': 'Baked', 'price': '10.99', 'isPopular': 'true'},
            {'key': 'ar3', 'name': 'Queso', 'filling': 'Cheese, ham', 'style': 'Fried', 'price': '7.99', 'isPopular': 'false'},
            {'key': 'ar4', 'name': 'Perico', 'filling': 'Eggs, tomato, onion', 'style': 'Breakfast', 'price': '6.99', 'isPopular': 'false'},
            {'key': 'ar5', 'name': 'Domino', 'filling': 'Black beans, cheese', 'style': 'Grilled', 'price': '8.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'arepa-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'arepa-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.style', 'dst': 'arepa-style', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'arepa-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'arepa-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Arepas', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('arepas-list', 'each', {
              'src': 'arepas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('arepa-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('arepa-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('arepa-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('arepa-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('arepa-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('arepa-style', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('arepa-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _empanadaApp => _doc(
        [
          _listCell('empanadas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'dough', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'em1', 'name': 'Beef', 'filling': 'Ground beef, olives', 'dough': 'Baked', 'price': '4.99', 'isPopular': 'true'},
            {'key': 'em2', 'name': 'Chicken', 'filling': 'Shredded chicken', 'dough': 'Fried', 'price': '4.49', 'isPopular': 'true'},
            {'key': 'em3', 'name': 'Humita', 'filling': 'Corn, cheese', 'dough': 'Baked', 'price': '3.99', 'isPopular': 'false'},
            {'key': 'em4', 'name': 'Queso', 'filling': 'Mozzarella, ham', 'dough': 'Fried', 'price': '4.29', 'isPopular': 'false'},
            {'key': 'em5', 'name': 'Spinach', 'filling': 'Spinach, ricotta', 'dough': 'Whole wheat', 'price': '4.79', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'empanada-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'empanada-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.dough', 'dst': 'empanada-dough', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'empanada-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'empanada-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Empanadas', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('empanadas-list', 'each', {
              'src': 'empanadas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('empanada-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('empanada-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('empanada-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('empanada-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('empanada-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('empanada-dough', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('empanada-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _tamaleApp => _doc(
        [
          _listCell('tamales', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'filling', 'ty': 'str'}, {'name': 'wrapper', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'tm1', 'name': 'Pork Red', 'filling': 'Pork, red chili', 'wrapper': 'Corn husk', 'price': '5.99', 'isPopular': 'true'},
            {'key': 'tm2', 'name': 'Chicken Green', 'filling': 'Chicken, tomatillo', 'wrapper': 'Corn husk', 'price': '5.49', 'isPopular': 'true'},
            {'key': 'tm3', 'name': 'Sweet', 'filling': 'Sugar, cinnamon', 'wrapper': 'Corn husk', 'price': '4.99', 'isPopular': 'false'},
            {'key': 'tm4', 'name': 'Cheese', 'filling': 'Cheese, jalapeno', 'wrapper': 'Banana leaf', 'price': '5.29', 'isPopular': 'false'},
            {'key': 'tm5', 'name': 'Oaxaca', 'filling': 'Mole, chicken', 'wrapper': 'Banana leaf', 'price': '6.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'tamale-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.filling', 'dst': 'tamale-filling', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.wrapper', 'dst': 'tamale-wrapper', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'tamale-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'tamale-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tamales', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tamales-list', 'each', {
              'src': 'tamales',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tamale-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('tamale-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('tamale-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('tamale-filling', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('tamale-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tamale-wrapper', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('tamale-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _schnitzelApp => _doc(
        [
          _listCell('schnitzels', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'meat', 'ty': 'str'}, {'name': 'side', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sc1', 'name': 'Wiener Schnitzel', 'meat': 'Veal', 'side': 'Lemon, parsley', 'price': '18.99', 'isPopular': 'true'},
            {'key': 'sc2', 'name': 'Schnitzel Wiener Art', 'meat': 'Pork', 'side': 'Fried egg', 'price': '15.99', 'isPopular': 'true'},
            {'key': 'sc3', 'name': 'Jager Schnitzel', 'meat': 'Pork', 'side': 'Mushroom gravy', 'price': '16.49', 'isPopular': 'false'},
            {'key': 'sc4', 'name': 'Zigeuner', 'meat': 'Pork', 'side': 'Pepper sauce', 'price': '15.49', 'isPopular': 'false'},
            {'key': 'sc5', 'name': 'Chicken', 'meat': 'Chicken breast', 'side': 'Cream sauce', 'price': '14.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'schnitzel-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.meat', 'dst': 'schnitzel-meat', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.side', 'dst': 'schnitzel-side', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'schnitzel-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'schnitzel-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Schnitzel', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('schnitzels-list', 'each', {
              'src': 'schnitzels',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('schnitzel-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('schnitzel-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('schnitzel-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('schnitzel-meat', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('schnitzel-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('schnitzel-side', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('schnitzel-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _moroccanApp => _doc(
        [
          _listCell('dishes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'base', 'ty': 'str'}, {'name': 'spice', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'mc1', 'name': 'Chicken Tagine', 'base': 'Preserved lemon, olives', 'spice': 'Saffron, ginger', 'price': '16.99', 'isPopular': 'true'},
            {'key': 'mc2', 'name': 'Lamb Prune', 'base': 'Lamb, prunes, almonds', 'spice': 'Cinnamon, honey', 'price': '18.99', 'isPopular': 'true'},
            {'key': 'mc3', 'name': 'Vegetable', 'base': 'Mixed vegetables, chickpeas', 'spice': 'Ras el hanout', 'price': '14.49', 'isPopular': 'false'},
            {'key': 'mc4', 'name': 'Fish', 'base': 'White fish, chermoula', 'spice': 'Cumin, paprika', 'price': '17.99', 'isPopular': 'false'},
            {'key': 'mc5', 'name': 'Kefta', 'base': 'Meatballs, tomato, eggs', 'spice': 'Turmeric, pepper', 'price': '15.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'moroccan-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.base', 'dst': 'moroccan-base', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.spice', 'dst': 'moroccan-spice', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'moroccan-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'moroccan-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Moroccan', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('dishes-list', 'each', {
              'src': 'dishes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('moroccan-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('moroccan-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('moroccan-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('moroccan-base', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('moroccan-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('moroccan-spice', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('moroccan-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _spanishApp => _doc(
        [
          _listCell('tapas', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'origin', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'sp1', 'name': 'Patatas Bravas', 'type': 'Fried potatoes', 'origin': 'Madrid', 'price': '7.99', 'isPopular': 'true'},
            {'key': 'sp2', 'name': 'Gambas al Ajillo', 'type': 'Garlic shrimp', 'origin': 'Andalusia', 'price': '12.99', 'isPopular': 'true'},
            {'key': 'sp3', 'name': 'Tortilla', 'type': 'Spanish omelette', 'origin': 'Basque', 'price': '6.99', 'isPopular': 'false'},
            {'key': 'sp4', 'name': 'Croquetas', 'type': 'Ham croquettes', 'origin': 'Catalonia', 'price': '8.49', 'isPopular': 'false'},
            {'key': 'sp5', 'name': 'Pintxos', 'type': 'Skewered appetizers', 'origin': 'Basque', 'price': '9.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'spanish-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'spanish-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.origin', 'dst': 'spanish-origin', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'spanish-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'spanish-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tapas', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tapas-list', 'each', {
              'src': 'tapas',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('spanish-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('spanish-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('spanish-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('spanish-type', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('spanish-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('spanish-origin', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('spanish-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _vietnameseApp => _doc(
        [
          _listCell('dishes', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'base', 'ty': 'str'}, {'name': 'herbs', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'vt1', 'name': 'Pho Bo', 'base': 'Beef broth, rice noodles', 'herbs': 'Thai basil, lime', 'price': '13.99', 'isPopular': 'true'},
            {'key': 'vt2', 'name': 'Pho Ga', 'base': 'Chicken broth, flat noodles', 'herbs': 'Cilantro, hoisin', 'price': '12.49', 'isPopular': 'true'},
            {'key': 'vt3', 'name': 'Banh Mi', 'base': 'Baguette, pickled veggies', 'herbs': 'Jalapeno, cilantro', 'price': '8.99', 'isPopular': 'false'},
            {'key': 'vt4', 'name': 'Bun Cha', 'base': 'Grilled pork, vermicelli', 'herbs': 'Mint, lettuce', 'price': '14.99', 'isPopular': 'false'},
            {'key': 'vt5', 'name': 'Com Tam', 'base': 'Broken rice, grilled pork', 'herbs': 'Scallion, egg', 'price': '11.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'vietnamese-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.base', 'dst': 'vietnamese-base', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.herbs', 'dst': 'vietnamese-herbs', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'vietnamese-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'vietnamese-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Vietnamese', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('dishes-list', 'each', {
              'src': 'dishes',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('vietnamese-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('vietnamese-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('vietnamese-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('vietnamese-base', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('vietnamese-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('vietnamese-herbs', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('vietnamese-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _chocolateApp => _doc(
        [
          _listCell('chocolates', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'cocoa', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'ch1', 'name': 'Dark Truffle', 'type': 'Dark chocolate', 'cocoa': '72%', 'price': '3.99', 'isPopular': 'true'},
            {'key': 'ch2', 'name': 'Milk Praline', 'type': 'Milk chocolate', 'cocoa': '45%', 'price': '3.49', 'isPopular': 'true'},
            {'key': 'ch3', 'name': 'White Raspberry', 'type': 'White chocolate', 'cocoa': '33%', 'price': '4.29', 'isPopular': 'false'},
            {'key': 'ch4', 'name': 'Hazelnut', 'type': 'Gianduja', 'cocoa': '50%', 'price': '3.79', 'isPopular': 'false'},
            {'key': 'ch5', 'name': 'Sea Salt Caramel', 'type': 'Dark chocolate', 'cocoa': '65%', 'price': '4.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'chocolate-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'chocolate-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.cocoa', 'dst': 'chocolate-cocoa', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'chocolate-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'chocolate-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Chocolate', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('chocolates-list', 'each', {
              'src': 'chocolates',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('chocolate-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('chocolate-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('chocolate-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('chocolate-type', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('chocolate-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('chocolate-cocoa', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('chocolate-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _tiramisuApp => _doc(
        [
          _listCell('tiramisus', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'base', 'ty': 'str'}, {'name': 'flavor', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'tr1', 'name': 'Classic Tiramisu', 'base': 'Ladyfingers, mascarpone', 'flavor': 'Espresso, cocoa', 'price': '8.99', 'isPopular': 'true'},
            {'key': 'tr2', 'name': 'Berry', 'base': 'Sponge cake, cream', 'flavor': 'Mixed berries', 'price': '9.49', 'isPopular': 'true'},
            {'key': 'tr3', 'name': 'Matcha', 'base': 'Ladyfingers, cream', 'flavor': 'Green tea', 'price': '10.49', 'isPopular': 'false'},
            {'key': 'tr4', 'name': 'Salted Caramel', 'base': 'Brownie, caramel', 'flavor': 'Sea salt', 'price': '10.99', 'isPopular': 'false'},
            {'key': 'tr5', 'name': 'Lemon', 'base': 'Sponge, curd', 'flavor': 'Lemon zest', 'price': '8.49', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'tiramisu-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.base', 'dst': 'tiramisu-base', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.flavor', 'dst': 'tiramisu-flavor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'tiramisu-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'tiramisu-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Tiramisu', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('tiramisus-list', 'each', {
              'src': 'tiramisus',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('tiramisu-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('tiramisu-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('tiramisu-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('tiramisu-base', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('tiramisu-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('tiramisu-flavor', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('tiramisu-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _gelatoApp => _doc(
        [
          _listCell('gelatos', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'flavor', 'ty': 'str'}, {'name': 'creaminess', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'gl1', 'name': 'Stracciatella', 'flavor': 'Chocolate flakes, cream base', 'creaminess': 'High', 'price': '5.99', 'isPopular': 'true'},
            {'key': 'gl2', 'name': 'Pistachio', 'flavor': 'Sicilian pistachio', 'creaminess': 'High', 'price': '6.49', 'isPopular': 'true'},
            {'key': 'gl3', 'name': 'Limon', 'flavor': 'Amalfi lemon sorbet', 'creaminess': 'Low', 'price': '5.49', 'isPopular': 'false'},
            {'key': 'gl4', 'name': 'Mango', 'flavor': 'Tropical mango sorbet', 'creaminess': 'Low', 'price': '5.79', 'isPopular': 'false'},
            {'key': 'gl5', 'name': 'Salted Caramel', 'flavor': 'Butter, sea salt', 'creaminess': 'High', 'price': '6.99', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'gelato-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.flavor', 'dst': 'gelato-flavor', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.creaminess', 'dst': 'gelato-creaminess', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'gelato-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'gelato-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Gelato', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('gelatos-list', 'each', {
              'src': 'gelatos',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('gelato-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('gelato-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('gelato-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('gelato-flavor', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('gelato-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('gelato-creaminess', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('gelato-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _fitnessApp => _doc(
        [
          _listCell('workouts', [{'name': 'key', 'ty': 'str'}, {'name': 'name', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'calories', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'wo1', 'name': 'Morning Run', 'type': 'Cardio', 'duration': '30 min', 'calories': '320', 'isFavorite': 'true'},
            {'key': 'wo2', 'name': 'HIIT Blast', 'type': 'Interval', 'duration': '20 min', 'calories': '280', 'isFavorite': 'true'},
            {'key': 'wo3', 'name': 'Yoga Flow', 'type': 'Flexibility', 'duration': '45 min', 'calories': '180', 'isFavorite': 'false'},
            {'key': 'wo4', 'name': 'Strength', 'type': 'Weights', 'duration': '40 min', 'calories': '350', 'isFavorite': 'false'},
            {'key': 'wo5', 'name': 'Swimming', 'type': 'Cardio', 'duration': '35 min', 'calories': '400', 'isFavorite': 'true'},
          ]),
        ],
        [
          {'src': '.name', 'dst': 'fitness-name', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'fitness-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'fitness-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.calories', 'dst': 'fitness-calories', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'fitness-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Fitness', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('workouts-list', 'each', {
              'src': 'workouts',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('fitness-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('fitness-name', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('fitness-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('fitness-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('fitness-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('fitness-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('fitness-calories', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _realestateApp => _doc(
        [
          _listCell('properties', [{'name': 'key', 'ty': 'str'}, {'name': 'address', 'ty': 'str'}, {'name': 'type', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'beds', 'ty': 'str'}, {'name': 'isFeatured', 'ty': 'str'}], [
            {'key': 're1', 'address': '123 Oak Street', 'type': 'Single family', 'price': '850,000', 'beds': '4', 'isFeatured': 'true'},
            {'key': 're2', 'address': '456 Elm Avenue', 'type': 'Condo', 'price': '425,000', 'beds': '2', 'isFeatured': 'true'},
            {'key': 're3', 'address': '789 Pine Road', 'type': 'Townhouse', 'price': '620,000', 'beds': '3', 'isFeatured': 'false'},
            {'key': 're4', 'address': '321 Maple Lane', 'type': 'Single family', 'price': '1,200,000', 'beds': '5', 'isFeatured': 'false'},
            {'key': 're5', 'address': '654 Cedar Court', 'type': 'Luxury', 'price': '2,500,000', 'beds': '6', 'isFeatured': 'true'},
          ]),
        ],
        [
          {'src': '.address', 'dst': 'realestate-address', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.type', 'dst': 'realestate-type', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'realestate-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.beds', 'dst': 'realestate-beds', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFeatured', 'dst': 'realestate-featured', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Real Estate', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('properties-list', 'each', {
              'src': 'properties',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('realestate-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('realestate-address', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('realestate-featured', 'text', {'content': '', 'style': {'fg': 'amber-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('realestate-type', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('realestate-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('realestate-price', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'medium'}}),
                      _n('realestate-beds', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _travelApp => _doc(
        [
          _listCell('trips', [{'name': 'key', 'ty': 'str'}, {'name': 'destination', 'ty': 'str'}, {'name': 'country', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'price', 'ty': 'str'}, {'name': 'isPopular', 'ty': 'str'}], [
            {'key': 'tr1', 'destination': 'Tokyo', 'country': 'Japan', 'duration': '7 days', 'price': '2,499', 'isPopular': 'true'},
            {'key': 'tr2', 'destination': 'Paris', 'country': 'France', 'duration': '5 days', 'price': '1,899', 'isPopular': 'true'},
            {'key': 'tr3', 'destination': 'Bali', 'country': 'Indonesia', 'duration': '10 days', 'price': '1,599', 'isPopular': 'false'},
            {'key': 'tr4', 'destination': 'New York', 'country': 'USA', 'duration': '4 days', 'price': '1,299', 'isPopular': 'false'},
            {'key': 'tr5', 'destination': 'Santorini', 'country': 'Greece', 'duration': '6 days', 'price': '2,199', 'isPopular': 'true'},
          ]),
        ],
        [
          {'src': '.destination', 'dst': 'travel-destination', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.country', 'dst': 'travel-country', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'travel-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.price', 'dst': 'travel-price', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isPopular', 'dst': 'travel-popular', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Travel', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('trips-list', 'each', {
              'src': 'trips',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('travel-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('travel-destination', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('travel-popular', 'text', {'content': '', 'style': {'fg': 'green-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('travel-country', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                  _n('travel-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('travel-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                      _n('travel-price', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );

  static Map<String, dynamic> get _musicApp => _doc(
        [
          _listCell('songs', [{'name': 'key', 'ty': 'str'}, {'name': 'title', 'ty': 'str'}, {'name': 'artist', 'ty': 'str'}, {'name': 'genre', 'ty': 'str'}, {'name': 'duration', 'ty': 'str'}, {'name': 'isFavorite', 'ty': 'str'}], [
            {'key': 'sg1', 'title': 'Midnight City', 'artist': 'M83', 'genre': 'Electronic', 'duration': '4:03', 'isFavorite': 'true'},
            {'key': 'sg2', 'title': 'Bohemian Rhapsody', 'artist': 'Queen', 'genre': 'Rock', 'duration': '5:55', 'isFavorite': 'true'},
            {'key': 'sg3', 'title': 'Blinding Lights', 'artist': 'The Weeknd', 'genre': 'Pop', 'duration': '3:20', 'isFavorite': 'false'},
            {'key': 'sg4', 'title': 'Stairway to Heaven', 'artist': 'Led Zeppelin', 'genre': 'Rock', 'duration': '8:02', 'isFavorite': 'false'},
            {'key': 'sg5', 'title': 'Get Lucky', 'artist': 'Daft Punk', 'genre': 'Electronic', 'duration': '6:09', 'isFavorite': 'true'},
          ]),
        ],
        [
          {'src': '.title', 'dst': 'music-title', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.artist', 'dst': 'music-artist', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.genre', 'dst': 'music-genre', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.duration', 'dst': 'music-duration', 'fn': 'id-str', 'slot': 'text'},
          {'src': '.isFavorite', 'dst': 'music-favorite', 'fn': 'id-str', 'slot': 'text'},
        ],
        _n('app', 'stack', {
          'dir': 'v',
          'gap': 'between-groups',
          'kids': _pos([
            _n('header', 'text', {'content': 'Music', 'style': {'step': '5', 'weight': 'bold', 'track': 'snug'}}),
            _n('songs-list', 'each', {
              'src': 'songs',
              'kids': _pos([_n('card', 'stack', {
                'dir': 'v',
                'gap': 'within-group',
                'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
                'kids': _pos([
                  _n('music-header', 'stack', {
                    'dir': 'h',
                    'gap': 'between-groups',
                    'kids': _pos([
                      _n('music-title', 'text', {'content': '', 'style': {'weight': 'medium', 'step': '1'}}),
                      _n('music-favorite', 'text', {'content': '', 'style': {'fg': 'red-mid', 'step': '0', 'weight': 'bold'}}),
                    ]),
                  }),
                  _n('music-artist', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                  _n('music-meta', 'stack', {
                    'dir': 'h',
                    'gap': 'micro',
                    'kids': _pos([
                      _n('music-genre', 'text', {'content': '', 'style': {'fg': 'blue-mid', 'step': '0'}}),
                      _n('music-duration', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
                    ]),
                  }),
                ]),
              })]),
            }),
          ]),
        }),
      );
}
