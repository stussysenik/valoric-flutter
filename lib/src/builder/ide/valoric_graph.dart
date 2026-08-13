// The concrete Valoric architecture: every lib/src artifact as a node, every
// reads/yields/folds-into relationship as an edge. This is the single source of
// truth the canvas, file tree, and properties inspector all project — they
// cannot drift because they read the same records.
//
// Columns mirror the screenshot: KERNEL (substrate) → GUI (live projection) →
// PATTERNS (tooling + seams). Edges flow left-to-right as data flows: the IR is
// the spine the GUI walk and the patterns both hang off.

import 'architecture_graph.dart';

/// The canonical Valoric architecture graph. Built const so it is compiled once
/// and shared by every projection.
const valoricGraph = ArchitectureGraph(_nodes, _edges);

// --- KERNEL: the substrate. The IR is the spine; eval folds the ledger. ---
const _nodes = <ArchNode>[
  ArchNode(
    id: 'ir',
    title: 'IR',
    subtitle: 'closed algebra',
    col: ArchColumn.kernel,
    rank: 0,
    kind: ArchKind.kernelCore,
    files: ['src/ir/ir.dart'],
    law: '9 kinds, 5 types, exhaustive switches — the closed algebra.',
  ),
  ArchNode(
    id: 'eval',
    title: 'state = fold(ledger)',
    subtitle: 'the kernel',
    col: ArchColumn.kernel,
    rank: 1,
    kind: ArchKind.kernelCore,
    files: ['src/eval/eval.dart'],
    law: 'App is immutable data; runtime folds expression evaluation.',
  ),
  ArchNode(
    id: 'history',
    title: 'RtHistory',
    subtitle: 'append-only ledger',
    col: ArchColumn.kernel,
    rank: 2,
    kind: ArchKind.kernelCore,
    files: ['src/eval/history.dart'],
    law: 'Infinite branching time-travel; every interaction is a DevEvent.',
  ),
  ArchNode(
    id: 'parse',
    title: 'parse',
    subtitle: 'two gates',
    col: ArchColumn.kernel,
    rank: 3,
    kind: ArchKind.parser,
    files: ['src/ir/parse.dart'],
    law: 'Gate 1 shape, Gate 2 graph — the judge. Nothing is coerced.',
  ),
  ArchNode(
    id: 'scale',
    title: 'scale / style',
    subtitle: 'paint algebra',
    col: ArchColumn.kernel,
    rank: 4,
    kind: ArchKind.scaleStyle,
    files: ['src/scale/scale.dart', 'src/scale/style.dart', 'src/scale/parametric.dart'],
    law: 'Paints, measures, ranks — the vocabulary the IR styles itself in.',
  ),
  ArchNode(
    id: 'canonical',
    title: 'canonical',
    subtitle: 'canonical JSON',
    col: ArchColumn.kernel,
    rank: 5,
    kind: ArchKind.scaleStyle,
    files: ['src/canonical/canonical.dart', 'src/canonical/json_value.dart'],
    law: 'Total, deterministic JSON reader — the wire is the algebra.',
  ),

  // --- GUI: the live projection. Emit walks IR into a widget tree holding Rt. ---
  ArchNode(
    id: 'emit',
    title: 'emit target',
    subtitle: 'IR → widget tree',
    col: ArchColumn.gui,
    rank: 0,
    kind: ArchKind.emitWalk,
    files: ['src/emit/emit.dart'],
    law: 'Exhaustive 9-kind walk; adding a kind breaks this file at compile time.',
  ),
  ArchNode(
    id: 'app',
    title: 'App',
    subtitle: 'the running app',
    col: ArchColumn.gui,
    rank: 1,
    kind: ArchKind.appShell,
    files: ['main.dart'],
    law: 'A prompt becomes a live, interactive app.',
  ),
  ArchNode(
    id: 'shell',
    title: 'shell',
    subtitle: 'the builder surface',
    col: ArchColumn.gui,
    rank: 2,
    kind: ArchKind.appShell,
    files: ['src/builder/builder_screen.dart'],
    law: 'Generation seam + ledger + time-travel, composed.',
  ),
  ArchNode(
    id: 'design',
    title: 'design system',
    subtitle: 'switchable chrome',
    col: ArchColumn.gui,
    rank: 3,
    kind: ArchKind.designSystem,
    files: [
      'src/design/design_system.dart',
      'src/design/native_design_system.dart',
      'src/design/minimal_design_system.dart',
      'src/design/token_design_system.dart',
    ],
    law: 'Native / Minimal / Token — one scope, three philosophies.',
  ),

  // --- PATTERNS: the tooling + seams. Generators, corpus, diagnostics. ---
  ArchNode(
    id: 'generators',
    title: 'AI generators',
    subtitle: 'cerebras / mock',
    col: ArchColumn.patterns,
    rank: 0,
    kind: ArchKind.generator,
    files: [
      'src/ai/generator.dart',
      'src/ai/cerebras_generator.dart',
      'src/ai/mock_generator.dart',
      'src/ai/system_prompt.dart',
    ],
    law: 'Injected at launch via VALORIC_GENERATOR; same seam, any backend.',
  ),
  ArchNode(
    id: 'corpus',
    title: 'corpus',
    subtitle: 'seeded documents',
    col: ArchColumn.patterns,
    rank: 1,
    kind: ArchKind.corpus,
    files: ['src/corpus/todos_corpus.dart', 'assets/corpus/todos.json'],
    law: 'Compile-time const embed — the examples that ship in the box.',
  ),
  ArchNode(
    id: 'wizard',
    title: 'wizard',
    subtitle: 'interview → prompt',
    col: ArchColumn.patterns,
    rank: 2,
    kind: ArchKind.designSystem,
    files: ['src/wizard/interview_wizard.dart'],
    law: 'Four answers fold into one generation prompt.',
  ),
  ArchNode(
    id: 'tiling',
    title: 'tiling WM',
    subtitle: 'binary split-tree',
    col: ArchColumn.patterns,
    rank: 3,
    kind: ArchKind.appShell,
    files: ['src/builder/tiling/tiling.dart'],
    law: 'i3/sway-style immutable split-tree window manager.',
  ),
  ArchNode(
    id: 'inspector',
    title: 'inspector',
    subtitle: 'live object mirror',
    col: ArchColumn.patterns,
    rank: 4,
    kind: ArchKind.appShell,
    files: ['src/builder/smalltalk_inspector.dart'],
    law: 'Smalltalk-80 live object inspector + parametric tuner.',
  ),
];

/// Edges flow left→right as data/control flows. The canvas draws these; the
/// inspector lists a node's relations by scanning this list.
const _edges = <ArchEdge>[
  // IR is the spine everything hangs off.
  ArchEdge('ir', 'eval', label: 'is folded by'),
  ArchEdge('ir', 'emit', label: 'is walked by'),
  ArchEdge('ir', 'parse', label: 'is read by'),
  ArchEdge('ir', 'scale', label: 'styles itself in'),
  ArchEdge('ir', 'canonical', label: 'is serialized by'),
  // Eval folds the ledger into state the GUI reads.
  ArchEdge('eval', 'emit', label: 'folds state for'),
  ArchEdge('history', 'eval', label: 'records every'),
  // Emit projects the running app.
  ArchEdge('emit', 'app', label: 'renders'),
  ArchEdge('app', 'shell', label: 'controlled by'),
  // Patterns feed the kernel.
  ArchEdge('generators', 'parse', label: 'emits IR to'),
  ArchEdge('corpus', 'generators', label: 'seeds'),
  ArchEdge('wizard', 'generators', label: 'synthesizes prompt for'),
  ArchEdge('canonical', 'parse', label: 'feeds'),
  ArchEdge('scale', 'emit', label: 'parameterizes'),
  ArchEdge('inspector', 'eval', label: 'mirrors'),
  ArchEdge('design', 'shell', label: 'restyles'),
];
