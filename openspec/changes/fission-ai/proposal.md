# Proposal: fission-ai

## Why

The Valoric kernel is a working, faithful port — IR → parse → eval → emit is real and tested. But the builder generates apps with a fully offline mock generator that bypasses the entire monetization stack. The Stripe checkout session creator, the credit ledger, the webhook handler, and the `ConvexClient` wrappers all exist in the repo — but the Flutter client never calls them. The result: a product that demonstrates itself offline but cannot earn a dollar.

This change wires the last mile. We connect the builder's generate button to the credit system, add a buy-credits flow backed by Stripe Checkout, close the loop on the webhook so payments mint credits, and deploy. The goal is a deployable product that can accept its first payment this weekend.

## What Changes

- **Credit gating on generation.** The builder's `_generate()` calls `credits:burn` before invoking the live (Cerebras) generator. The mock generator remains free as a demo/trial path. Insufficient credits block generation and surface a buy-credits prompt.
- **Buy-credits UI.** A credit balance indicator + "Buy credits" button in the builder's top bar. Clicking opens a package selection (Starter / Pro / Team) and redirects to Stripe Checkout.
- **Stripe Checkout redirect flow.** `ConvexClient.createCheckoutSession` → Stripe hosted page → success/cancel return URLs. `STRIPE_PUBLISHABLE_KEY` used for the client-side Stripe.js load (future: Elements). Today: server-created session + redirect.
- **Webhook closes the loop.** `api/stripe-webhook.js` (or Convex HTTP action) verifies the signature and calls `credits:mintCredits` for `checkout.session.completed`. No more `// TODO`.
- **Convex production deployment.** Deploy the Convex backend to production, wire the Flutter web build to point at it.
- **Auth stub → email sign-in.** The builder gets an email-only sign-in gate (the existing `users:signIn` mutation already mints 3 free trial credits). No Clerk, no passwords — that's a post-revenue problem.
- **Landing page → builder handoff.** The static landing's CTA opens the builder. No separate signup flow — email in the builder is the signup.

## Capabilities

### New Capabilities
- `credit-gating`: Server-side credit check + burn before live generation; insufficient-credits surfaces buy prompt.
- `buy-credits-flow`: Package selection UI → Stripe Checkout redirect → webhook mints credits → balance updates.
- `stripe-checkout-session`: Convex action creates a Stripe Checkout Session and records it; returns the redirect URL.
- `stripe-webhook-handler`: Verifies Stripe signature, mints credits on `checkout.session.completed`, marks session completed.
- `email-sign-in`: Email-only identity gate that calls `users:signIn` (exists), stores session in localStorage, mints 3 trial credits.
- `convex-prod-deploy`: Production Convex deployment + env vars (STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET, CONVEX_URL).

### Modified Capabilities
None — all net new. The underlying functions (`credits:burn`, `credits:mint`, `stripe:createCheckoutSession`, `users:signIn`) already exist; this change wires the *client* to call them and closes the webhook loop.

## Impact

- **Affected code:**
  - `lib/src/builder/builder_screen.dart` — `_generate()` now burns credits before live gen; top bar gets balance + buy button.
  - `lib/src/builder/credit_balance_widget.dart` — new widget (balance indicator + buy button).
  - `lib/src/builder/buy_credits_sheet.dart` — new widget (package selection → Stripe redirect).
  - `lib/src/builder/sign_in_gate.dart` — new widget (email-only sign-in).
  - `lib/src/cloud/convex_client.dart` — add `mintCredits` post-webhook verify, add `getUser` session restore.
  - `api/stripe-webhook.js` — replace TODO with real Convex mutation call (or move into Convex HTTP action).
  - `convex/stripe.ts` — add `mintCreditsOnCheckout` internal mutation callable from webhook.
  - `web/landing.html` — wire CTA to builder.
- **New dependencies:** None on the Dart side. Stripe.js loaded via CDN script tag for the Publishable Key (today just for future Elements; the redirect flow uses server-created sessions).
- **Environment variables (production):**
  - `STRIPE_SECRET_KEY` (sk_live_...) — Stripe dashboard
  - `STRIPE_PUBLISHABLE_KEY` (pk_live_...) — Stripe dashboard
  - `STRIPE_WEBHOOK_SECRET` (whsec_...) — Stripe webhook endpoint settings
  - `CONVEX_URL` — Convex deployment URL
  - `CONVEX_DEPLOYMENT` — Convex deployment name
- **Revenue impact:** This is the revenue path. Once deployed, a user can: sign in (3 free gens) → buy credits → generate with live LLM. First dollar flows through this code.
