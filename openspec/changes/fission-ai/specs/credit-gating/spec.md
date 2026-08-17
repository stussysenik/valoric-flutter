## ADDED Requirements

### Requirement: Credit gating on live generation
The system SHALL burn 10 credits from the user's balance before invoking the live (Cerebras) generator. If the user has insufficient credits, the system SHALL block generation and surface a buy-credits prompt.

#### Scenario: Sufficient credits allow generation
- **WHEN** a signed-in user with ≥10 credits clicks "Generate" with the live generator active
- **THEN** the system burns 10 credits via `credits:burn` and proceeds to generate

#### Scenario: Insufficient credits block generation
- **WHEN** a signed-in user with <10 credits clicks "Generate" with the live generator active
- **THEN** the system does NOT invoke the generator and displays a buy-credits prompt

#### Scenario: Mock generator remains free
- **WHEN** any user clicks "Generate" with the mock generator active
- **THEN** the system generates without burning credits

#### Scenario: Unsigned-in user attempts live generation
- **WHEN** a user without a session clicks "Generate" with the live generator active
- **THEN** the system displays the sign-in gate instead of generating

### Requirement: Balance indicator
The system SHALL display the current user's credit balance in the builder's top bar.

#### Scenario: Balance visible after sign-in
- **WHEN** a user has signed in
- **THEN** the top bar shows their current credit balance (fetched via `credits:getBalance`)

#### Scenario: Balance updates after burn
- **WHEN** a generation burns credits
- **THEN** the balance indicator reflects the new balance within the same frame

### Requirement: Insufficient-credits prompt
When generation is blocked due to insufficient credits, the system SHALL show a prompt with a direct action to buy credits.

#### Scenario: Buy prompt on blocked generation
- **WHEN** a user with 0 credits attempts live generation
- **THEN** the system shows a message indicating insufficient credits and a "Buy credits" button

#### Scenario: Prompt dismissed
- **WHEN** the user dismisses the insufficient-credits prompt
- **THEN** the prompt closes and the builder returns to its prior state
