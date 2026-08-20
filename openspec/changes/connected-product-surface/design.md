# Design: connected-product-surface

## Context

Valoric's **backend is complete; the client is disconnected.** Verified from code:

| Layer | Status |
|-------|--------|
| Convex webhook (`convex/http.ts`) | **Done** — signature verify, idempotency (`pending→completed`), mint credits |
| Convex checkout (`convex/stripe.ts`) | **Done** — `createCheckoutSession`, `recordCheckoutSession`, mark completed/expired |
| Convex credits (`convex/credits.ts`) | **Done** — `getBalance`, `canAfford`, `burn`, `mint`, `mintCredits` (internal) |
| Convex schema (`convex/schema.ts`) | **Done** — 7 tables including `checkoutSessions`, `creditTransactions` |
| Flutter client (`_generate()`) | **Half** — gates via `canAfford`, never burns on success |
| Cerebras live generator | **Done** — repair loop, 5 retries, self-correcting |
| Stripe keys in `.env.local` | **Done** — live keys present; test keys for dev |
| Tests | **11 failing** — SaaS-nav regressions + IR templates + emit/parse |
| Project export | **Half** — `project_emitter.dart` + `composition_rules.dart` greenfield, unwired |
| Landing→builder flow | **Half** — `marketing_scaffold.dart` exists but nav regressions break it |

The moat (kernel + backend) is real. The gap is purely client-side wiring. This design closes it in dependency order: **green baseline → live loop → connected flow → export.**

## Goals / Non-Goals

**Goals:**
- 214/214 tests green (fix the 11 failures — the prerequisite for everything).
- `_generate()` burns credits server-side on success; no burn on refusal/failure.
- Cerebras is the live default when a key is configured; mock is free/trial.
- Landing → demo → builder is one minimal, connected flow.
- A generated app exports as a runnable Flutter project.
- Payment loop verifiable end-to-end in Stripe test mode.

**Non-Goals:**
- No backend/new Convex functions (they exist).
- No production deploy (test-mode verification only).
- No deploy-to-URL hosting.
- No gallery / Pro tier / custom domains.

## Decisions

### D1 — Burn on success, not on gate

**Decision:** Move the credit burn from *before* generation (gate) to *after* a successful parse. A refused/failed generation costs nothing.

**Rationale:** Burning before generation means a refused document still costs credits — users pay for failures. The correct loop: check `canAfford` (gate) → generate → parse → on `PApp`, call `credits:burn`; on `PRefusal` or exception, no burn. This matches the spec's open question on credit refunds (auto-refund on failure = simply don't burn).

**Alternatives:**
- Burn on gate (current partial impl) → rejected: charges for failures.
- Burn on gate + refund on failure → rejected: two transactions, more complex, failure window where user sees wrong balance.

### D2 — Cerebras default when key present, mock as free trial

**Decision:** `resolveGenerator` already returns `CerebrasGenerator` when a key is non-empty. The builder launches with `VALORIC_GENERATOR=cerebras` + `--dart-define=CEREBRAS_API_KEY=...` for the live path. Without the define, mock runs (offline demo / free trial). No code change needed here — just verify the live path works end-to-end.

**Rationale:** The resolution logic exists. The product decision (D2 of full-product-vision) is already encoded. This change verifies it against the real Cerebras API and wires the burn.

### D3 — Minimal connected landing flow

**Decision:** The marketing hero embeds `MiniBuilder` (already wired). "Start building" hands off to `BuilderScreen` preserving the prompt/context. The root scaffold's nav is simplified to: **Landing** ↔ **Builder** (with the dashboard behind sign-in). The failing `root_scaffold` tests reveal the current nav is over-fractionated; this trims it to the two surfaces that matter for the core loop.

**Rationale:** levelsio ships the smallest thing that works. A user's first session: see the landing, generate in the hero, click into the builder to iterate. Three surfaces (landing, builder, dashboard) not eight. The failing tests are doing us a favor — they mark the complexity that doesn't earn its place.

### D4 — Optional `architecture` annotation on IR

**Decision:** Add an optional `Architecture` annotation (state pattern + data bindings) to `App`, defaulting to `null`. The canvas renderer ignores it; the project emitter reads it. Additive — old documents with no annotation default to Riverpod (the composition algorithm's default). The emitter already reads `app.architecture`; this adds the field + populates it from the composition algorithm at generation time.

**Rationale:** The emitter was built assuming this field exists. Rather than gut the emitter, add the field. Optional + default-null means zero breakage to the 203 passing tests and the existing IR corpus.

### D5 — Export is the deliverable, not hosting

**Decision:** "Export project" produces a downloadable multi-file Flutter project (zip). We don't host it. The user opens it in their own editor and runs `flutter run`. This is D4 of the composition-engine design, and it's the right v1 — hosting is a later change.

**Rationale:** Static export is cheap and immediate. Hosting arbitrary apps is a cost/product problem for later. The export proves the composition algorithm works and gives the user something they can keep.

### D6 — Stripe test mode for dev verification

**Decision:** Verify the payment loop (checkout → webhook → mint) against Stripe **test keys**. The Convex webhook is already implemented and keyed on env vars, so switching to test mode is an env change, not a code change. Live keys remain in `.env.local` for production.

**Rationale:** You don't want real charges during development. Test mode exercises the exact same code path (signature verify, idempotency, mint) with Stripe's test webhook signatures. When it works in test, it works in live — only the keys change.

## Migration

1. **Tests first.** Fix the 11 failures before any feature work. Green baseline is the gate.
2. **Feature flags.** Live generation behind `VALORIC_GENERATOR=cerebras` (already the mechanism). Deploy doesn't change the default.
3. **No data migration.** All new fields are optional. Existing IR documents are unaffected.
4. **Rollback.** Convex deploys are instant-rollback. Client changes are a standard Flutter redeploy.

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| Cerebras API cost during dev | Bounded by test generations; cap daily free gens |
| `architecture` field breaks exhaustiveness | Optional field on `App`; all existing switches unchanged (they don't reference it) |
| Export project doesn't compile | Emitter targets Riverpod (well-trodden); composition algorithm keeps architecture simple |
| Stripe test webhook can't reach local Convex | Use Stripe CLI to forward test webhooks to the local Convex dev URL |
| Builder regressions when trimming nav | Fix the 11 tests first; the tests define the surface contract |
