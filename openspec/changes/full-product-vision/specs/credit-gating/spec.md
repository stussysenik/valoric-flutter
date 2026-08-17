## ADDED Requirements

### Requirement: Credit balance check before generation
The system SHALL verify the user has sufficient credits before invoking the live generator.
Insufficient credits SHALL block generation and surface a buy-credits prompt.

#### Scenario: Sufficient credits
- **WHEN** a user with ≥10 credits clicks "Generate" with the live generator
- **THEN** the system proceeds with generation and burns 10 credits on success

#### Scenario: Insufficient credits
- **WHEN** a user with <10 credits clicks "Generate"
- **THEN** the system displays "Not enough credits" with a "Buy credits" button and
  does NOT invoke the generator

#### Scenario: Zero credits
- **WHEN** a user with 0 credits views the builder
- **THEN** the credit balance widget shows "0 credits" and a prominent "Get started"
  CTA that opens the buy-credits flow

### Requirement: Credit burn on generation success
The system SHALL burn credits only when generation succeeds (valid IR produced and rendered).

#### Scenario: Burn on success
- **WHEN** generation completes and the app renders
- **THEN** exactly 10 credits are deducted from the user's balance immediately

#### Scenario: No burn on failure
- **WHEN** generation fails (all repair attempts exhausted, network error, etc.)
- **THEN** no credits are deducted; the user's balance is unchanged

#### Scenario: No burn on refusal
- **WHEN** the generator returns a `PRefusal` (content policy, etc.)
- **THEN** no credits are deducted; the refusal message is displayed to the user

### Requirement: Credit balance display
The system SHALL display the user's current credit balance in the builder's top bar.

#### Scenario: Balance visible when signed in
- **WHEN** a signed-in user opens the builder
- **THEN** the top bar shows "X credits" with a link to view transaction history

#### Scenario: Balance updates after burn
- **WHEN** a generation burns credits
- **THEN** the balance display updates to reflect the new balance within 1 second

### Requirement: Free trial credits
The system SHALL award 3 free trial credits to new users upon first sign-in.

#### Scenario: First sign-in
- **WHEN** a user signs in for the first time
- **THEN** the system mints 3 trial credits and displays a welcome message:
  "Welcome! You have 3 free generations to try."

#### Scenario: Trial credits consumed
- **WHEN** a user with only trial credits generates 3 times
- **THEN** the balance reaches 0 and subsequent generations require buying credits
