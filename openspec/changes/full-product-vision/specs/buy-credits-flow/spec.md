## ADDED Requirements

### Requirement: Buy credits UI
The system SHALL present a package selection UI with three credit packages when the user
clicks "Buy credits."

#### Scenario: Package selection displayed
- **WHEN** a user with insufficient credits clicks "Buy credits"
- **THEN** the system displays three packages: Starter (100cr / $9), Pro (500cr / $39),
  Team (2000cr / $149) with a recommended highlight on Pro

#### Scenario: Select package
- **WHEN** the user selects a package and clicks "Continue"
- **THEN** the system calls `createCheckoutSession` with the selected package and
  redirects the user to the Stripe-hosted Checkout page

### Requirement: Stripe Checkout redirect
The system SHALL create a Stripe Checkout Session server-side and redirect the user to the
hosted payment page.

#### Scenario: Checkout session created
- **WHEN** the user selects a package and confirms
- **THEN** the system calls the Convex `stripe:createCheckoutSession` action with the
  package ID, receives a Stripe session URL, and redirects the browser to it

#### Scenario: Checkout success return
- **WHEN** the user completes payment on Stripe and is redirected back
- **THEN** the system shows a success confirmation: "Credits added! You now have X credits."

#### Scenario: Checkout cancelled
- **WHEN** the user clicks "Back" on the Stripe Checkout page without paying
- **THEN** The system returns the user to the package selection with no credits added
  and a message: "Payment cancelled. No charges were made."

### Requirement: Credit minting on payment
The system SHALL mint credits to the user's account after Stripe confirms payment via webhook.

#### Scenario: Webhook mints credits
- **WHEN** Stripe sends `checkout.session.completed` and the webhook verifies the signature
- **THEN** the system mints the package's credit amount to the purchasing user's balance
  and records a `creditTransaction` of type `purchase`

#### Scenario: Idempotent minting
- **WHEN** the webhook receives the same `checkout.session.completed` event twice
  (Stripe retry)
- **THEN** the system mints credits only once (idempotent on `stripeSessionId`)

### Requirement: Transaction history
The system SHALL display a chronological list of all credit transactions to the user.

#### Scenario: View transactions
- **WHEN** the user opens "Billing" → "Transaction history"
- **THEN** the system shows each transaction: date, type (purchase/burn/referral),
  amount, and resulting balance
