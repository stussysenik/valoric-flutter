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

#### Scenario: Package comparison
- **WHEN** the buy-credits sheet is open
- **THEN** each package card shows: credit count, price, price-per-credit, and a
      "Best value" badge on Pro; the cards are laid out side-by-side on desktop
      and stacked on mobile

#### Scenario: Current balance shown
- **WHEN** the buy-credits sheet opens
- **THEN** the user's current credit balance is displayed at the top ("You have X
      credits") so they can see how much more they're adding

#### Scenario: Close sheet
- **WHEN** the user dismisses the buy-credits sheet without selecting a package
- **THEN** the sheet closes and the builder returns to its prior state; no credits
      are deducted and no checkout session is created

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

#### Scenario: Checkout session creation fails
- **WHEN** the `createCheckoutSession` action throws (Stripe key missing, network error)
- **THEN** the system displays an error in the buy-credits sheet: "Could not start
      checkout. Please try again." and logs the error for debugging

#### Scenario: Redirect preserves builder state
- **WHEN** the user returns from Stripe Checkout (success or cancel)
- **THEN** the builder restores its prior state: the last generated app, the current
      prompt text, and the scroll position are preserved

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

#### Scenario: Balance reflects mint within 5 seconds
- **WHEN** the webhook mints credits
- **THEN** the user's balance display updates to reflect the new total within 5 seconds
      of returning to the builder (the frontend polls every 2 seconds until it detects
      the change)

### Requirement: Transaction history
The system SHALL display a chronological list of all credit transactions to the user.

#### Scenario: View transactions
- **WHEN** the user opens "Billing" → "Transaction history"
- **THEN** the system shows each transaction: date, type (purchase/burn/referral),
      amount, and resulting balance

#### Scenario: Purchase transaction details
- **WHEN** a purchase transaction appears in the history
- **THEN** it shows: the package name (e.g., "Valoric Pro — 500 credits"), the price
      paid ($39), and the Stripe session ID for reference
