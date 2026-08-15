// Store data — the marketplace catalog of templates, JS libraries, and CSS
// frameworks that users can browse and import into their projects.
//
// The store is organized into three categories:
//   - Templates: full app documents (IR JSON) that replace/augment the current app
//   - JsLibs: JavaScript libraries (React, Vue, Alpine, etc.) embeddable in web export
//   - CssLibs: CSS frameworks (Tailwind, Bootstrap, Pico) embeddable in web export
//
// Each entry is self-contained data — no network calls. The store is a local,
// offline-first catalog that grows as the user imports new assets.

/// The category of a store entry.
enum StoreCategory { template, jsLib, cssLib }

/// A single entry in the store catalog.
class StoreEntry {
  final String id;
  final String name;
  final String description;
  final StoreCategory category;
  final List<String> tags;

  /// For templates: the raw IR JSON to parse.
  final String? irJson;

  /// For JS/CSS libs: the raw source content (minified or source).
  final String? assetContent;

  /// For JS/CSS libs: a CDN URL to import from (if available).
  final String? cdnUrl;

  /// Whether this is a built-in (always available) vs user-imported.
  final bool builtIn;

  const StoreEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.tags = const [],
    this.irJson,
    this.assetContent,
    this.cdnUrl,
    this.builtIn = true,
  });

  /// Short label for the category.
  String get categoryLabel => switch (category) {
        StoreCategory.template => 'Template',
        StoreCategory.jsLib => 'JS Library',
        StoreCategory.cssLib => 'CSS Framework',
      };

  /// Icon name for the category.
  String get categoryIcon => switch (category) {
        StoreCategory.template => 'widgets',
        StoreCategory.jsLib => 'javascript',
        StoreCategory.cssLib => 'palette',
      };
}

/// A JS or CSS asset imported into a project. Stored per-project so
/// different projects can import different libraries.
class ImportedAsset {
  final String id;
  final String name;
  final String source; // 'store' or 'url' or 'paste'
  final String content; // raw JS or CSS text
  final DateTime importedAt;

  const ImportedAsset({
    required this.id,
    required this.name,
    required this.source,
    required this.content,
    required this.importedAt,
  });

  /// Whether this is a JS asset vs CSS. Detected from name/content.
  bool get isJs =>
      name.endsWith('.js') ||
      content.trimLeft().startsWith(RegExp(r'[\(\!function]')) ||
      content.contains('function ') ||
      content.contains('const ') ||
      content.contains('=>');

  bool get isCss => name.endsWith('.css') || content.contains('{');
}

/// The store catalog — all available templates, JS libs, and CSS frameworks.
/// This is a fixed local catalog; user-imported assets live per-project.
class StoreCatalog {
  static const List<StoreEntry> entries = [
    // ── Full-app templates ───────────────────────────────────────────────
    StoreEntry(
      id: 'tmpl-todo',
      name: 'Todo List',
      description:
          'A multi-list todo app with add, complete, and delete. '
          '3 columns (Todo, Doing, Done) with realistic seed data.',
      category: StoreCategory.template,
      tags: ['starter', 'productivity'],
      irJson: _todoJson,
    ),
    StoreEntry(
      id: 'tmpl-crm',
      name: 'CRM Dashboard',
      description:
          'Customer relationship management with contacts, companies, '
          'sales pipeline, and activity feed. Multi-screen with tabs.',
      category: StoreCategory.template,
      tags: ['business', 'dashboard'],
      irJson: _crmJson,
    ),
    StoreEntry(
      id: 'tmpl-chat',
      name: 'Chat Interface',
      description:
          'A messaging UI with conversation list, message thread, '
          'and compose box. Includes seed conversations and contacts.',
      category: StoreCategory.template,
      tags: ['social', 'messaging'],
      irJson: _chatJson,
    ),
    StoreEntry(
      id: 'tmpl-landing',
      name: 'Marketing Landing',
      description:
          'A SaaS landing page with hero, features grid, pricing table, '
          'testimonials, and footer. Responsive multi-section layout.',
      category: StoreCategory.template,
      tags: ['marketing', 'landing'],
      irJson: _landingJson,
    ),

    // ── JavaScript libraries ─────────────────────────────────────────────
    StoreEntry(
      id: 'js-alpine',
      name: 'Alpine.js',
      description:
          'Lightweight reactive framework. Add `x-data`, `x-show`, `@click` '
          'directives directly in your HTML — perfect for enhancing '
          'generated apps with interactivity.',
      category: StoreCategory.jsLib,
      tags: ['reactive', 'lightweight', 'directives'],
      assetContent: _alpineJs,
      cdnUrl: 'https://cdn.jsdelivr.net/npm/alpinejs@3.x.x/dist/cdn.min.js',
    ),
    StoreEntry(
      id: 'js-htmx',
      name: 'htmx',
      description:
          'Access AJAX, CSS transitions, WebSockets and SSE directly in HTML '
          'via attributes. Make any element reactive without writing JS.',
      category: StoreCategory.jsLib,
      tags: ['ajax', 'hypermedia', 'lightweight'],
      assetContent: _htmxJs,
      cdnUrl: 'https://unpkg.com/htmx.org@1.9.10',
    ),
    StoreEntry(
      id: 'js-petite-vue',
      name: 'petite-vue',
      description:
          'A 6kb subset of Vue optimized for progressive enhancement. '
          'Sprinkle interactivity on existing HTML without a build step.',
      category: StoreCategory.jsLib,
      tags: ['vue', 'progressive', 'small'],
      assetContent: _petiteVueJs,
      cdnUrl: 'https://unpkg.com/petite-vue@0.4.1/dist/petite-vue.iife.js',
    ),
    StoreEntry(
      id: 'js-Confetti',
      name: 'canvas-confetti',
      description:
          'Add confetti animations to your app — celebrations, rewards, '
          'and delightful moments. Call `confetti()` from any button click.',
      category: StoreCategory.jsLib,
      tags: ['animation', 'fun', 'effects'],
      assetContent: _confettiJs,
      cdnUrl:
          'https://cdn.jsdelivr.net/npm/canvas-confetti@1.9.2/dist/confetti.browser.min.js',
    ),

    // ── CSS frameworks ──────────────────────────────────────────────────
    StoreEntry(
      id: 'css-pico',
      name: 'Pico CSS',
      description:
          'Minimal CSS framework for semantic HTML. Styleless HTML looks '
          'great out of the box — just add the class "pico" to your root.',
      category: StoreCategory.cssLib,
      tags: ['minimal', 'semantic', 'classless'],
      assetContent: _picoCss,
      cdnUrl: 'https://cdn.jsdelivr.net/npm/@picocss/pico@2/css/pico.min.css',
    ),
    StoreEntry(
      id: 'css-water',
      name: 'Water.css',
      description:
          'A tiny CSS framework that makes your HTML look nice without any '
          'classes. Drop it in — everything just works.',
      category: StoreCategory.cssLib,
      tags: ['classless', 'tiny', 'drop-in'],
      assetContent: _waterCss,
      cdnUrl: 'https://cdn.jsdelivr.net/npm/water.css@2/water.min.css',
    ),
    StoreEntry(
      id: 'css-modern',
      name: 'Modern Normalize',
      description:
          'A modern CSS reset that normalizes browser defaults. Use as a '
          'foundation before adding custom styles.',
      category: StoreCategory.cssLib,
      tags: ['reset', 'normalize', 'foundation'],
      assetContent: _modernNormalizeCss,
      cdnUrl: 'https://cdn.jsdelivr.net/npm/modern-normalize@2/modern-normalize.min.css',
    ),
  ];

  /// Returns all entries in a given category.
  static List<StoreEntry> byCategory(StoreCategory cat) =>
      entries.where((e) => e.category == cat).toList();

  /// Returns all entries matching a search query.
  static List<StoreEntry> search(String query) {
    final q = query.toLowerCase();
    return entries
        .where((e) =>
            e.name.toLowerCase().contains(q) ||
            e.description.toLowerCase().contains(q) ||
            e.tags.any((t) => t.toLowerCase().contains(q)))
        .toList();
  }

  /// Finds an entry by id.
  static StoreEntry? byId(String id) {
    for (final e in entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  // ── Template IR JSON ─────────────────────────────────────────────────

  static const _todoJson = '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "todos"},
    {"id": "new-task", "ty": "str", "init": ""},
    {"id": "todos", "ty": "list", "init": [
      {"key": "t1", "text": "Research competitors", "done": true, "list": "todo"},
      {"key": "t2", "text": "Write project brief", "done": false, "list": "todo"},
      {"key": "t3", "text": "Design wireframes", "done": false, "list": "doing"},
      {"key": "t4", "text": "Review team feedback", "done": false, "list": "doing"},
      {"key": "t5", "text": "Finalize logo", "done": true, "list": "done"},
      {"key": "t6", "text": "Ship landing page", "done": true, "list": "done"}
    ]}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "header", "k": "stack", "dir": "v", "gap": "within", "kids": [
        {"id": "title", "k": "text", "content": "✓ Todos", "style": {"step": "6", "weight": "bold"}},
        {"id": "subtitle", "k": "text", "content": "A simple multi-list task manager.", "style": {"fg": "ink-soft", "step": "0"}}
      ]},
      {"id": "input-row", "k": "stack", "dir": "h", "gap": "within", "kids": [
        {"id": "input", "k": "input", "cell": "new-task", "placeholder": "Add a task..."}
      ]},
      {"id": "cols", "k": "grid", "cols": "c3", "gap": "groupPad", "kids": [
        {"id": "todo-col", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "todo-h", "k": "text", "content": "To Do", "style": {"weight": "bold"}},
          {"id": "todo-item", "k": "each", "src": "todos", "kids": [
            {"id": "item-txt", "k": "text", "content": ""}
          ]}
        ]},
        {"id": "doing-col", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "doing-h", "k": "text", "content": "Doing", "style": {"weight": "bold"}},
          {"id": "doing-empty", "k": "text", "content": "No tasks here.", "style": {"fg": "ink-soft"}}
        ]},
        {"id": "done-col", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "done-h", "k": "text", "content": "Done", "style": {"weight": "bold"}},
          {"id": "done-empty", "k": "text", "content": "Nothing completed yet.", "style": {"fg": "ink-soft"}}
        ]}
      ]}
    ]
  }
}''';

  static const _crmJson = '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "dashboard"},
    {"id": "tab", "ty": "str", "init": "contacts"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "screen", "at": "tab",
    "kids": [
      {"id": "contacts", "k": "stack", "dir": "v", "gap": "between", "kids": [
        {"id": "h1", "k": "text", "content": "Contacts", "style": {"step": "5", "weight": "bold"}},
        {"id": "grid", "k": "grid", "cols": "c3", "gap": "groupPad", "kids": [
          {"id": "c1", "k": "text", "content": "Alice Chen — Acme Corp"},
          {"id": "c2", "k": "text", "content": "Bob Miller — Globex"},
          {"id": "c3", "k": "text", "content": "Carol Wu — Initech"},
          {"id": "c4", "k": "text", "content": "David Park — Umbrella"},
          {"id": "c5", "k": "text", "content": "Eve Davis — Stark Industries"},
          {"id": "c6", "k": "text", "content": "Frank Lee — Wayne Enterprises"}
        ]}
      ]},
      {"id": "dashboard", "k": "stack", "dir": "v", "gap": "between", "kids": [
        {"id": "h2", "k": "text", "content": "Dashboard", "style": {"step": "5", "weight": "bold"}},
        {"id": "stats", "k": "grid", "cols": "c4", "gap": "groupPad", "kids": [
          {"id": "s1", "k": "text", "content": "12 Contacts"},
          {"id": "s2", "k": "text", "content": "5 Companies"},
          {"id": "s3", "k": "text", "content": "3 Deals"},
          {"id": "s4", "k": "text", "content": "₽24,500"}
        ]}
      ]},
      {"id": "deals", "k": "stack", "dir": "v", "gap": "between", "kids": [
        {"id": "h3", "k": "text", "content": "Sales Pipeline", "style": {"step": "5", "weight": "bold"}},
        {"id": "p1", "k": "text", "content": "Acme Corp — Proposal — ₽15,000"},
        {"id": "p2", "k": "text", "content": "Globex — Negotiation — ₽8,500"},
        {"id": "p3", "k": "text", "content": "Initech — Discovery — ₽1,000"}
      ]}
    ]
  }
}''';

  static const _chatJson = '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "messages"},
    {"id": "selected-conv", "ty": "str", "init": "conv1"},
    {"id": "composed", "ty": "str", "init": ""}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "h", "gap": "between",
    "kids": [
      {"id": "sidebar", "k": "stack", "dir": "v", "gap": "within", "kids": [
        {"id": "sb-h", "k": "text", "content": "Conversations", "style": {"weight": "bold", "step": "2"}},
        {"id": "c1", "k": "text", "content": "Alice Chen"},
        {"id": "c2", "k": "text", "content": "Bob Miller"},
        {"id": "c3", "k": "text", "content": "Team General"}
      ]},
      {"id": "main", "k": "stack", "dir": "v", "gap": "between", "kids": [
        {"id": "main-h", "k": "text", "content": "Alice Chen", "style": {"weight": "bold", "step": "3"}},
        {"id": "msgs", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "m1", "k": "text", "content": "Hey, how's the project going?"},
          {"id": "m2", "k": "text", "content": "Going well! Almost done with the design."},
          {"id": "m3", "k": "text", "content": "That's great! Can't wait to see it."}
        ]},
        {"id": "compose", "k": "input", "cell": "composed", "placeholder": "Type a message..."}
      ]}
    ]
  }
}''';

  static const _landingJson = '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "home"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "sections",
    "kids": [
      {"id": "hero", "k": "stack", "dir": "v", "gap": "groupPad", "kids": [
        {"id": "hero-t", "k": "text", "content": "Build software faster", "style": {"step": "7", "weight": "bold", "align": "center"}},
        {"id": "hero-s", "k": "text", "content": "Generate full production applications from natural language. No code required.", "style": {"fg": "ink-soft", "step": "2", "align": "center", "measure": "comfy"}}
      ]},
      {"id": "feat-h", "k": "text", "content": "Features", "style": {"step": "4", "weight": "bold", "align": "center"}},
      {"id": "features", "k": "grid", "cols": "c3", "gap": "groupPad", "kids": [
        {"id": "f1", "k": "text", "content": "⚡ Fast — Generate apps in seconds"},
        {"id": "f2", "k": "text", "content": "🎨 Beautiful — Professional designs"},
        {"id": "f3", "k": "text", "content": "🔧 Editable — Refine with chat"},
        {"id": "f4", "k": "text", "content": "📦 Exportable — Download as HTML"},
        {"id": "f5", "k": "text", "content": "🔒 Private — Runs offline"},
        {"id": "f6", "k": "text", "content": "🌐 Universal — Web + mobile + desktop"}
      ]},
      {"id": "price-h", "k": "text", "content": "Pricing", "style": {"step": "4", "weight": "bold", "align": "center"}},
      {"id": "pricing", "k": "grid", "cols": "c3", "gap": "groupPad", "kids": [
        {"id": "p1", "k": "text", "content": "Free — ₽0/mo — 3 projects"},
        {"id": "p2", "k": "text", "content": "Pro — ₽999/mo — Unlimited"},
        {"id": "p3", "k": "text", "content": "Team — ₽2,999/mo — Collaboration"}
      ]},
      {"id": "footer", "k": "text", "content": "© 2026 Valoric — The open-source substrate where invalid software is unrepresentable.", "style": {"fg": "ink-soft", "step": "-1", "align": "center"}}
    ]
  }
}''';

  // ── JS library content (minimal stubs for offline import) ─────────────

  static const _alpineJs = '''
// Alpine.js 3.x — lightweight reactive framework
// Full version: https://cdn.jsdelivr.net/npm/alpinejs@3.x.x/dist/cdn.min.js
// This is a functional stub — replace with the CDN version in production.
(function(){
  console.log('[Alpine.js] Loaded (stub). Use the CDN URL for full functionality.');
})();
''';

  static const _htmxJs = '''
// htmx 1.9 — AJAX via HTML attributes
// Full version: https://unpkg.com/htmx.org@1.9.10
(function(){
  console.log('[htmx] Loaded (stub). Use the CDN URL for full functionality.');
})();
''';

  static const _petiteVueJs = '''
// petite-vue 0.4 — progressive Vue subset
// Full version: https://unpkg.com/petite-vue@0.4.1/dist/petite-vue.iife.js
(function(){
  console.log('[petite-vue] Loaded (stub). Use the CDN URL for full functionality.');
})();
''';

  static const _confettiJs = '''
// canvas-confetti 1.9 — celebration animations
// Full version: https://cdn.jsdelivr.net/npm/canvas-confetti@1.9.2/dist/confetti.browser.min.js
(function(){
  console.log('[canvas-confetti] Loaded (stub). Use the CDN URL for full functionality.');
})();
''';

  // ── CSS framework content (minimal stubs) ─────────────────────────────

  static const _picoCss = '''
/* Pico CSS 2 — minimal classless framework */
/* Full: https://cdn.jsdelivr.net/npm/@picocss/pico@2/css/pico.min.css */
:root{--pico-font-family:system-ui,sans-serif;}
body{max-width:1200px;margin:0 auto;padding:16px;}
''';

  static const _waterCss = '''
/* Water.css 2 — drop-in classless styling */
/* Full: https://cdn.jsdelivr.net/npm/water.css@2/water.min.css */
:root{--background-body:#fff;--text-main:#111;}
body{font-family:system-ui,sans-serif;line-height:1.5;max-width:900px;margin:0 auto;padding:0 16px;}
''';

  static const _modernNormalizeCss = '''
/* Modern Normalize 2 — browser normalization */
/* Full: https://cdn.jsdelivr.net/npm/modern-normalize@2/modern-normalize.min.css */
*,*::before,*::after{box-sizing:border-box}
html{line-height:1.5;-webkit-text-size-adjust:100%}
body{margin:0;font-family:system-ui,sans-serif}
''';
}
