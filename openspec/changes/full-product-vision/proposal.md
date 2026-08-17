# Proposal: full-product-vision

## Why

Wix Studio and Flutter Flow own the visual-builder surface — but they generate *pages*, not *programs*. Every artifact they produce is opaque output the user cannot diff, merge, or verify. Valoric's kernel (IR → parse → eval → emit, 174 tests) is a verified functional compiler: every generated app is provably valid before it renders, and every document is immutable data the user can branch, diff, and time-travel. The moat is real at the kernel layer but the product is still an offline demo with a stubbed payment webhook. This change forges the full investor-grade product: a ship-fast, revenue-first, levelsio-style builder for indie hackers and solopreneurs that leads with the compiler moat.

**Why now:** AI-generated-apps hype cycle is peaking (Lovable, Replit Bolt, all raising). But none of them have a correctness guarantee — they emit code that may or may not work. Valoric's self-correcting parser is a category of one. Window is open; the first one to ship a *chargeable* product with a real moat wins the indie/B2B micro-SaaS segment.

## What Changes

- **Core loop as the product.** Prompt → generate → working app → deploy. Every surface that doesn't serve this loop is deferred or cut. The builder becomes the product, not a demo.
- **Credit-gated generation as primary monetization.** Usage-based credits (pay-per-generation) via Stripe Checkout. The Cerebras live generator becomes the default path; mock generator remains the free trial. Free tier: 3 generations (trial credits). Paid: buy packs.
- **One-click deploy.** Generated apps get a shareable URL instantly. No manual export → hosting → DNS. Hosted on the Valoric domain with custom domain as a Pro feature.
- **Time-travel as a feature, not a debug tool.** Immutable branching history is surfaced to users as "versions." Revert, branch, compare. This is the Git story for no-code.
- **Design system switcher as surface area.** One generated app, four visual identities (native, minimal, token, carbon). Toggle live. Shows the power of IR-as-data: the same program, many projections.
- **App gallery / marketplace.** Users publish generated apps publicly. Others can clone (template) or remix. This is the distribution moat — levelsio-style community flywheel.
- **Pro tier (seat-based).** Teams, custom domains, private apps, priority generation. Added after PMF is proven with credit revenue.

## Capabilities

### New Capabilities
- `core-generation-loop`: Prompt → AI generate → parse (2-gate) → eval → render working app, in <30s end-to-end. The product's heartbeat.
- `one-click-deploy`: Generated app → hosted URL. Valoric subdomain default; custom domain for Pro.
- `credit-gating`: Credit balance check before live generation; insufficient credits surface buy-credits flow. Free trial credits on signup.
- `buy-credits-flow`: Package selection → Stripe Checkout redirect → webhook mints credits → balance updates. Closes the payment loop.
- `stripe-webhook-handler`: Verifies Stripe signature, mints credits on `checkout.session.completed`, records transaction. Replaces the current stub.
- `time-travel-versions`: User-facing version history. Branch from any point, compare, revert. Built on the existing `RtHistory` ledger.
- `app-gallery`: Public catalog of published apps. Clone, remix, star. Discovery via categories/tags.
- `design-system-toggle`: Switch generated app between 4 design systems live. Same IR, different `Style` resolution.
- `pro-tier`: Seat-based subscription — custom domains, private apps, team seats, priority generation.

### Modified Capabilities
- `builder-surface`: Repositioned from "demo" to "product." The three-panel IDE becomes a power-user mode; default view is a focused prompt-and-canvas.
- `ai-generation`: Cerebras live generator becomes the default (not mock). Repair loop is the correctness guarantee, not a fallback.
- `stripe-integration`: The in-flight `fission-ai` change completes and deploys — webhook goes from stub to real.

## Impact

- **Affected code:**
  - `lib/src/builder/builder_screen.dart` — core loop is the default view; IDE is power-user toggle
  - `lib/src/builder/buy_credits_sheet.dart` — wired to real Stripe (currently in-flight)
  - `lib/src/builder/credit_balance_widget.dart` — live balance, buy-credits CTA
  - `lib/src/builder/sign_in_gate.dart` — email-only signup mints 3 trial credits
  - `lib/src/builder/deploy/` — NEW: deploy service, URL generation, custom domain
  - `lib/src/builder/gallery/` — NEW: app gallery UI, clone/remix flow
  - `lib/src/cloud/convex_client.dart` — deploy, gallery, pro-tier methods
  - `convex/schema.ts` — add `deployments`, `galleryItems`, `subscriptions` tables
  - `api/stripe-webhook.js` — replace stub with real credit minting
  - `convex/stripe.ts` — mint credits on verified checkout completion
  - `lib/src/builder/time_travel_toolbar.dart` — repackaged as "versions" for users
- **New dependencies:** None in the Dart layer. Deploy requires infra (Vercel/Cloudflare for hosting generated apps).
- **Revenue impact:** This IS the revenue path. Credit packs (Starter $9/100cr, Pro $39/500cr, Team $149/2000cr) flow through Stripe. Pro tier ($29/mo) added post-PMF.
- **Deployment:** Convex production deploy required. Stripe live keys. Hosting pipeline for generated apps (initially static export → CDN).
