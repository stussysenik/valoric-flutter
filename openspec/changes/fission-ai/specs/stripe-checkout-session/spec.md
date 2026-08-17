## ADDED Requirements

### Requirement: Session creation
The Convex action `stripe:createCheckoutSession` SHALL create a Stripe Checkout Session for the selected package and persist it in the `checkoutSessions` table.

#### Scenario: Session created with correct amount
- **WHEN** a request arrives with `packageId: "starter"`, `userId`, `customerEmail`, `baseUrl`
- **THEN** the action creates a Stripe Checkout Session for $9.00 (900 cents), records it in `checkoutSessions`, and returns the session URL

#### Scenario: Session records userId
- **WHEN** a session is created
- **THEN** the `checkoutSessions` row stores the userId so the webhook can mint credits to the correct user

#### Scenario: Unknown package rejected
- **WHEN** a request arrives with an unknown `packageId`
- **THEN** the action throws an error

### Requirement: Package pricing
The system SHALL use the following pricing (source of truth: Convex action):
- Starter: 100 credits, $9.00
- Pro: 500 credits, $39.00
- Team: 2000 credits, $149.00

#### Scenario: Starter package
- **WHEN** the user selects Starter
- **THEN** the Checkout Session is created for 900 cents (USD) with metadata `{packageId: "starter", userId: "..."}`

#### Scenario: Pro package
- **WHEN** the user selects Pro
- **THEN** the Checkout Session is created for 3900 cents (USD) with metadata `{packageId: "pro", userId: "..."}`

#### Scenario: Team package
- **WHEN** the user selects Team
- **THEN** the Checkout Session is created for 14900 cents (USD) with metadata `{packageId: "team", userId: "..."}`

### Requirement: Return URLs
The system SHALL construct `success_url` and `cancel_url` from the caller's `baseUrl`.

#### Scenario: Success URL includes session_id
- **WHEN** a session is created with `baseUrl: "https://valoric.ai"`
- **THEN** the `success_url` is `https://valoric.ai/builder?session_id={CHECKOUT_SESSION_ID}`

#### Scenario: Cancel URL
- **WHEN** a session is created
- **THEN** the `cancel_url` is `{baseUrl}/builder?canceled=true`
