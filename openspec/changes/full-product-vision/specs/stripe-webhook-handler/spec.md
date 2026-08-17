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

### Requirement: Signature verification
The system SHALL verify the Stripe-Signature header using the `STRIPE_WEBHOOK_SECRET`
before processing any webhook payload.

#### Scenario: Signature matches
- **WHEN** the computed HMAC-SHA256 signature matches the header
- **THEN** the system proceeds to process the event

#### Scenario: Signature mismatch
- **WHEN** the computed signature does not match (tampered payload or wrong secret)
- **THEN** the system rejects the request with HTTP 400 and logs a security warning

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

### Requirement: Session completion tracking
The system SHALL mark the checkout session as completed in the `checkoutSessions` table
after successful credit minting.

#### Scenario: Session marked complete
- **WHEN** credits are minted successfully
- **THEN** the corresponding `checkoutSessions` row is updated with
  `status: 'completed'` and `completedAt` timestamp

### Requirement: Webhook observability
The system SHALL log every webhook receipt with event type, session ID, and processing result.

#### Scenario: Webhook logged
- **WHEN** any webhook is received
- **THEN** the system logs: timestamp, eventType, stripeSessionId, signatureValid,
  creditsMinted, processingTimeMs
