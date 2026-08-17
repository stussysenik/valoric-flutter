## 1. Setup

- [ ] 1.1 Run `npx convex ai-files install` to install Convex AI rules into project (per the Convex agent setup guide the user shared)
- [ ] 1.2 Run `npx convex dev` to start the local Convex backend (keep running during development)
- [ ] 1.3 Create a Stripe account (or use existing) and obtain test mode API keys (`sk_test_...`, `pk_test_...`)
- [ ] 1.4 Set `STRIPE_SECRET_KEY` and `STRIPE_PUBLISHABLE_KEY` as Convex env vars (`npx convex env set STRIPE_SECRET_KEY sk_test_...`)

## 2. Stripe Checkout session (backend)

- [ ] 2.1 Update `convex/stripe.ts` `createCheckoutSession` action: build `success_url` / `cancel_url` from `baseUrl`, attach `{ packageId, userId }` metadata, persist the session to `checkoutSessions`
- [ ] 2.2 Define the package table in code (Starter 100/$9, Pro 500/$39, Team 2000/$149) — single source of truth, replace any hardcoded arrays elsewhere
- [ ] 2.3 Add an internal mutation `credits:mintCreditsOnCheckout` that mints credits given a `stripeSessionId` and `packageId` (idempotent: skip if session already completed)
- [ ] 2.4 Verify: call `stripe:createCheckoutSession` via `npx convex run`, confirm a Stripe Checkout Session URL is returned and a `checkoutSessions` row is created

## 3. Stripe webhook (backend)

- [ ] 3.1 Replace the `// TODO: Mint credits` in `api/stripe-webhook.js` OR create a Convex HTTP action at `convex/http.ts` route `stripe-webhook` that handles `POST`
- [ ] 3.2 Implement Stripe signature verification using `STRIPE_WEBHOOK_SECRET` (`stripe.webhooks.constructEvent`)
- [ ] 3.3 Handle `checkout.session.completed`: read `packageId` and `userId` from session metadata, call `credits:mintCreditsOnCheckout`, mark session completed
- [ ] 3.4 Return HTTP 200 for recognized events, HTTP 400 for invalid signatures, HTTP 200 for unrecognized event types
- [ ] 3.5 Set `STRIPE_WEBHOOK_SECRET` as a Convex env var after registering the endpoint in Stripe dashboard
- [ ] 3.6 Test locally with Stripe CLI: `stripe listen --forward-to localhost:3000/stripe-webhook`, trigger `checkout.session.completed`, confirm credits minted

## 4. Convex client (Flutter)

- [ ] 4.1 Add `getUser(userId)` to `ConvexClient` (query `users:me`) for session restore
- [ ] 4.2 Add a `session` concept: `ConvexClient.currentUserId` getter reading from a stored value, setter persisting to localStorage via a thin wrapper
- [ ] 4.3 No new Dart dependencies — `ConvexClient` already wraps everything needed

## 5. Sign-in gate (Flutter)

- [ ] 5.1 Create `lib/src/builder/sign_in_gate.dart`: email (and optional name) input, submit calls `ConvexClient.signIn`, stores userId in localStorage
- [ ] 5.2 Validation: empty email shows error, disables submit
- [ ] 5.3 On success: store userId, dismiss gate, show builder
- [ ] 5.4 Session restore: on builder load, check localStorage for userId; if present, skip gate

## 6. Credit gating (Flutter)

- [ ] 6.1 Modify `builder_screen.dart` `_generate()`: if generator is live (Cerebras) and user is signed in, call `ConvexClient.canAfford(userId: ..., operation: 'generate')` first
- [ ] 6.2 If `canAfford` is false, show insufficient-credits prompt (do not generate)
- [ ] 6.3 If `canAfford` is true, call `ConvexClient.burnCredits(userId: ..., operation: 'generate')` then proceed to generate
- [ ] 6.4 If user is not signed in and generator is live, show sign-in gate instead of generating
- [ ] 6.5 If generator is mock, skip all credit logic (free)

## 7. Balance indicator (Flutter)

- [ ] 7.1 Create `lib/src/builder/credit_balance_widget.dart`: displays current credit balance with a "Buy credits" button
- [ ] 7.2 Fetch balance via `ConvexClient.getBalance` on sign-in and after every burn/purchase
- [ ] 7.3 Embed in the builder's top bar

## 8. Buy-credits flow (Flutter)

- [ ] 8.1 Create `lib/src/builder/buy_credits_sheet.dart`: modal/package selector showing Starter/Pro/Team with credit count and price
- [ ] 8.2 "Checkout" button calls `ConvexClient.createCheckoutSession(packageId, userId, email, baseUrl)` then redirects via `html.window.location.href = url` (use `dart:html`)
- [ ] 8.3 Success route: a builder route that reads `session_id` from URL query params, calls `verifySession`, polls `getBalance` every 2s until it increments, shows success/cancelled/processing states
- [ ] 8.4 Wire the landing page CTA to open the builder (no separate signup flow)

## 9. Deployment

- [ ] 9.1 Deploy Convex to production: `npx convex deploy --prod`
- [ ] 9.2 Set production env vars in Convex dashboard: `STRIPE_SECRET_KEY` (live), `STRIPE_WEBHOOK_SECRET` (from Stripe dashboard endpoint config)
- [ ] 9.3 Register production webhook endpoint in Stripe dashboard pointing to `https://<deployment>.convex.site/stripe-webhook`
- [ ] 9.4 Build Flutter web for production: `flutter build web --release --dart-define=CONVEX_URL=<prod> --dart-define=VALORIC_GENERATOR=cerebras --dart-define=STRIPE_PUBLISHABLE_KEY=<pk_live>`
- [ ] 9.5 Deploy `build/web/` to Vercel
- [ ] 9.6 Smoke test in production: sign in → buy test credits → generate → confirm balance decremented

## 10. Verification

- [ ] 10.1 `flutter analyze` — 0 errors
- [ ] 10.2 `flutter test` — all existing tests still green (no regressions)
- [ ] 10.3 Manual smoke: sign in (3 trial credits) → attempt generation → passes → balance now 2 → buy Starter → balance now 102
- [ ] 10.4 Flip Stripe to live keys in Convex dashboard when ready to accept real payments
