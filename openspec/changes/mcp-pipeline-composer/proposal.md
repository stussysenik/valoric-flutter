# Proposal: composition-engine

## Why

Flutter's ecosystem is massive — thousands of packages, dozens of state patterns
(Riverpod, BLoC, Provider, GetX), infinite widget combinations. That's the power.
The missing piece isn't more widgets; it's the **composition algorithm** that
selects the right widgets, the right state pattern, the right packages, and
wires them into a well-architected app.

Every AI app generator produces `StatefulWidget` spaghetti. Nobody has solved
*correct composition*. That's the moat. Valoric's IR algebra + evaluator already
give us the substrate; this change makes the generation algorithm produce
**production-grade architecture** — Riverpod for server/shared state, BLoC for
complex event flows, typed data layers, proper package selection — and exports
a clean Flutter project.

## What Changes

- **Composition algorithm (core).** Extend the generator + emitter to decide:
  widget tree structure, state management pattern per feature (Riverpod vs
  BLoC), data models + API client stubs, and pubspec dependencies. The algorithm
  *selects* from the ecosystem, doesn't hardcode.
- **Riverpod-primary output.** 80% of state via Riverpod (modern default, less
  boilerplate). BLoC for event-driven complexity (multi-step flows, real-time,
  undo/redo). The algorithm chooses per feature.
- **Typed data layer.** Generated models, API client stubs, async/error/loading
  states, bindings connecting data → state → widgets.
- **Project export.** Full Flutter project: `lib/` (features/, core/, data/),
  `pubspec.yaml` with correct deps, clean architecture. The deliverable — `flutter
  run` works out of the box.
- **Stripe monetization from day one.** Credit gating on generation + export,
  buy-credits flow, webhook mints credits. Revenue path ships with the product,
  not after.
- **Inspector (light tweak).** Adjust architecture without code: swap a state
  pattern, rebind a data source, tweak layout. No code editor — the algorithm
  regenerates on tweak.

## Capabilities

### New Capabilities
- `composition-algorithm`: NL → widget tree + state pattern + data layer + deps.
  Picks Riverpod vs BLoC per feature, selects packages, emits clean architecture.
- `project-export`: Full Flutter project generation (lib/, pubspec, deps).
- `stripe-credit-gating`: Burn credits before generation; insufficient → buy.
- `buy-credits-flow`: Package selection → Stripe Checkout → webhook mints credits.
- `inspector-tweak`: Adjust architecture without editing code.

### Modified Capabilities
- `generator-seam`: Extended to output architecture-aware IR (state annotations,
  data bindings, package refs).
- `emitter`: Generates Riverpod providers / BLoC events+states alongside widgets.

## Impact

- **Affected code:**
  - `lib/src/ai/system_prompt.dart` — extended: composition rules, Riverpod/BLoC
    selection criteria, package selection, data layer generation.
  - `lib/src/emit/emit.dart` — extended: emit providers, blocs, models, pubspec.
  - `lib/src/builder/project_export.dart` — new: assemble + download Flutter project.
  - `lib/src/builder/builder_screen.dart` — modified: credit gating on generate.
  - `lib/src/builder/credit_balance_widget.dart` — new (or reuse existing).
  - `lib/src/builder/buy_credits_sheet.dart` — new (or reuse existing).
- **Flutter ecosystem:** Generated apps pull real packages (flutter_riverpod,
  flutter_bloc, dio, etc.) — the algorithm composes the ecosystem.
- **Stripe:** Checkout session + webhook (reuse existing Convex functions).
- **Tests:** New `test/emit/`, `test/ai/` tests. Existing suite stays green.
- **Non-goals:** Screenshot/Figma input (v2), pipeline composer, IDE, runtime
  marketplace. Ship composition quality + Stripe first.
