## ADDED Requirements

### Requirement: Signature verification
The webhook handler SHALL verify the Stripe signature using the `STRIPE_WEBHOOK_SECRET` before processing any event.

#### Scenario: Valid signature processed
- **WHEN** a `checkout.session.completed` event arrives with a valid Stripe-Signature header
- **THEN** the handler processes the event and mints credits

#### Scenario: Invalid signature rejected
- **WHEN** an event arrives with an invalid or missing signature
- **THEN** the handler responds with HTTP 400 and does not modify any state

### Requirement: Credit minting on checkout completion
The webhook handler SHALL mint the correct number of credits to the user identified in the session metadata when a `checkout.session.completed` event is received.

#### Scenario: Starter pack mints 100 credits
- **WHEN** a `checkout.session.completed` event arrives for a session with metadata `packageId: "starter"` and `userId: "abc"`
- **THEN** the handler inserts a `creditTransactions` row with `amount: 100`, `reason: "purchase"`, and a `stripeSessionId` reference

#### Scenario: Pro pack mints 500 credits
- **WHEN** the event has `packageId: "pro"`
- **THEN** the handler mints 500 credits

#### Scenario: Team pack mints 2000 credits
- **WHEN** the event has `packageId: "team"`
- **THEN** the handler mints 2000 credits

### Requirement: Idempotency
The webhook handler SHALL not mint credits twice for the same Stripe session.

#### Scenario: Duplicate event ignored
- **WHEN** two `checkout.session.completed` events arrive for the same `stripeSessionId`
- **THEN** only the first event mints credits; the second is a no-op

### Requirement: Session completion recorded
The webhook handler SHALL mark the `checkoutSessions` row as `status: "completed"` after minting credits.

#### Scenario: Session marked completed
- **WHEN** credits are minted for a session
- **THEN** the corresponding `checkoutSessions` row is updated to `status: "completed"` with a `completedAt` timestamp

### Requirement: Non-completion events ignored
The webhook handler SHALL ignore Stripe events other than `checkout.session.completed`.

#### Scenario: Other event type
- **WHEN** a `payment_intent.succeeded` or any other event type arrives
- **THEN** the handler responds with HTTP 200 and does not modify state
