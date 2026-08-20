import 'package:flutter/material.dart';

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

  const AppTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.category,
    required this.prompt,
    required this.irJson,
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
];
