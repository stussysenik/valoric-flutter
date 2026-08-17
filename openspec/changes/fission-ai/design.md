# Design: fission-ai

## Context

The Valoric builder (`builder_screen.dart`) generates apps via a `Generator` seam. Today it defaults to `EnhancedMockGenerator` — fully offline, zero credit cost. The live path (`CerebrasGenerator`) is selected only via `--dart-define=VALORIC_GENERATOR=cerebras`. The `_generate()` method has no credit check, no auth gate, no balance read.

Meanwhile, the Convex backend already has everything: `users:signIn` (mints 3 trial credits), `credits:burn` (server-side balance enforcement), `credits:mintCredits` (internal, for webhooks), `stripe:createCheckoutSession` (creates Stripe Checkout sessions), `stripe:verifySession`. The `ConvexClient` Dart wrapper already exposes `signIn`, `getBalance`, `canAfford`, `burnCredits`, `createCheckoutSession`, `verifySession`.

The gap is entirely on the client side and the webhook. This design closes it with the smallest possible surface area — a weekend build.

## Goals / Non-Goals

**Goals:**
- A user can sign in with email, get 3 free generations, buy more via Stripe, and generate with the live LLM.
- Credit gating is enforced server-side (the client cannot bypass it).
- First payment can be accepted within hours of deployment.
- Deploy to Vercel (frontend) + Convex (backend).

**Non-Goals:**
- Full auth (Clerk, magic link, OAuth). Email-only is the wedge.
- Subscription billing. One-time credit packs only (simpler, faster to revenue).
- Stripe Elements (embedded card form). Hosted Checkout redirect is enough.
- Usage-based metering (Stripe Meter API). Prepaid credits are simpler and the ledger already exists.
- Mobile/desktop. Web-only for the launch.
- Team/org features (seats, approval workflows). Single-player until revenue justifies it.

## Decisions

### D1 — Credit gating: mock is free, live costs credits

The mock generator stays free (unlimited, offline) as the demo/trial path. The live Cerebras generator costs 10 credits per call. This gives users an immediate "wow" (generate offline instantly) and a clear upgrade path (want better/different apps? buy credits for the live model).

**Rationale:** A hard paywall on day one kills conversion. Let them feel the product, then ask for money. The 3 free trial credits from `users:signIn` cover 3 live generations — enough to prove value.

**Alternative considered:** Gate everything behind credits. Rejected — the mock generator is the demo; gating it means a user sees nothing until they pay.

### D2 — Stripe Checkout redirect (not Elements)

The buy flow: user picks a package → client calls `ConvexClient.createCheckoutSession` → Convex action creates a Stripe Checkout Session → returns `url` → client redirects to Stripe's hosted page → user pays → Stripe redirects back to `/success` → webhook mints credits.

**Rationale:** Hosted Checkout is PCI-compliant out of the box, takes minutes to wire, and `STRIPE_PUBLISHABLE_KEY` is only needed for the client-side Stripe.js load (future-proofing for Elements). Elements would add a day of UI work and PCI scope we don't need this weekend.

**Alternative considered:** Stripe Payment Links (zero code). Rejected — less flexible, can't attach server-side metadata for the webhook loop, and we already have the session creator.

### D3 — Webhook lives in Convex (not Vercel serverless)

Move the webhook handler from `api/stripe-webhook.js` into a Convex HTTP action (`convex/http.ts` likely exists). The webhook verifies the Stripe signature using `STRIPE_WEBHOOK_SECRET`, then calls the internal `credits:mintCredits` and `stripe:markCompleted` mutations — all inside Convex.

**Rationale:** One less deployment surface. The webhook needs to mutate Convex data anyway; doing it via HTTP action avoids a cross-service call from Vercel → Convex. The Vercel `api/stripe-webhook.js` becomes dead code (deleted).

**Alternative considered:** Keep Vercel webhook, call Convex via REST. Rejected — extra latency, extra failure point, extra env var.

### D4 — Auth: email-only, localStorage session

The builder shows a sign-in gate on first load. User enters email (+ optional name) → `ConvexClient.signIn` → returns userId → stored in localStorage. On reload, localStorage restores the session. No password, no email verification.

**Rationale:** The existing `users:signIn` already works this way ("No password — the account is the identity"). Adding Clerk or magic link is a post-revenue problem. The 3 trial credits minted on sign-in are the hook.

**Alternative considered:** Anonymous sessions (no sign-in). Rejected — no way to restore credits across devices, no identity for the webhook to mint into.

### D5 — Balance polling (not real-time)

After a successful Stripe return (`/success?session_id=...`), the client polls `stripe:verifySession` + `credits:getBalance` every 2s for ~10s until the balance updates. No WebSocket, no Convex subscriptions.

**Rationale:** Simpler. The webhook usually fires within seconds; polling handles the latency. Convex subscriptions in Flutter would add a dependency and complexity. If the webhook is delayed, the user sees a "processing payment" state with a manual refresh.

**Alternative considered:** Convex real-time subscription to `creditTransactions`. Rejected — overkill for a weekend build; polling is 10 lines.

### D6 — Convex production deployment

Deploy Convex to production (`npx convex deploy --prod`). Set env vars in Convex dashboard: `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`. Configure Stripe webhook endpoint to point at `https://<convex-deployment>.convex.site/stripe-webhook`. Flutter web build reads `CONVEX_URL` at compile time via `--dart-define`.

**Rationale:** Convex handles the backend infra (DB, serverless, realtime, HTTPS). We don't provision servers. The Flutter web build is static — deploy to Vercel, point at Convex.

## Risks / Trade-offs

- **Webhook delivery delay → user sees stale balance.** → Mitigation: polling + "processing" UI + manual refresh button. If webhook fails entirely, Stripe retries for 72h; we can also manually verify sessions from the Convex dashboard.
- **Email-only auth is weak.** → Mitigation: acceptable for launch. A real auth layer (Clerk) replaces `users:signIn` when revenue justifies it. The `users` table already has the shape.
- **Client-side credit check is trust-but-verify.** → Mitigation: `credits:burn` is the real enforcement. The client-side `canAfford` is UX only; the server rejects the burn if balance is insufficient. A user who tampers with the client gets a server rejection, not free generations.
- **Convex free tier limits.** → Mitigation: Convex free tier is generous (1M function executions/mo). We'll stay under it until revenue exceeds it — at which point revenue pays for Convex. Not a real risk for launch.
- **Stripe test vs live mode.** → Mitigation: develop in Stripe test mode (sk_test_..., pk_test_...). Flip to live keys only at final deployment. The code path is identical.

## Migration Plan

1. **Local dev:** `npx convex dev` (local backend), Flutter web with `--dart-define=CONVEX_URL=<local>`. Test the full loop in Stripe test mode.
2. **Deploy Convex prod:** `npx convex deploy --prod`, set env vars, configure Stripe webhook endpoint.
3. **Deploy frontend:** `flutter build web --release --dart-define=CONVEX_URL=<prod> --dart-define=VALORIC_GENERATOR=cerebras`, deploy to Vercel.
4. **Smoke test:** Sign in → buy test credits → generate → confirm balance decremented.
5. **Flip Stripe to live:** Replace test keys with live keys in Convex dashboard. First real payment flows.

**Rollback:** If the live deployment breaks, revert Vercel to the previous deployment (instant). Convex mutations are additive (credits only mint/burn); no destructive schema changes. Worst case: users have credits they paid for, and we honor them.

## Open Questions

- **Convex HTTP action route path** — need to verify the exact URL pattern for HTTP actions in the deployed Convex URL (likely `<site>.convex.site/<path>`). Check `convex/http.ts` conventions.
- **Stripe webhook endpoint visibility** — Convex HTTP actions are public by default; confirm no auth is needed for Stripe to POST to it.
- **Free trial credit amount** — 3 credits = 3 live generations. Is that enough to prove value? May tune to 5. The `users:signIn` mutation is the single line to change.
