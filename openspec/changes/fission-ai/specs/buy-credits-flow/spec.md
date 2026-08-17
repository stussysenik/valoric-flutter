## ADDED Requirements

### Requirement: Package selection
The system SHALL present three credit packages for purchase: Starter (100 credits / $9), Pro (500 credits / $39), Team (2000 credits / $149).

#### Scenario: Packages displayed
- **WHEN** the user opens the buy-credits sheet
- **THEN** the system shows all three packages with credit count and price

#### Scenario: Package selected
- **WHEN** the user taps a package
- **THEN** the system highlights the selected package and enables the "Checkout" button

### Requirement: Stripe Checkout redirect
The system SHALL redirect the user to a Stripe Checkout page for the selected package.

#### Scenario: Successful redirect
- **WHEN** the user selects a package and taps "Checkout"
- **THEN** the system calls `stripe:createCheckoutSession`, receives a `url`, and redirects the browser to that URL

#### Scenario: Redirect failure
- **WHEN** the `stripe:createCheckoutSession` call fails
- **THEN** the system displays an error message and does not redirect

### Requirement: Success return handling
When the user returns from a successful Stripe Checkout, the system SHALL confirm the payment and refresh the balance.

#### Scenario: Payment succeeded
- **WHEN** the user returns to `/success?session_id=...`
- **THEN** the system verifies the session via `stripe:verifySession`, polls until the balance updates, and displays a success confirmation

#### Scenario: Payment cancelled
- **WHEN** the user cancels and returns to `/cancel`
- **THEN** the system displays a "payment cancelled" message with a retry option

#### Scenario: Webhook delayed
- **WHEN** the user returns to `/success` but the balance hasn't updated yet
- **THEN** the system shows a "processing payment" state, polls every 2 seconds for up to 10 seconds, and offers a manual refresh

### Requirement: Balance refresh after purchase
The system SHALL display the updated credit balance after a successful purchase.

#### Scenario: Balance incremented
- **WHEN** a purchase of 100 credits completes
- **THEN** the balance indicator shows the previous balance + 100
