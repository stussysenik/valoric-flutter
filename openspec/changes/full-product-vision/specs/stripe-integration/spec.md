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
