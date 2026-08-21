# Implementation Tasks

Ordered by dependency. Revenue path (payment loop) comes first — that's the investor
story. Each task is a session-sized unit (2-4 hours) with a clear done state.

## 0. Baseline (prerequisite)

- [x] 0.1 Fix the 2 failing tests in `enhanced_mock_generator_test.dart` (kanban references
      nonexistent "backlog" cell; poll references nonexistent "opt1" cell). Verify
      `flutter test` is fully green before building new features.
- [x] 0.2 Archive the `backend-pocketbase` change (superseded by Convex-only decision in D4).
      Run `openspec archive backend-pocketbase`.

## 1. Revenue path — Stripe webhook loop (MUST SHIP FIRST)

These tasks close the payment loop. Without these, the product cannot earn a dollar.

- [x] 1.1 Replace the stub `api/stripe-webhook.js` with real signature verification using
      `STRIPE_WEBHOOK_SECRET`. Return 400 on invalid signature, 200 on success.
- [x] 1.2 Implement `credits:mintCredits` idempotent mutation in `convex/credits.ts`:
      takes `userId`, `amount`, `stripeSessionId`; creates `creditTransaction` only if
      `stripeSessionId` not already recorded; updates `creditBalance`.
- [x] 1.3 Add `completedAt` timestamp update to `checkoutSessions` table on successful mint.
- [x] 1.4 Add `userId` and `packageId` metadata to `createCheckoutSession` in `convex/stripe.ts`
      so the webhook can identify the purchasing user.
- [x] 1.5 Add webhook logging: every receipt logged with eventType, stripeSessionId,
      signatureValid, creditsMinted, processingTimeMs.
- [ ] 1.6 Test the full loop end-to-end with Stripe test mode + Stripe CLI webhook
      forwarding: sign in → buy credits → webhook fires → balance updates. Verify
      idempotency by replaying the same event.

## 2. Revenue path — Credit gating on generation

- [ ] 2.1 Wire the builder's `_generate()` to call `canAfford(10)` before the live
      generator. On insufficient credits, block generation and surface buy-credits prompt.
- [ ] 2.2 Implement credit burn (10 credits) only on successful generation. No burn on
      failure or refusal.
- [ ] 2.3 Add `CreditBalanceWidget` to the builder top bar: shows "X credits" with link
      to transaction history. Updates within 1 second of burn.
- [ ] 2.4 Implement free trial: award 3 credits to new users on first sign-in via
      `users:signIn` mutation. Display welcome message.
- [ ] 2.5 Add transaction history view (`specs/transaction-history/spec.md`): chronological
      list with date, type, amount, resulting balance. Filters by type (purchase/usage/all).
      Trial credits distinguished with a "Trial" badge.

## 3. Revenue path — Buy credits UI

- [ ] 3.1 Build `BuyCreditsSheet`: three packages (Starter $9/100cr, Pro $39/500cr,
      Team $149/2000cr) with Pro highlighted as recommended.
- [ ] 3.2 Wire package selection → `createCheckoutSession` → redirect to Stripe Checkout.
- [ ] 3.3 Handle Stripe return URLs: success shows confirmation with updated balance;
      cancel returns to selection with "no charges" message.
- [ ] 3.4 Add generation cost tooltip: "Costs 10 credits. You have X remaining." on the
      Generate button when live generator is active.

## 4. Core loop — Builder focus view

- [ ] 4.1 Implement "Focus View" as the builder default: centered prompt bar, full-width
      canvas, minimal chrome. Three-panel IDE accessible via "Advanced" toggle.
- [ ] 4.2 Persist view mode preference in localStorage (focus vs advanced).
- [ ] 4.3 Set Cerebras live generator as default for signed-in users; mock generator for
      signed-out and demo mode. Add generator selector to toolbar.
- [ ] 4.4 Ensure all existing builder tests still green after view refactor.

## 5. One-click deploy

- [ ] 5.1 Add `deployments` table to Convex schema: appId, irHash, deployedAt, designSystem,
      deployedBy, url, status.
- [ ] 5.2 Implement static export pipeline: IR → emit → HTML/CSS/JS bundle (extend existing
      `dart_code_gen.dart` / export_html path).
- [ ] 5.3 Implement deploy action: export → upload to CDN → return `<app-id>.valoric.app` URL.
      Content-addressed (same IR hash = same URL).
- [ ] 5.4 Build "Deploy" button in builder toolbar with success/failure states and URL display.
- [ ] 5.5 Build "My Deployments" view: list with URL, date, design system, "Visit" action.

## 6. Time-travel versions UI

- [ ] 6.1 Build "Versions" panel: reverse chronological list with label, timestamp,
      thumbnail, actions (preview, branch, revert).
- [ ] 6.2 Implement branch action: creates new timeline rooted at selected version.
- [ ] 6.3 Implement compare: split-view with IR diff (added/removed/changed highlighting).
- [ ] 6.4 Implement revert: creates new version copying selected state (non-destructive).
- [ ] 6.5 Map internal `DevEvent` types to user-facing version labels
      ("Generated", "Edited: <desc>", "Branched", "Reverted").

## 7. App gallery

- [ ] 7.1 Add `galleryItems` table to Convex schema: appId, title, description, category,
      tags, authorId, stars, status, publishedAt.
- [ ] 7.2 Build publish flow: title, description, category, tags form. Creates galleryItem
      with status `published`.
- [ ] 7.3 Build gallery browse page: grid with thumbnail, title, author, stars, category.
      Filter by category, sort by newest/popular.
- [ ] 7.4 Implement clone: copies IR into user's project list with attribution to original.
- [ ] 7.5 Implement star/unstar (one per user per app, requires sign-in).
- [ ] 7.6 Seed 20+ gallery apps across categories, marked "Staff Pick" for launch baseline.

## 8. Pro tier

- [ ] 8.1 Add `subscriptions` table to Convex schema: userId, plan, status, currentPeriodEnd,
      stripeSubscriptionId.
- [ ] 8.2 Implement Pro subscription via Stripe Billing (monthly $29). Sets `is_pro = true`.
- [ ] 8.3 Implement custom domain for Pro: CNAME configuration, HTTPS provisioning.
- [ ] 8.4 Implement private apps: hides from gallery, restricts access to team members.
- [ ] 8.5 Implement team seats: invite by email, enforce 5-seat limit on base Pro.
- [ ] 8.6 Implement priority generation queue: Pro requests processed first under load.

## 9. Design system toggle polish

- [ ] 9.1 Verify all 4 design systems resolve complete `DesignTokens` (no null fields).
- [ ] 9.2 Ensure toggle preserves interactive state across switches.
- [ ] 9.3 Ensure deploy uses currently selected design system; record in deployment metadata.

## 10. Launch preparation

- [ ] 10.1 Deploy Convex backend to production with all new tables and functions.
- [ ] 10.2 Configure Stripe live keys and webhook endpoint in production.
- [ ] 10.3 Configure `valoric.app` domain and CDN for deployments.
- [ ] 10.4 Write landing page copy aligned with investor pitch (Q6 — plug in one-liner).
- [ ] 10.5 End-to-end smoke test: sign up → 3 free gens → buy credits → generate → deploy →
      share URL. Verify the full loop works in production.
- [ ] 10.6 Update CLAUDE.md "In-flight work" section to reflect new change status.
