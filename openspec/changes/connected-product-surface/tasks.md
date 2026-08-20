# Tasks: connected-product-surface

Ordered, dependency-first. Each task is a commit-sized unit. Green gate (tests +
`flutter analyze`) between each.

## Phase 1 — Green baseline (prerequisite)

- [ ] **T1.1** Fix the 6 `root_scaffold_test.dart` failures (SaaS nav: default content, header
  link, marketing destination, Start building, sidebar destinations, sign-in/sign-out
  workspace). These are regressions in the landing→builder surface — fix the surface, not
  the tests.
- [ ] **T1.2** Fix the 2 `enhanced_mock_generator_test.dart` failures (kanban, poll IR
  templates must parse to `PApp`).
- [ ] **T1.3** Fix the 2 `emit_test.dart` failures (todos corpus renders input + add; typing +
  add appends row).
- [ ] **T1.4** Fix the 1 `parse_test.dart` failure (todos.json parses + initializes runtime).
- [ ] **T1.5** Gate: `flutter test` → 214/214 pass. `flutter analyze` → 0 errors.

## Phase 2 — Live generation loop

- [ ] **T2.1** Rework `_generate()` credit flow: `canAfford` gate → generate → parse → burn on
  `PApp`, no burn on `PRefusal`/exception. Call `client.burnCredits` after successful parse.
- [ ] **T2.2** Surface buy-credits flow on insufficient credits (wire to existing
  `buy_credits_sheet.dart`).
- [ ] **T2.3** Verify the live Cerebras path end-to-end: launch with
  `--dart-define=VALORIC_GENERATOR=cerebras --dart-define=CEREBRAS_API_KEY=...`, confirm a
  real generation renders and burns credits against local Convex.
- [ ] **T2.4** Gate: existing credit tests still green; add a test for burn-on-success and
  no-burn-on-refusal.

## Phase 3 — Connected landing → demo → builder

- [ ] **T3.1** Stabilize `root_scaffold` nav around the two core surfaces (landing, builder)
  + dashboard behind sign-in. Trim the over-fractionated nav the failing tests revealed.
- [ ] **T3.2** Wire the marketing hero MiniBuilder → "Start building" handoff preserving
  prompt context into `BuilderScreen`.
- [ ] **T3.3** Confirm the flow in the running app: landing → hero generate → Start
  building → builder with context.

## Phase 4 — Project export (tied to the loop)

- [ ] **T4.1** Add optional `Architecture` annotation to `App` in `ir.dart` (state pattern +
  data bindings, default `null`). Additive — no breakage.
- [ ] **T4.2** Finish `project_emitter.dart`: read `app.architecture`, emit multi-file
  Riverpod/BLoC project + `pubspec.yaml`. Default to Riverpod when annotation is `null`.
- [ ] **T4.3** Integrate `composition_rules.dart` with the generator system prompt so live
  generations get architecture-aware IR.
- [ ] **T4.4** Wire an "Export project" action on a generated app in `builder_screen.dart`
  that runs the emitter and offers the project as a download.
- [ ] **T4.5** Gate: new `test/emit/` + `test/ai/` tests for export; full suite green.

## Phase 5 — Stripe test-mode verification

- [ ] **T5.1** Configure Stripe test keys in a local env (separate from live keys). Point
  Convex dev at test mode.
- [ ] **T5.2** Forward Stripe test webhooks to local Convex via Stripe CLI; fire
  `checkout.session.completed`; confirm signature verify → mint → balance updates.
- [ ] **T5.3** Confirm idempotency: replay the same event; confirm no double-mint.
- [ ] **T5.4** Document the test-mode → live-mode cutover (env vars only; no code change).

## Definition of Done

- 214+/214 tests green, `flutter analyze` clean.
- Live Cerebras generation burns credits on success, not on refusal.
- Landing → demo → builder is one connected flow, verified in-browser.
- A generated app exports as a runnable Flutter project.
- Payment loop verified in Stripe test mode (idempotent).
