## ADDED Requirements

### Requirement: Webhook endpoint
The system SHALL expose a Stripe webhook endpoint that receives and processes
`checkout.session.completed` events.

#### Scenario: Valid webhook received
- **WHEN** Stripe sends a `checkout.session.completed` event with a valid signature
- **THEN** the system verifies the signature, mints credits, marks the session complete,
      and returns HTTP 200

#### Scenario: Invalid signature rejected
- **WHEN** a webhook arrives with an invalid or missing Stripe signature
- **THEN** the system returns HTTP 400 and does NOT mint credits

#### Scenario: Unhandled event type
- **WHEN** Stripe sends an event type other than `checkout.session.completed`
- **THEN** the system returns HTTP 200 (acknowledged) without action

#### Scenario: Webhook returns 200 quickly
- **WHEN** any valid webhook is received
- **THEN** the handler returns HTTP 200 within 5 seconds (Stripe's timeout for
      webhook acknowledgment); credit minting happens synchronously within the
      same request

#### Scenario: Webhook for subscription events (Pro tier)
- **WHEN** Stripe fires `customer.subscription.created`, `.updated`, or `.deleted`
- **THEN** the webhook processes the event to update the `subscriptions` table
      (see `pro-tier` spec for subscription lifecycle details)

### Requirement: Signature verification
The system SHALL verify the Stripe-Signature header using the `STRIPE_WEBHOOK_SECRET`
before processing any webhook payload.

#### Scenario: Signature matches
- **WHEN** the computed HMAC-SHA256 signature matches the header
- **THEN** the system proceeds to process the event

#### Scenario: Signature mismatch
- **WHEN** the computed signature does not match (tampered payload or wrong secret)
- **THEN** the system rejects the request with HTTP 400 and logs a security warning

#### Scenario: Missing signature header
- **WHEN** a request arrives at `/stripe-webhook` without a `stripe-signature` header
- **THEN** the system returns HTTP 400 immediately (before attempting to parse the body)

#### Scenario: Clock tolerance
- **WHEN** the signature timestamp is more than 5 minutes old or in the future
- **THEN** the system rejects the request with HTTP 400 (replay attack prevention)

### Requirement: Credit minting mutation
The system SHALL call a `credits:mintCredits` mutation with the user ID, amount, and
Stripe session ID as the idempotency key.

#### Scenario: Successful mint
- **WHEN** a verified `checkout.session.completed` event is processed
- **THEN** the system calls `mintCredits(userId, amount, stripeSessionId)` which
      creates a `creditTransaction` and updates the user's `creditBalance`

#### Scenario: Duplicate event
- **WHEN** `mintCredits` is called with a `stripeSessionId` that already exists
- **THEN** the mutation returns the existing transaction without creating a duplicate
      (idempotent)

#### Scenario: Mint amount from metadata
- **WHEN** the webhook mints credits
- **THEN** the amount comes from `session.metadata.creditAmount` (set at checkout
      creation), NOT from a hardcoded value — this ensures the user gets exactly
      what they paid for even if package pricing changes later

### Requirement: Session completion tracking
The system SHALL mark the checkout session as completed in the `checkoutSessions` table
after successful credit minting.

#### Scenario: Session marked complete
- **WHEN** credits are minted successfully
- **THEN** the corresponding `checkoutSessions` row is updated with
      `status: 'completed'` and `completedAt` timestamp

#### Scenario: Session already completed
- **WHEN** the webhook processes a `checkout.session.completed` for a session already
      marked `completed`
- **THEN** the system returns HTTP 200 without re-minting (idempotent on session
      status, not just transaction)

#### Scenario: Session not found
- **WHEN** the webhook processes an event for a `stripeSessionId` not in the
      `checkoutSessions` table
- **THEN** the system logs a warning and returns HTTP 200 (acknowledged) — this can
      happen if the session was created before the webhook endpoint was deployed;
      manual reconciliation handles these edge cases

### Requirement: Webhook observability
The system SHALL log every webhook receipt with event type, session ID, and processing result.

#### Scenario: Webhook logged
- **WHEN** any webhook is received
- **THEN** the system logs: timestamp, eventType, stripeSessionId, signatureValid,
      creditsMinted, processingTimeMs

#### Scenario: Failed webhook logged
- **WHEN** a webhook fails (invalid signature, mint error)
- **THEN** the system logs the error message alongside the standard fields; the
      `webhookEvents` row has `error` set

#### Scenario: Webhook event queryable
- **WHEN** an operator queries recent webhook events
- **THEN** the system returns the last 50 events sorted by `createdAt` descending,
      filterable by `eventType` and `signatureValid`
