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

#### Scenario: Insufficient-credits prompt flow
- **WHEN** generation is blocked due to insufficient credits
- **THEN** the system shows an inline prompt in the chat/output area: current balance,
      the cost of generation, and a "Buy credits" button that opens the buy-credits
      sheet; the user can dismiss the prompt and continue editing without generating

#### Scenario: Convex unreachable fallback
- **WHEN** the credit check cannot reach Convex (network error, timeout)
- **THEN** the system falls back to the locally-cached balance; if the cached balance
      is also below threshold, it shows a "Connection issue — please try again"
      message and does not generate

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

#### Scenario: Burn is server-authoritative
- **WHEN** the client requests a burn
- **THEN** the server re-checks the balance and throws if insufficient; the client
      never bypasses the server-side check

### Requirement: Credit balance display
The system SHALL display the user's current credit balance in the builder's top bar.

#### Scenario: Balance visible when signed in
- **WHEN** a signed-in user opens the builder
- **THEN** the top bar shows "X credits" with a link to view transaction history

#### Scenario: Balance updates after burn
- **WHEN** a generation burns credits
- **THEN** the balance display updates to reflect the new balance within 1 second

#### Scenario: Balance loading state
- **WHEN** the balance is being fetched from Convex
- **THEN** the widget shows a skeleton/placeholder ("… credits") rather than "0 credits"

#### Scenario: Balance error state
- **WHEN** the balance fetch fails
- **THEN** the widget shows "— credits" with a retry icon; it does NOT show "0 credits"
      (which would mislead the user into thinking they have no balance)

### Requirement: Free trial credits
The system SHALL award 3 free trial credits to new users upon first sign-in.

#### Scenario: First sign-in
- **WHEN** a user signs in for the first time
- **THEN** the system mints 3 trial credits and displays a welcome message:
      "Welcome! You have 3 free generations to try."

#### Scenario: Trial credits consumed
- **WHEN** a user with only trial credits generates 3 times
- **THEN** the balance reaches 0 and subsequent generations require buying credits

#### Scenario: Trial credits signpost
- **WHEN** a user signs in and has exactly 3 credits (the trial amount)
- **THEN** the balance widget shows a subtle "Trial" badge next to the balance

#### Scenario: Returning user does not get double trial
- **WHEN** a user who previously signed in (and received trial credits) signs in again
- **THEN** no additional trial credits are minted; the `users:signIn` mutation
      returns the existing user without re-minting
