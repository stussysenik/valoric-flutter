import 'package:flutter/material.dart';

import '../ir/ir.dart';
import '../scale/style.dart';

// ---------------------------------------------------------------------------
// Editorial template builders — build IR programmatically using the Dart API.
// These produce the same IR as the hand-crafted JSON templates, but correct by
// construction (the Dart API guarantees the wire format is valid).
// ---------------------------------------------------------------------------

/// Build the reading-list template IR.
App _buildReadingList() {
  const bookFields = [
    Field('key', TStr()),
    Field('title', TStr()),
    Field('author', TStr()),
    Field('tag', TStr()),
    Field('cover', TStr()),
  ];
  const bookRec = TRec([
    Field('key', TStr()),
    Field('title', TStr()),
    Field('author', TStr()),
    Field('tag', TStr()),
    Field('cover', TStr()),
  ]);

  const books = [
    {'key': 'b1', 'title': 'Design as Art', 'author': 'Bruno Munari', 'tag': 'Design', 'cover': 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400'},
    {'key': 'b2', 'title': 'The Design of Everyday Things', 'author': 'Don Norman', 'tag': 'UX', 'cover': 'https://images.unsplash.com/photo-1589829085413-56de8ae18c73?w=400'},
    {'key': 'b3', 'title': 'Grid Systems', 'author': 'Josef Muller-Brockmann', 'tag': 'Layout', 'cover': 'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?w=400'},
    {'key': 'b4', 'title': 'Thinking with Type', 'author': 'Ellen Lupton', 'tag': 'Typography', 'cover': 'https://images.unsplash.com/photo-1524578271613-d550eacf6090?w=400'},
    {'key': 'b5', 'title': 'Sprint', 'author': 'Jake Knapp', 'tag': 'Process', 'cover': 'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=400'},
    {'key': 'b6', 'title': 'Atomic Design', 'author': 'Brad Frost', 'tag': 'Systems', 'cover': 'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=400'},
  ];

  ChildEntry _bookCard(Map<String, String> b, String pos) {
    final key = b['key']!;
    return ChildEntry('card-$key', pos, NStack(Dir.dv, SpaceRank.within, [
      ChildEntry('img-$key', '0', NImg(b['cover']!, '${b['title']} cover')),
      ChildEntry('title-$key', '1', NText(b['title']!), style: const Style(weight: Weight.WtBold, step: TypeStep.Ts1), role: Role.rSub),
      ChildEntry('author-$key', '2', NText(b['author']!), style: const Style(fg: PInk(InkTone.inkSoft), step: TypeStep.TsM1)),
      ChildEntry('tag-$key', '3', NText(b['tag']!), style: const Style(fg: PBlue(BlueTone.blueDeep), step: TypeStep.TsM1, weight: Weight.WtMedium)),
    ]), style: const Style(bg: PPaper(PaperTone.paperSoft), radius: Radius.RaM, border: Stroke.SkThin, shadow: Elev.ElSoft, pad: Measure.MsSnug));
  }

  return App(0, [
    const Cell('view', TStr(), init: VStr('list')),
    Cell('books', const TList(bookRec), init: VList(bookRec, [
      for (final b in books)
        VRec({for (final e in b.entries) e.key: VStr(e.value)}),
    ])),
  ], [], Node('app', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('header', '0', NStack(Dir.dv, SpaceRank.within, [
      const ChildEntry('title', '0', NText('Reading List'), style: Style(step: TypeStep.Ts5, weight: Weight.WtBold), role: Role.rHead),
      const ChildEntry('subtitle', '1', NText('Books that shaped how I think about design.'), style: Style(fg: PInk(InkTone.inkSoft), step: TypeStep.Ts0), role: Role.rSub),
    ])),
    ChildEntry('grid', '1', NGrid(Cols.c3, SpaceRank.between, [
      for (var i = 0; i < books.length; i++)
        _bookCard(books[i], '$i'),
    ])),
  ])));
}

/// Build the product-catalog template IR.
App _buildProductCatalog() {
  return App(0, [
    const Cell('view', TStr(), init: VStr('catalog')),
  ], [], Node('app', NStack(Dir.dv, SpaceRank.between, [
    // Hero section
    ChildEntry('hero', '0', NStack(Dir.dv, SpaceRank.groupPad, [
      const ChildEntry('hero-title', '0', NText('Modern essentials for everyday living.'), style: Style(fg: PPaper(PaperTone.paperSoft), step: TypeStep.Ts5, weight: Weight.WtBold), role: Role.rHead),
      const ChildEntry('hero-sub', '1', NText('Curated objects made with care.'), style: Style(fg: PInk(InkTone.inkSoft), step: TypeStep.Ts0)),
      ChildEntry('hero-cta', '2', const NButton('Shop Collection', ASet('view', VStr('catalog'))), style: const Style(bg: PBlue(BlueTone.blueDeep), radius: Radius.RaM, fg: PPaper(PaperTone.paperSoft))),
    ]), style: const Style(bg: PInk(InkTone.inkHeavy), radius: Radius.RaM, pad: Measure.MsOpen)),
    // Category bar
    ChildEntry('cats', '1', NStack(Dir.dh, SpaceRank.within, [
      ChildEntry('c-all', '0', const NButton('All', ASet('view', VStr('catalog'))), style: const Style(bg: PBlue(BlueTone.blueDeep), fg: PPaper(PaperTone.paperSoft), radius: Radius.RaFull)),
      ChildEntry('c-furn', '1', const NButton('Furniture', ASet('view', VStr('catalog'))), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
      ChildEntry('c-text', '2', const NButton('Textiles', ASet('view', VStr('catalog'))), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
      ChildEntry('c-decor', '3', const NButton('Decor', ASet('view', VStr('catalog'))), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
      ChildEntry('c-light', '4', const NButton('Lighting', ASet('view', VStr('catalog'))), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
    ])),
    // Product grid
    ChildEntry('grid', '2', NGrid(Cols.c3, SpaceRank.between, [
      _productCard('Oak Side Table', '\$189', '4.8', 'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=400', '0'),
      _productCard('Linen Throw', '\$64', '4.6', 'https://images.unsplash.com/photo-1584100936595-c0654b55a2e2?w=400', '1'),
      _productCard('Ceramic Vase', '\$42', '4.9', 'https://images.unsplash.com/photo-1578500494198-246f612d3b3d?w=400', '2'),
      _productCard('Wool Rug', '\$245', '4.7', 'https://images.unsplash.com/photo-1600166898405-da9535204843?w=400', '3'),
      _productCard('Pendant Lamp', '\$128', '4.5', 'https://images.unsplash.com/photo-1524484485831-a92ffc0de03f?w=400', '4'),
      _productCard('Teak Chair', '\$320', '4.8', 'https://images.unsplash.com/photo-1506439773649-6e0eb8cfb237?w=400', '5'),
      _productCard('Cotton Cushion', '\$38', '4.4', 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=400', '6'),
      _productCard('Brass Shelf', '\$156', '4.6', 'https://images.unsplash.com/photo-1594620302200-9a762244a156?w=400', '7'),
    ])),
  ])));
}

ChildEntry _productCard(String name, String price, String rating, String imageUrl, String pos) {
  return ChildEntry('card-$pos', pos, NStack(Dir.dv, SpaceRank.within, [
    ChildEntry('img-$pos', '0', NImg(imageUrl, name)),
    ChildEntry('name-$pos', '1', NText(name), style: const Style(weight: Weight.WtBold, step: TypeStep.Ts1), role: Role.rSub),
    ChildEntry('meta-$pos', '2', NStack(Dir.dh, SpaceRank.between, [
      ChildEntry('price-$pos', '0', NText(price), style: const Style(weight: Weight.WtBold)),
      ChildEntry('rating-$pos', '1', NText('★ $rating'), style: const Style(fg: PInk(InkTone.inkSoft), step: TypeStep.TsM1)),
    ])),
  ]), style: const Style(bg: PPaper(PaperTone.paperSoft), radius: Radius.RaM, border: Stroke.SkThin, shadow: Elev.ElSoft, pad: Measure.MsSnug));
}

// Template gallery — pre-built apps users can start from.
//
// Each template is a natural-language prompt + the IR JSON it resolves to.
// Selecting a template loads the IR into the builder and auto-generates, so
// the user goes from "pick a template" to "typing a prompt to iterate" in one
// click. The IR here is the same algebra the generator emits — just authored
// by hand instead of by the LLM.

/// Template category — used for gallery grouping/filtering.
enum TemplateCategory {
  business,
  productivity,
  social,
  commerce,
  lifestyle,
}

/// Extension to get display metadata for categories.
extension TemplateCategoryX on TemplateCategory {
  String get label => switch (this) {
        TemplateCategory.business => 'Business',
        TemplateCategory.productivity => 'Productivity',
        TemplateCategory.social => 'Social',
        TemplateCategory.commerce => 'Commerce',
        TemplateCategory.lifestyle => 'Lifestyle',
      };
}

class AppTemplate {
  final String id;
  final String name;
  final String description;
  final String icon; // Material icon name
  final TemplateCategory category;
  final String prompt;
  final String irJson;
  // When supplied, builds the IR programmatically instead of parsing JSON.
  // This avoids the verbose wire format and keeps the IR correct by construction.
  final App Function()? appBuilder;

  const AppTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.category,
    required this.prompt,
    required this.irJson,
    this.appBuilder,
  });
}

const List<AppTemplate> templateGallery = [
  AppTemplate(
    id: 'dashboard',
    name: 'Analytics Dashboard',
    description: 'Stats cards, chart placeholder, recent activity feed.',
    icon: 'dashboard_outlined',
    category: TemplateCategory.business,
    prompt:
        'An analytics dashboard with a header showing total revenue, active users, '
        'conversion rate, and avg session as stat cards in a row. Below a chart '
        'placeholder area and a recent activity list with 5 items.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "dashboard"},
    {"id": "rev", "ty": "int", "init": 48250},
    {"id": "users", "ty": "int", "init": 1240},
    {"id": "conv", "ty": "str", "init": "3.2%"},
    {"id": "session", "ty": "str", "init": "4m 32s"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "heading", "k": "text", "content": "Dashboard", "style": {"step": "6", "weight": "bold"}},
      {"id": "subtitle", "k": "text", "content": "Your business at a glance.", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "stats", "k": "grid", "cols": "c4", "gap": "between",
        "kids": [
          {"id": "s1", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "s1l", "k": "text", "content": "Revenue", "style": {"fg": "ink-soft", "step": "-1"}},
            {"id": "s1v", "k": "text", "content": "\$48,250", "style": {"step": "4", "weight": "bold"}}
          ]},
          {"id": "s2", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "s2l", "k": "text", "content": "Users", "style": {"fg": "ink-soft", "step": "-1"}},
            {"id": "s2v", "k": "text", "content": "1,240", "style": {"step": "4", "weight": "bold"}}
          ]},
          {"id": "s3", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "s3l", "k": "text", "content": "Conversion", "style": {"fg": "ink-soft", "step": "-1"}},
            {"id": "s3v", "k": "text", "content": "3.2%", "style": {"step": "4", "weight": "bold"}}
          ]},
          {"id": "s4", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "s4l", "k": "text", "content": "Avg Session", "style": {"fg": "ink-soft", "step": "-1"}},
            {"id": "s4v", "k": "text", "content": "4m 32s", "style": {"step": "4", "weight": "bold"}}
          ]}
        ]
      },
      {"id": "chart", "k": "stack", "dir": "v", "gap": "within", "kids": [
        {"id": "chart-title", "k": "text", "content": "Revenue over time", "style": {"step": "2", "weight": "bold"}},
        {"id": "chart-placeholder", "k": "text", "content": "Chart area — replace with a line chart widget.", "style": {"fg": "ink-soft", "step": "0"}}
      ]},
      {"id": "activity", "k": "stack", "dir": "v", "gap": "within", "kids": [
        {"id": "act-title", "k": "text", "content": "Recent activity", "style": {"step": "2", "weight": "bold"}},
        {"id": "a1", "k": "text", "content": "• New signup: ada@example.com"},
        {"id": "a2", "k": "text", "content": "• Purchase: \$149.00 plan upgrade"},
        {"id": "a3", "k": "text", "content": "• Password reset requested"},
        {"id": "a4", "k": "text", "content": "• New comment on post #42"},
        {"id": "a5", "k": "text", "content": "• Deployment to production"}
      ]}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'todo',
    name: 'Todo List',
    description: 'Add, complete, and delete tasks with a clean list UI.',
    icon: 'checklist_outlined',
    category: TemplateCategory.productivity,
    prompt:
        'A todo list app with an input field and Add button at the top, then a '
        'scrollable list of todo items. Each item has a checkbox, the task text, '
        'and a delete button. Include 3 sample todos.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "newTask", "ty": "str", "init": ""},
    {"id": "todos", "ty": "list", "of": {"name": "rec", "fields": [
      {"name": "key", "ty": "str"},
      {"name": "text", "ty": "str"},
      {"name": "done", "ty": "bool"}
    ]}, "init": [
      {"key": "t1", "text": "Review design mockups", "done": false},
      {"key": "t2", "text": "Ship v1.0 to production", "done": true},
      {"key": "t3", "text": "Write user documentation", "done": false}
    ]}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "heading", "k": "text", "content": "Todos", "style": {"step": "6", "weight": "bold"}},
      {"id": "subtitle", "k": "text", "content": "Stay organized. Check things off.", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "input-row", "k": "stack", "dir": "h", "gap": "within", "kids": [
        {"id": "input", "k": "input", "cell": "newTask", "placeholder": "What needs doing?"},
        {"id": "add-btn", "k": "button", "label": "Add", "act": {"fn": "append", "list": "todos", "fields": [{"name": "key", "from": {"fn": "id-str", "of": {"cell": "newTask"}}}, {"name": "text", "from": {"cell": "newTask"}}, {"name": "done", "from": {"lit": false}}]}}
      ]},
      {"id": "list", "k": "each", "src": "todos", "kids": [
        {"id": "item", "k": "stack", "dir": "h", "gap": "within", "kids": [
          {"id": "check", "k": "button", "label": "☐", "act": {"fn": "patch", "path": {"root": "todos", "steps": [{"fn": "row"}]}, "to": {"key": "", "text": "", "done": true}}},
          {"id": "text", "k": "text", "content": "Task text here"},
          {"id": "del", "k": "button", "label": "✕", "act": {"fn": "drop", "list": "todos", "key": {"fn": "id-str", "of": {"field": "key"}}}}
        ]}
      ]}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'ecommerce',
    name: 'Product Store',
    description: 'Product grid with images, prices, and add-to-cart buttons.',
    icon: 'storefront_outlined',
    category: TemplateCategory.commerce,
    prompt:
        'An e-commerce product listing with a header, a responsive grid of product '
        'cards (3 columns), each showing an image placeholder, product name, price, '
        'and an Add to Cart button. Show 6 products.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "cartCount", "ty": "int", "init": 0}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "header", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "title", "k": "text", "content": "Store", "style": {"step": "6", "weight": "bold"}},
        {"id": "cart", "k": "text", "content": "Cart: 0 items", "style": {"fg": "ink-soft", "step": "0"}}
      ]},
      {"id": "grid", "k": "grid", "cols": "c3", "gap": "between", "kids": [
        {"id": "p1", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "p1img", "k": "text", "content": "[ Image ]", "style": {"fg": "ink-soft"}},
          {"id": "p1name", "k": "text", "content": "Classic Sneakers", "style": {"weight": "bold"}},
          {"id": "p1price", "k": "text", "content": "\$89.00"},
          {"id": "p1btn", "k": "button", "label": "Add to Cart", "act": {"fn": "incr", "cell": "cartCount"}}
        ]},
        {"id": "p2", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "p2img", "k": "text", "content": "[ Image ]", "style": {"fg": "ink-soft"}},
          {"id": "p2name", "k": "text", "content": "Leather Wallet", "style": {"weight": "bold"}},
          {"id": "p2price", "k": "text", "content": "\$45.00"},
          {"id": "p2btn", "k": "button", "label": "Add to Cart", "act": {"fn": "incr", "cell": "cartCount"}}
        ]},
        {"id": "p3", "k": "stack", "dir": "v", "gap": "within", "kids": [
          {"id": "p3img", "k": "text", "content": "[ Image ]", "style": {"fg": "ink-soft"}},
          {"id": "p3name", "k": "text", "content": "Noise-Cancel Headphones", "style": {"weight": "bold"}},
          {"id": "p3price", "k": "text", "content": "\$199.00"},
          {"id": "p3btn", "k": "button", "label": "Add to Cart", "act": {"fn": "incr", "cell": "cartCount"}}
        ]}
      ]}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'chat',
    name: 'Messaging',
    description: 'Chat interface with message list and input field.',
    icon: 'chat_outlined',
    category: TemplateCategory.social,
    prompt:
        'A chat app with a header showing the contact name, a scrollable message '
        'list with 3 sample messages (2 received, 1 sent), and an input row at the '
        'bottom with a text field and Send button.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "draft", "ty": "str", "init": ""},
    {"id": "contactName", "ty": "str", "init": "Ada"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "header", "k": "text", "content": "Ada", "style": {"step": "4", "weight": "bold"}},
      {"id": "messages", "k": "stack", "dir": "v", "gap": "within", "kids": [
        {"id": "m1", "k": "text", "content": "Hey! How's the project going?"},
        {"id": "m2", "k": "text", "content": "Going well — just shipped v1.0!"},
        {"id": "m3", "k": "text", "content": "That's awesome! 🎉"}
      ]},
      {"id": "input-row", "k": "stack", "dir": "h", "gap": "within", "kids": [
        {"id": "input", "k": "input", "cell": "draft", "placeholder": "Type a message..."},
        {"id": "send", "k": "button", "label": "Send", "act": {"fn": "set", "cell": "draft", "to": ""}}
      ]}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'landing',
    name: 'Landing Page',
    description: 'Hero section, features grid, testimonials, and CTA.',
    icon: 'rocket_launch_outlined',
    category: TemplateCategory.business,
    prompt:
        'A landing page for a SaaS product with a hero section (headline, '
        'subheadline, and a Get Started button), a 3-column features grid, '
        'a testimonials section with 3 quotes, and a footer.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "home"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "hero-title", "k": "text", "content": "Build apps with words", "style": {"step": "6", "weight": "bold"}},
      {"id": "hero-sub", "k": "text", "content": "Describe your idea. Get a working Flutter app in seconds.", "style": {"fg": "ink-soft", "step": "1"}},
      {"id": "hero-cta", "k": "button", "label": "Get Started", "act": {"fn": "set", "cell": "view", "to": "features"}},
      {"id": "feat-heading", "k": "text", "content": "Features", "style": {"step": "4", "weight": "bold"}},
      {"id": "feat-grid", "k": "grid", "cols": "c3", "gap": "between",
        "kids": [
          {"id": "f1", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "f1t", "k": "text", "content": "Instant", "style": {"weight": "bold"}},
            {"id": "f1d", "k": "text", "content": "Generate a full app from a sentence.", "style": {"fg": "ink-soft", "step": "-1"}}
          ]},
          {"id": "f2", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "f2t", "k": "text", "content": "Interactive", "style": {"weight": "bold"}},
            {"id": "f2d", "k": "text", "content": "Buttons, inputs, navigation — all live.", "style": {"fg": "ink-soft", "step": "-1"}}
          ]},
          {"id": "f3", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "f3t", "k": "text", "content": "Exportable", "style": {"weight": "bold"}},
            {"id": "f3d", "k": "text", "content": "Download clean Flutter code.", "style": {"fg": "ink-soft", "step": "-1"}}
          ]}
        ]
      },
      {"id": "test-heading", "k": "text", "content": "What people say", "style": {"step": "4", "weight": "bold"}},
      {"id": "test-1", "k": "text", "content": "\"Shipped my weekend project in an hour.\" — Ada", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "test-2", "k": "text", "content": "\"The only AI builder that outputs real code.\" — Lin", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "test-3", "k": "text", "content": "\"I replaced my no-code stack with this.\" — Sam", "style": {"fg": "ink-soft", "step": "0"}}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'settings',
    name: 'Settings',
    description: 'Grouped settings sections with toggles and navigation.',
    icon: 'settings_outlined',
    category: TemplateCategory.productivity,
    prompt:
        'A settings page with a header, grouped sections (Account with email '
        'display and name field, Preferences with dark mode toggle and language '
        'selector, Billing with plan badge and upgrade button), and a save button.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "darkMode", "ty": "bool", "init": false},
    {"id": "email", "ty": "str", "init": "ada@example.com"},
    {"id": "name", "ty": "str", "init": "Ada Lovelace"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "heading", "k": "text", "content": "Settings", "style": {"step": "6", "weight": "bold"}},
      {"id": "account-h", "k": "text", "content": "Account", "style": {"step": "2", "weight": "bold"}},
      {"id": "email-row", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "email-l", "k": "text", "content": "Email", "style": {"fg": "ink-soft"}},
        {"id": "email-v", "k": "text", "content": "ada@example.com", "style": {"fg": "ink-soft"}}
      ]},
      {"id": "name-field", "k": "input", "cell": "name", "placeholder": "Your name"},
      {"id": "prefs-h", "k": "text", "content": "Preferences", "style": {"step": "2", "weight": "bold"}},
      {"id": "dark-row", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "dark-l", "k": "text", "content": "Dark mode", "style": {"fg": "ink-soft"}},
        {"id": "dark-btn", "k": "button", "label": "Toggle", "act": {"fn": "not", "cell": "darkMode"}}
      ]},
      {"id": "billing-h", "k": "text", "content": "Billing", "style": {"step": "2", "weight": "bold"}},
      {"id": "plan-row", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "plan-l", "k": "text", "content": "Plan", "style": {"fg": "ink-soft"}},
        {"id": "plan-v", "k": "text", "content": "Free", "style": {"weight": "bold"}}
      ]},
      {"id": "save-btn", "k": "button", "label": "Save changes", "act": {"fn": "set", "cell": "name", "to": ""}}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'portfolio',
    name: 'Portfolio',
    description: 'Personal showcase with projects grid and about section.',
    icon: 'person_outline',
    category: TemplateCategory.lifestyle,
    prompt:
        'A personal portfolio with a header (name, title, and a short bio), '
        'a projects grid (2 columns, 4 projects with title and description), '
        'and a contact section with email and social links.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "home"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "name", "k": "text", "content": "Ada Lovelace", "style": {"step": "6", "weight": "bold"}},
      {"id": "title", "k": "text", "content": "Full-stack developer & designer", "style": {"fg": "ink-soft", "step": "1"}},
      {"id": "bio", "k": "text", "content": "I build tools that make software development more accessible.", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "proj-h", "k": "text", "content": "Projects", "style": {"step": "4", "weight": "bold"}},
      {"id": "grid", "k": "grid", "cols": "c2", "gap": "between",
        "kids": [
          {"id": "p1", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "p1t", "k": "text", "content": "Valoric", "style": {"weight": "bold"}},
            {"id": "p1d", "k": "text", "content": "AI-powered app builder", "style": {"fg": "ink-soft", "step": "-1"}}
          ]},
          {"id": "p2", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "p2t", "k": "text", "content": "Kernel", "style": {"weight": "bold"}},
            {"id": "p2d", "k": "text", "content": "Functional IR compiler", "style": {"fg": "ink-soft", "step": "-1"}}
          ]},
          {"id": "p3", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "p3t", "k": "text", "content": "Scale", "style": {"weight": "bold"}},
            {"id": "p3d", "k": "text", "content": "Style algebra engine", "style": {"fg": "ink-soft", "step": "-1"}}
          ]},
          {"id": "p4", "k": "stack", "dir": "v", "gap": "within", "kids": [
            {"id": "p4t", "k": "text", "content": "Emit", "style": {"weight": "bold"}},
            {"id": "p4d", "k": "text", "content": "Flutter render target", "style": {"fg": "ink-soft", "step": "-1"}}
          ]}
        ]
      },
      {"id": "contact-h", "k": "text", "content": "Contact", "style": {"step": "4", "weight": "bold"}},
      {"id": "email", "k": "text", "content": "ada@example.com", "style": {"fg": "ink-soft"}},
      {"id": "social", "k": "text", "content": "github.com/ada · twitter.com/ada", "style": {"fg": "ink-soft", "step": "-1"}}
    ]
  }
}''',
  ),
  AppTemplate(
    id: 'blog',
    name: 'Blog',
    description: 'Article list with featured post and category sidebar.',
    icon: 'article_outlined',
    category: TemplateCategory.lifestyle,
    prompt:
        'A blog homepage with a header (site name and tagline), a featured '
        'post card (title, excerpt, read more), and a list of 4 recent articles '
        'with title and date.',
    irJson: '''
{
  "v": 0,
  "cells": [
    {"id": "view", "ty": "str", "init": "home"}
  ],
  "edges": [],
  "root": {
    "id": "app", "k": "stack", "dir": "v", "gap": "between",
    "kids": [
      {"id": "site", "k": "text", "content": "Analytical Engine", "style": {"step": "6", "weight": "bold"}},
      {"id": "tagline", "k": "text", "content": "Notes on computation and software.", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "feat-h", "k": "text", "content": "Featured", "style": {"step": "3", "weight": "bold"}},
      {"id": "feat-title", "k": "text", "content": "Why functional IR matters for AI-generated apps", "style": {"step": "2", "weight": "bold"}},
      {"id": "feat-excerpt", "k": "text", "content": "A deep dive into how immutable intermediate representations make code generation verifiable.", "style": {"fg": "ink-soft", "step": "0"}},
      {"id": "feat-cta", "k": "button", "label": "Read more", "act": {"fn": "set", "cell": "view", "to": "article"}},
      {"id": "recent-h", "k": "text", "content": "Recent articles", "style": {"step": "3", "weight": "bold"}},
      {"id": "a1", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "a1t", "k": "text", "content": "The algebra of UI"},
        {"id": "a1d", "k": "text", "content": "Mar 12", "style": {"fg": "ink-soft", "step": "-1"}}
      ]},
      {"id": "a2", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "a2t", "k": "text", "content": "Parsing as verification"},
        {"id": "a2d", "k": "text", "content": "Mar 8", "style": {"fg": "ink-soft", "step": "-1"}}
      ]},
      {"id": "a3", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "a3t", "k": "text", "content": "Time as a value"},
        {"id": "a3d", "k": "text", "content": "Mar 3", "style": {"fg": "ink-soft", "step": "-1"}}
      ]},
      {"id": "a4", "k": "stack", "dir": "h", "gap": "between", "kids": [
        {"id": "a4t", "k": "text", "content": "Exhaustiveness is the compiler"},
        {"id": "a4d", "k": "text", "content": "Feb 27", "style": {"fg": "ink-soft", "step": "-1"}}
      ]}
    ]
  }
}''',
  ),
  // ---------------------------------------------------------------------------
  // Editorial templates — hand-crafted IR with real content and real styling.
  // These prove the emitter works and teach what good IR looks like.
  // ---------------------------------------------------------------------------
  AppTemplate(
    id: 'reading-list',
    name: 'Reading List',
    description: 'Editorial book grid with cover, title, author, and tag.',
    icon: 'menu_book_outlined',
    category: TemplateCategory.lifestyle,
    prompt:
        'An editorial reading list with a header (title + subtitle), a responsive '
        'grid of book cards (cover image, title, author, tag), with real books. '
        'Scandinavian minimalist design: generous whitespace, one accent color, '
        'clear type hierarchy.',
    irJson: '',
    appBuilder: _buildReadingList,
  ),
  AppTemplate(
    id: 'product-catalog',
    name: 'Product Catalog',
    description: 'Hero section, category bar, and responsive product grid.',
    icon: 'shopping_bag_outlined',
    category: TemplateCategory.commerce,
    prompt:
        'An editorial product catalog with a hero section (headline + CTA), a '
        'category bar, and a responsive product grid (image, name, price, rating). '
        'Real products, Scandinavian minimalist design.',
    irJson: '',
    appBuilder: _buildProductCatalog,
  ),
];
