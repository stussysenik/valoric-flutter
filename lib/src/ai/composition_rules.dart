import '../ir/ir.dart';

// The composition algorithm — the moat.
//
// Flutter's ecosystem is massive: thousands of packages, multiple state patterns
// (Riverpod, BLoC, Provider, GetX), infinite widget combinations. The missing piece
// isn't more widgets — it's the intelligence that selects the right pattern per
// feature and composes them into a coherent, production-grade architecture.
//
// This module is that intelligence. It is a PURE function: a feature description goes
// in, architecture decisions come out. No side effects, no IO, fully testable.
// It serves two seats:
//
//   1. Prompt-time — [analyze] a user's prompt and return which patterns/packages
//      the system prompt should recommend, so the LLM generates architecture-aware IR.
//   2. Validate-time — [validate] the LLM's architecture choices are sound, so the
//      repair loop can correct bad decisions.
//
// The rule is simple: Riverpod for 80% (server state, shared state, forms, async
// data — simpler, less boilerplate), BLoC for the 20% that earns it (multi-step
// flows, real-time sync, undo/redo, event→state machines). The algorithm decides
// per feature based on signals in the prompt.

/// The two state patterns the algorithm selects between. Riverpod is the default;
// BLoC is escalated to only when the feature demands event-driven complexity.
enum StatePattern {
  /// Riverpod — the modern default. Use for server state, shared state, forms,
  /// async data, and most UI state. Less boilerplate, composable, testable.
  riverpod,

  /// BLoC — escalate to this for multi-step flows, real-time sync, undo/redo,
  /// event→state machines, and complex business logic. More structure, more
  /// boilerplate, worth it only when events matter.
  bloc;

  String get label => this == StatePattern.riverpod ? 'Riverpod' : 'BLoC';

  /// The pubspec dependencies this pattern requires.
  List<String> get packages => switch (this) {
        StatePattern.riverpod => ['flutter_riverpod', 'hooks_riverpod'],
        StatePattern.bloc => ['flutter_bloc', 'bloc', 'equatable'],
      };
}

/// A typed data model the generated app needs.
class DataModel {
  final String name;
  final List<ModelField> fields;
  final bool hasKey;

  const DataModel({required this.name, required this.fields, this.hasKey = false});

  Map<String, Object?> toJson() => {
        'name': name,
        'fields': [for (final f in fields) f.toJson()],
        'hasKey': hasKey,
      };
}

class ModelField {
  final String name;
  final String dartType;

  const ModelField(this.name, this.dartType);

  Map<String, Object?> toJson() => {'name': name, 'type': dartType};
}

/// The architecture decision for a single feature within the app.
class FeatureArchitecture {
  final String feature;
  final StatePattern pattern;
  final List<DataModel> models;
  final List<String> packages;
  final String reason;

  const FeatureArchitecture({
    required this.feature,
    required this.pattern,
    required this.models,
    required this.packages,
    required this.reason,
  });

  Map<String, Object?> toJson() => {
        'feature': feature,
        'pattern': pattern.name,
        'models': [for (final m in models) m.toJson()],
        'packages': packages,
        'reason': reason,
      };
}

/// The complete architecture decision for an app.
class AppArchitecture {
  final List<FeatureArchitecture> features;
  final List<String> allPackages;
  final StatePattern primary;

  const AppArchitecture({
    required this.features,
    required this.allPackages,
    required this.primary,
  });

  Map<String, Object?> toJson() => {
        'features': [for (final f in features) f.toJson()],
        'packages': allPackages,
        'primary': primary.name,
      };
}

/// The composition algorithm. Pure function: prompt → architecture decisions.
class CompositionRules {
  /// Analyze a user's prompt and return the recommended architecture.
  ///
  /// This is the core decision engine. It scans the prompt for signals and
  /// selects Riverpod (default) or BLoC (escalated) per feature.
  static AppArchitecture analyze(String prompt) {
    final lower = prompt.toLowerCase();
    final features = <FeatureArchitecture>[];
    final packageSet = <String>{'flutter_riverpod', 'hooks_riverpod'};

    // --- Detect features and assign patterns ---

    // Multi-step flows, wizards, onboarding → BLoC (event-driven).
    if (_matches(lower, [
      'multi-step', 'wizard', 'onboarding', 'checkout flow', 'sign up flow',
      'registration', 'step by step', 'multi-page form', 'guided',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Multi-step flow',
        pattern: StatePattern.bloc,
        models: const [
          DataModel(name: 'FlowStep', fields: [
            ModelField('id', 'String'),
            ModelField('title', 'String'),
            ModelField('isComplete', 'bool'),
          ]),
        ],
        packages: StatePattern.bloc.packages,
        reason: 'Multi-step flows are event-driven state machines — BLoC models the step transitions explicitly.',
      ));
      packageSet.addAll(StatePattern.bloc.packages);
    }

    // Real-time, live sync, WebSocket → BLoC (event streams).
    if (_matches(lower, [
      'real-time', 'live sync', 'websocket', 'chat', 'live update',
      'collaborative', 'presence', 'typing indicator',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Real-time sync',
        pattern: StatePattern.bloc,
        models: const [
          DataModel(name: 'SyncEvent', fields: [
            ModelField('type', 'String'),
            ModelField('payload', 'Map<String, dynamic>'),
            ModelField('timestamp', 'DateTime'),
          ]),
        ],
        packages: StatePattern.bloc.packages,
        reason: 'Real-time streams are event-driven — BLoC handles event streams cleanly.',
      ));
      packageSet.addAll(StatePattern.bloc.packages);
    }

    // Undo/redo, history → BLoC (state snapshots).
    if (_matches(lower, [
      'undo', 'redo', 'history', 'version control', 'snapshot',
      'time travel', 'revert',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Undo/redo',
        pattern: StatePattern.bloc,
        models: const [
          DataModel(name: 'HistoryState', fields: [
            ModelField('snapshot', 'Map<String, dynamic>'),
            ModelField('label', 'String'),
          ]),
        ],
        packages: StatePattern.bloc.packages,
        reason: 'Undo/redo needs state snapshots — BLoC state history is the clean model.',
      ));
      packageSet.addAll(StatePattern.bloc.packages);
    }

    // Dashboard, KPI, analytics, list, feed → Riverpod (server state).
    if (_matches(lower, [
      'dashboard', 'kpi', 'analytics', 'metrics', 'chart', 'graph',
      'activity', 'feed', 'list', 'table', 'report', 'overview',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Dashboard / data display',
        pattern: StatePattern.riverpod,
        models: const [
          DataModel(name: 'Kpi', fields: [
            ModelField('label', 'String'),
            ModelField('value', 'String'),
            ModelField('trend', 'double'),
          ], hasKey: true),
        ],
        packages: StatePattern.riverpod.packages,
        reason: 'Dashboards fetch and display server state — Riverpod AsyncNotifier is the simplest model.',
      ));
    }

    // Forms, input, validation → Riverpod (form state).
    if (_matches(lower, [
      'form', 'input', 'validation', 'submit', 'signup', 'login',
      'profile', 'settings', 'survey',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Form',
        pattern: StatePattern.riverpod,
        models: const [
          DataModel(name: 'FormField', fields: [
            ModelField('value', 'String'),
            ModelField('error', 'String?'),
            ModelField('touched', 'bool'),
          ]),
        ],
        packages: StatePattern.riverpod.packages,
        reason: 'Form state is local and ephemeral — Riverpod Notifier is sufficient, BLoC is overkill.',
      ));
    }

    // Navigation, routing, tabs, screens → Riverpod (simple state).
    if (_matches(lower, [
      'navigation', 'routing', 'tabs', 'screens', 'router', 'menu',
      'sidebar', 'drawer', 'bottom nav',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Navigation',
        pattern: StatePattern.riverpod,
        models: const [],
        packages: const ['go_router'],
        reason: 'Navigation is simple state — Riverpod + go_router is the standard.',
      ));
      packageSet.add('go_router');
    }

    // HTTP, API, fetch, CRUD → Riverpod (async data).
    if (_matches(lower, [
      'api', 'fetch', 'http', 'crud', 'rest', 'graphql', 'request',
      'load data', 'save', 'create', 'update', 'delete',
    ])) {
      features.add(FeatureArchitecture(
        feature: 'Data fetching',
        pattern: StatePattern.riverpod,
        models: const [],
        packages: const ['dio', 'retrofit'],
        reason: 'Async data fetching — Riverpod AsyncNotifier + dio is the cleanest pattern.',
      ));
      packageSet.addAll(['dio', 'retrofit']);
    }

    // --- Default: if no features detected, recommend Riverpod for the whole app ---
    if (features.isEmpty) {
      features.add(FeatureArchitecture(
        feature: 'App state',
        pattern: StatePattern.riverpod,
        models: const [],
        packages: StatePattern.riverpod.packages,
        reason: 'Default to Riverpod — simpler, less boilerplate, covers most cases.',
      ));
    }

    // Determine primary pattern: BLoC if any feature uses it, else Riverpod.
    final primary = features.any((f) => f.pattern == StatePattern.bloc)
        ? StatePattern.bloc
        : StatePattern.riverpod;

    // Always include material + riverpod as baseline.
    packageSet.add('flutter_material');

    return AppArchitecture(
      features: features,
      allPackages: packageSet.toList()..sort(),
      primary: primary,
    );
  }

  /// Serialize an [AppArchitecture] decision into the IR [Architecture]
  /// algebra the project emitter consumes. Bridges the composition module
  /// (which owns the decision) to the kernel's export format without the
  /// emitter knowing about [StatePattern]. `StatePattern.name` already emits
  /// the parser's canonical `'riverpod'`/`'bloc'` strings, so the result
  /// round-trips through gate 1 unchanged.
  static Architecture toIrArchitecture(AppArchitecture decision) {
    return Architecture(
      primary: decision.primary.name,
      patterns: [
        for (final f in decision.features)
          PatternRef(
            feature: f.feature,
            pattern: f.pattern.name,
            reason: f.reason,
          ),
      ],
      packages: decision.allPackages,
    );
  }

  /// Validate that an LLM's architecture choices are sound. Returns a list of
  /// issues (empty = valid). Used by the repair loop to correct bad decisions.
  static List<String> validate(AppArchitecture arch) {
    final issues = <String>[];

    if (arch.features.isEmpty) {
      issues.add('No features detected — every app needs at least one feature.');
    }

    // Flag: BLoC used for simple features that should be Riverpod.
    for (final f in arch.features) {
      if (f.pattern == StatePattern.bloc && _isSimpleFeature(f.feature)) {
        issues.add(
            '${f.feature} uses BLoC but is simple — recommend Riverpod to reduce boilerplate.');
      }
    }

    // Flag: duplicate packages.
    final seen = <String>{};
    for (final p in arch.allPackages) {
      if (!seen.add(p)) {
        issues.add('Duplicate package: $p');
      }
    }

    return issues;
  }

  /// The system-prompt section that teaches the model these rules. Injected
  /// into [kIrSystemPrompt] so the LLM generates architecture-aware IR. Const
  /// so it can be interpolated into the const system prompt at no runtime cost.
  static const String kCompositionSection = '''
## Architecture composition — select the right pattern per feature

Your IR describes the UI tree. But a production app also needs state management.
Select the pattern per feature:

**Riverpod (default, ~80% of features):**
- Server state, async data, shared state, forms, navigation, simple UI state.
- Use `flutter_riverpod` + `hooks_riverpod`. AsyncNotifier for fetched data,
  Notifier for local state, StateNotifier for complex local state.
- Simpler, less boilerplate, composable, testable.

**BLoC (escalate only when earned, ~20% of features):**
- Multi-step flows, wizards, real-time sync, undo/redo, event→state machines.
- Use `flutter_bloc` + `bloc` + `equatable`. Events in, states out.
- More structure, more boilerplate — worth it only when events matter.

**Selection signals:**
- "multi-step", "wizard", "onboarding", "checkout flow" → BLoC
- "real-time", "live sync", "chat", "websocket" → BLoC
- "undo", "redo", "history" → BLoC
- "dashboard", "list", "feed", "analytics" → Riverpod
- "form", "input", "validation" → Riverpod
- "navigation", "routing", "tabs" → Riverpod + go_router
- "api", "fetch", "crud" → Riverpod + dio

**Packages (add to pubspec):**
- Baseline: flutter_riverpod, hooks_riverpod
- If any BLoC feature: flutter_bloc, bloc, equatable
- If routing: go_router
- If HTTP: dio, retrofit

In your output, include an `"architecture"` key at the document root (sibling to
v/cells/edges/root) describing the patterns and packages chosen:

"architecture": {
  "primary": "riverpod" | "bloc",
  "patterns": [
    { "feature": "<name>", "pattern": "riverpod" | "bloc", "reason": "<why>" }
  ],
  "packages": ["flutter_riverpod", ...]
}

This key is OPTIONAL metadata — the kernel ignores it, but the export uses it to
generate the correct state management code. Omit it only if the app is purely static.
''';

  /// Legacy accessor — returns [kCompositionSection]. Kept for any caller that
  /// invoked the old method form.
  static String systemPromptSection() => kCompositionSection;

  // --- helpers ----------------------------------------------------------------

  static bool _matches(String text, List<String> signals) {
    for (final s in signals) {
      if (text.contains(s)) return true;
    }
    return false;
  }

  static bool _isSimpleFeature(String feature) {
    const simple = {
      'Form',
      'Navigation',
      'Dashboard / data display',
      'Data fetching',
      'App state',
    };
    return simple.contains(feature);
  }
}
