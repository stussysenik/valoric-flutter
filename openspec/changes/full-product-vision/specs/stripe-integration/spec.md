## MODIFIED Requirements

### Requirement: Webhook from stub to real
Previously, the Stripe webhook (`api/stripe-webhook.js`) returned HTTP 200 without minting
credits — an explicit MVP stub. Now, the webhook SHALL verify the Stripe signature and
mint credits on `checkout.session.completed`.

#### Scenario: Webhook mints credits (was: no-op)
- **WHEN** Stripe sends `checkout.session.completed` with valid signature
- **THEN** the system mints the package's credits to the user (previously: returned 200
      with no action)

#### Scenario: Webhook rejects invalid signature (was: accepted all)
- **WHEN** a webhook arrives with invalid signature
- **THEN** the system returns HTTP 400 (previously: returned 200 regardless)

#### Scenario: Webhook endpoint is Convex HTTP action
- **WHEN** the webhook is deployed
- **THEN** it lives at `https://<deployment>.convex.site/stripe-webhook` as a Convex
      HTTP action (not a separate Vercel function); the legacy `api/stripe-webhook.js`
      file is retained only as documentation of the migration path

#### Scenario: Webhook timeout
- **WHEN** the webhook handler exceeds 10 seconds (e.g., Convex DB slow)
- **THEN** Stripe retries the event per its retry schedule; the idempotency guarantee
      ensures no double-mint on retry

### Requirement: Checkout session metadata
Previously, the checkout session was created without attaching the user ID to metadata.
Now, the `createCheckoutSession` action SHALL include `userId` and `packageId` in the
session metadata so the webhook can identify whom to credit.

#### Scenario: Session includes user metadata
- **WHEN** a user initiates a checkout
- **THEN** the created Stripe session has metadata: `{ userId, packageId, creditAmount }`

#### Scenario: Webhook reads metadata
- **WHEN** the webhook processes `checkout.session.completed`
- **THEN** it reads `metadata.userId` and `metadata.creditAmount` to determine whom to
      credit and how much

#### Scenario: Session expires after 24 hours
- **WHEN** a checkout session is created but not paid within 24 hours
- **THEN** Stripe automatically expires it; the `checkoutSessions` row remains in
      `pending` status and is cleaned up by a weekly cron that marks expired sessions

### Requirement: Package pricing source of truth
The credit package definitions SHALL live in one place: the Convex `stripeActions.ts`
module. The Flutter client reads package metadata from the same source.

#### Scenario: Packages match
- **WHEN** the buy-credits sheet renders in Flutter
- **THEN** the displayed packages (Starter/Pro/Team with credit counts and prices)
      exactly match the `PACKAGES` constant in `convex/stripeActions.ts`

#### Scenario: Adding a new package
- **WHEN** a new package is added to `PACKAGES` in `stripeActions.ts`
- **THEN** the Flutter client automatically reflects it on next load (the client
      fetches package metadata from a Convex query, not a hardcoded list)
