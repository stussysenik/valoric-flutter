# Design: full-product-vision

## Context

Valoric has a verified functional kernel (IR → parse → eval → emit, 174 tests) and a
working Flutter web builder demo. The kernel is a genuine differentiator: closed
algebras, two-gate parser, self-correcting Cerebras repair loop, immutable time-travel
ledger. But the product is an offline demo — mock generator is default, Stripe webhook
is a stub, no deploy path, no revenue.

This design forges the investor-grade product: a ship-fast, revenue-first builder for
indie hackers and solopreneurs. The core loop is **prompt → generate → working app →
deploy** in under 60 seconds. Everything else is depth.

**Current state (verified from code):**
- Kernel: 9 `NodeKind` variants, 2-gate parser, `RtHistory` time-travel, canonical JSON
- Builder: three-panel IDE (Zed/Penpot-inspired), preview canvas, inspector, time-travel toolbar
- AI: MockGenerator (offline, 11 templates), CerebrasGenerator (live, repair loop, 5 retries)
- Cloud: Convex schema (7 tables), credit system, Stripe checkout (in-flight), stubbed webhook
- Design: 4 switchable systems (native, minimal, token, carbon)

**Stakeholders:** Indie hackers / solopreneurs (first paying customer), investors (need to
see revenue path + moat), the builder itself (must not regress).

## Goals / Non-Goals

**Goals:**
- Core loop is the product: prompt → generate → working app → deploy, <60s
- Credit-gated generation with real Stripe payments (close the webhook loop)
- One-click deploy: generated app → shareable URL instantly
- Time-travel surfaced as user-facing "versions" (branch, compare, revert)
- App gallery for community distribution (clone, remix, star)
- Pro tier for teams (custom domains, private apps, seats)
- Revenue on day one of deploy (levelsio constraint)

**Non-Goals:**
- Feature parity with Wix Studio / Flutter Flow (they win on surface area; we win on correctness)
- Mobile native apps (Flutter web only for v1)
- Enterprise features (SSO, audit logs, SLAs — post-PMF)
- Self-hosted / on-prem (cloud-only for v1)
- Visual drag-and-drop builder (prompt-first; visual editing is power-user mode)

## Decisions

### D1 — Prompt-first, not drag-and-drop

**Decision:** The primary input is a natural language prompt. The three-panel IDE (visual
editing, node graph, properties panel) becomes a power-user mode toggled from a simplified
default view.

**Rationale:** levelsio ships the smallest thing that works. A prompt box + generate button
is the smallest possible surface. Drag-and-drop is hundreds of hours of canvas engineering
that doesn't differentiate — Wix already owns it. The moat is the kernel, not the editor.

**Alternatives considered:**
- Full visual builder from day one → rejected: too slow, no differentiation
- Chat-only (no canvas) → rejected: users need to *see* the app, not just describe it
- Prompt + canvas side-by-side always-on → rejected: cognitive overload for new users

### D2 — Cerebras live generator as default, mock as free trial

**Decision:** The live Cerebras generator is the default path for signed-in users. The mock
generator runs only when the user has no credits (free trial) or is signed out (demo mode).

**Rationale:** The product must demonstrate real AI generation to be chargeable. The mock
generator is a demo/trial — useful for the "try before you buy" moment, but the paid
experience is live generation with the repair loop guarantee.

**Alternatives considered:**
- Mock always (current state) → rejected: not chargeable
- Live always, no free path → rejected: no top-of-funnel; users won't sign up blind

### D3 — Static export → CDN for deploy (not server-side rendering)

**Decision:** Deployed apps are exported as static HTML/CSS/JS (via the existing
`dart_code_gen.dart` + `export_html` path) and served from a CDN. Each deployment gets a
unique URL on the `valoric.app` domain (`<app-id>.valoric.app`).

**Rationale:** Static is cheap, fast, and scales to zero cost when idle. Server-side
rendering of arbitrary Flutter apps would require a Flutter runtime per app — economically
unviable at indie pricing. Static export leverages the existing emit pipeline.

**Alternatives considered:**
- Server-side Flutter rendering → rejected: cost-prohibitive at $9 entry price
- Iframe embed of the builder preview → rejected: not a real deploy, no shareable URL
- User-provided hosting (export + upload) → rejected: too much friction for the core loop

### D4 — Convex as single backend (no PocketBase dual-track)

**Decision:** All backend state lives in Convex. The in-flight `backend-pocketbase` change
is archived. New tables (`deployments`, `galleryItems`, `subscriptions`) are added to the
existing Convex schema.

**Rationale:** Two backends is a maintenance tax the product can't afford. Convex already
has the credit system, Stripe integration, and auth. PocketBase was a "minimum viable
backend" experiment that predated the Convex wiring. The principle: one source of truth.

**Alternatives considered:**
- PocketBase for everything → rejected: would require re-wiring Stripe, credits, auth
- PocketBase for projects + Convex for billing → rejected: dual-write consistency nightmare

### D5 — Credits as the unit of account (not time/subscription-first)

**Decision:** The first dollar is usage-based credits. Users buy credit packs
(Starter $9/100cr, Pro $39/500cr, Team $149/2000cr). Each generation costs 10 credits.
Pro subscription ($29/mo) is added after PMF is proven with credit revenue.

**Rationale:** Usage pricing aligns cost with value — users pay when they get something.
It's the lowest-friction entry ($9) and scales with success (power users buy more). Seat-based
subscription is a later add-on for teams, not the primary motion.

**Alternatives considered:**
- Subscription-only → rejected: high barrier to first dollar; no "try before commit"
- Freemium (unlimited free, pay for deploy) → rejected: hosting costs would bleed at scale
- One-time purchase per app → rejected: no recurring revenue; investors prefer SaaS

### D6 — Time-travel as "versions" (user-facing rebrand)

**Decision:** The existing `RtHistory` ledger (append-only, branching) is surfaced to users
as "versions." Each generation creates a version. Users can view version history, branch
from any version, compare two versions (diff), and revert. The internal `DevEvent` types
map to user-facing version metadata.

**Rationale:** Time-travel is a real technical differentiator but "time-travel" sounds like a
debug tool. "Versions" is what users expect (like Git, like Figma history). Same mechanism,
better framing. The branching capability (unique to Valoric) is the surprise-and-delight.

**Alternatives considered:**
- Keep "time-travel" branding → rejected: too technical for the target user
- Linear history only (no branching) → rejected: throws away the unique capability
- Auto-save only (no explicit versions) → rejected: users want control over named checkpoints

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| Cerebras API cost exceeds credit revenue | Track cost-per-generation; adjust credit pricing; cap daily free generations |
| Static export can't handle complex apps (real-time, auth) | v1 scope: CRUD apps, dashboards, forms, lists. Real-time is post-v1. |
| Deployed apps look generic (same palette) | Design system toggle gives 4 identities; custom CSS for Pro |
| Stripe webhook fails to mint credits (double-spend) | Idempotency key on `checkout.session.completed`; reconcile job |
| Builder regressions when simplifying default view | Keep IDE mode as toggle; all existing tests must stay green |
| Gallery has no content at launch | Seed with 20+ high-quality generated apps from the team; "Staff Picks" |
| Convex free tier limits at scale | Monitor usage; migrate to dedicated deployment before hitting limits |

## Migration Plan

1. **No data migration** — all new tables in Convex. Existing `projects` table gains a
   `deploymentId` column (nullable, backfilled lazily).
2. **Feature flags** — deploy behind `VALORIC_PROD=1` env var. Builder stays in demo mode
   until the full loop is verified end-to-end.
3. **Webhook cutover** — the existing stub webhook returns 200 without action. Replace with
   real minting in one deploy; idempotency ensures no double-mint if both run briefly.
4. **Rollback** — Convex deploys are instant-rollback. Static deployments are content-addressed
   (hash in URL), so old versions remain accessible even after new deploys.

## Open Questions

- **Q6 (investor pitch):** Awaiting user's one-liner. The spec's north star depends on it.
- **Custom domains for Pro:** Cloudflare for SaaS vs. Vercel reserved domains? Defer to implementation.
- **Gallery moderation:** Who reviews published apps? (Manual for v1, automated later)
- **Credit refunds:** If generation fails after burn, do credits auto-refund? (Yes, but needs spec)
