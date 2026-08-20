# Design: composition-engine

## Context

Flutter's ecosystem is the raw material — thousands of packages, multiple state
patterns, infinite widget combinations. Valoric's IR + evaluator are the
substrate. This change builds the **composition algorithm** on top: the
intelligence that selects widgets, state patterns, packages, and data layers,
and emits a production-grade Flutter project. Ships with Stripe from day one.

## Goals / Non-Goals

**Goals**
- Composition algorithm: NL → correct widget tree + state pattern + data layer.
- Riverpod-primary (80%), BLoC for complex event flows — algorithm chooses.
- Typed data layer: models, API clients, async/error/loading states.
- Project export: full Flutter project, `flutter run` works out of box.
- Stripe credit gating + buy-credits flow ships with the product.
- Inspector for light architectural tweaks without code.
- Cross-platform: web preview now, desktop/mobile from shared IR.
- Launch today. Revenue path day one.

**Non-Goals**
- Screenshot/Figma input (v2).
- Pipeline composer, MCP runtime, marketplace.
- IDE, code editor, mobile-native shell.
- More than Riverpod + BLoC (cover 95% of use cases).

## Decisions

### D1 — Composition algorithm is the product
The algorithm selects from the ecosystem: which widgets, which state pattern
(Riverpod vs BLoC), which packages (dio, go_router, etc.), how data binds to
UI. It doesn't hardcode — it reasons per feature. This is the moat; everything
else (builder, export, Stripe) is packaging around it.

### D2 — Riverpod-primary, BLoC-where-it-earns-it
Default to Riverpod: simpler, less boilerplate, modern default. Escalate to
BLoC only for event-driven complexity (multi-step wizards, real-time sync,
undo/redo, event→state machines). The algorithm decides per feature based on
signals in the prompt (e.g., "steps" → BLoC, "fetch and display" → Riverpod).

### D3 — IR carries architecture annotations
Extend IR nodes with optional `state` and `data` annotations: which provider
or bloc owns this widget's state, which model it binds to. The emitter reads
these to generate the correct pattern. The canvas renderer ignores them (preview
just runs the eval). Clean separation: architecture metadata doesn't affect
preview.

### D4 — Export is the deliverable
The builder is the factory; the exported Flutter project is the product. Export
assembles: `lib/features/`, `lib/core/`, `lib/data/`, `pubspec.yaml` with
correct deps. User downloads a zip, opens in VS Code, `flutter run`. We don't
host, we don't lock in — the code is theirs.

### D5 — Stripe from day one
Generation and export burn credits. Insufficient credits → buy-credits flow.
Stripe Checkout redirect → webhook mints credits. Reuse existing Convex
functions. Revenue path ships with v1, not after.

### D6 — Inspector, not IDE
Light tweak surface: swap Riverpod↔BLoC, rebind a data source, adjust layout
params. The algorithm regenerates on change. No code editor — that's what VS
Code is for. Keeps the surface simple and the algorithm in control.

## Risks

| Risk | Mitigation |
|------|------------|
| Algorithm picks wrong pattern | Clear selection criteria in system prompt; self-correcting repair loop |
| Generated project doesn't compile | Export runs `flutter analyze` gate; refuse if not clean |
| Stripe integration delays launch | Credit gating ships day one; if webhook not ready, manual credit grant fallback |
| Ecosystem package churn | Pin major versions in pubspec; algorithm selects stable, popular packages |

## Migration

- New: `lib/src/ai/composition_rules.dart` — Riverpod/BLoC selection logic.
- New: `lib/src/builder/project_export.dart` — assemble + download project.
- New: `lib/src/builder/credit_balance_widget.dart`, `buy_credits_sheet.dart`.
- Modified: `system_prompt.dart`, `emit.dart`, `builder_screen.dart`.
- New tests: `test/emit/architecture_test.dart`, `test/ai/composition_test.dart`.
- Existing suite stays green.
