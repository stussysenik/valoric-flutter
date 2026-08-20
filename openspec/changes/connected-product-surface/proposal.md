# Proposal: connected-product-surface

## Why

Valoric's **backend is already complete** — the Convex webhook (signature verify → idempotency → mint credits), checkout-session creator, credit burn/mint mutations, and all seven schema tables exist and are wired. The Cerebras key and Stripe live keys are in `.env.local`. The kernel (IR → parse → eval → emit) is proven.

But the **Flutter client has never been connected to any of it.** The builder runs fully offline on the mock generator. `_generate()` *gates* on credits via `canAfford` but never *burns* after a successful generation, so the revenue loop is open. The 11 failing tests are SaaS-nav regressions in `root_scaffold` (the landing→demo→builder flow is half-built and broken). And the composition-engine project export (`project_emitter.dart` + `composition_rules.dart`) is a greenfield spike referencing an `app.architecture` field that doesn't exist on `App`.

The result: a complete backend powering a demo. This change connects the client to the backend, lands a green baseline, ties the project export to the generation loop, and unifies landing + demo + builder into one minimal connected flow.

**Why now:** The pieces are all built. The only missing work is client-side wiring. Every day the client stays disconnected is a day the product can't earn its first dollar.

## What Changes

- **Green baseline first.** Fix the 11 failing tests (6 `root_scaffold` SaaS-nav regressions, 2 kanban/poll IR templates, 2 emit, 1 parse). The builder surface must be stable before we wire money to it.
- **Live generation loop.** `_generate()` burns credits server-side (`credits:burn`) after a *successful* parse; a refused/failed generation refunds (no burn). Cerebras becomes the default generator when `VALORIC_GENERATOR=cerebras` + a key is present; mock stays the free/trial path. Insufficient credits surfaces the buy-credits flow.
- **Connected landing → demo → builder.** One minimal, coherent flow: the marketing landing's hero embeds the live MiniBuilder ("generate a real app in 10 seconds"), and "Start building" hands off to the builder preserving context. No disconnected screens.
- **Project export tied to the loop.** Finish wiring `project_emitter.dart` + `composition_rules.dart` into a real "Export project" action on a generated app. Add the optional `architecture` IR annotation the emitter reads. Export emits a multi-file Riverpod/BLoC Flutter project + `pubspec.yaml` the user can download and `flutter run`.
- **Stripe test mode for dev.** Build and verify the payment loop against Stripe **test keys** (`pk_test_`/`sk_test_`) so no real charges hit during development. Live keys stay in `.env.local` for production deploy. The Convex webhook is already implemented; this verifies it end-to-end against Stripe's test webhook signatures.

## Capabilities

### New Capabilities
- `credit-burn-on-success`: Server-side `credits:burn` after a successful generation; no burn on refusal/failure. Closes the revenue loop on the client side.
- `export-project-action`: A generated app can be exported as a complete, runnable Flutter project (multi-file, architecture-aware, `flutter run` out of box).
- `connected-landing-flow`: Marketing hero → live MiniBuilder → builder handoff is one continuous, minimal flow.

### Modified Capabilities
- `builder-surface`: Default generator is Cerebras (live) when a key is configured; mock is the free/trial fallback. The generate button now drives the full credit → generate → burn → render loop.
- `ai-generation`: The Cerebras repair loop is the live path; mock generator remains the offline demo.
- `ir-algebra`: Optional `architecture` annotation on nodes (state pattern + data bindings) — additive, never breaks old documents.

## Impact

- **Affected code:**
  - `lib/src/builder/builder_screen.dart` — `_generate()` burns credits on success; Cerebras default; export action wired.
  - `lib/src/builder/root_scaffold.dart` — fix the SaaS-nav regressions (landing→builder handoff).
  - `lib/src/builder/marketing_scaffold.dart` — hero MiniBuilder + connected handoff.
  - `lib/src/ir/ir.dart` — add optional `architecture` annotation to `App`/nodes.
  - `lib/src/emit/project_emitter.dart` — finish wiring; read `architecture`.
  - `lib/src/ai/composition_rules.dart` — integrate with the live generator's system prompt.
  - `test/builder/root_scaffold_test.dart` — fix 6 failing nav tests.
  - `test/ai/enhanced_mock_generator_test.dart` — fix kanban/poll IR templates.
  - `test/emit_test.dart`, `test/parse_test.dart` — fix 3 failing tests.
- **No backend changes required.** Convex webhook, checkout, credits, and schema are already implemented. This change is Flutter-client-only + test fixes.
- **Stripe:** test mode for dev verification; live keys untouched for production.
- **Revenue impact:** Once deployed, a user can sign in (3 trial credits) → generate with live Cerebras (burns 10 credits) → buy more (Stripe test now, live at deploy) → export the project. First-dollar path is fully closed.

## Non-Goals

- No new Convex functions (they exist).
- No production deploy in this change (test-mode verification only).
- No deploy-to-URL / CDN hosting (static export is the deliverable; hosting is a later change).
- No app gallery, Pro tier, or custom domains (post-PMF).
