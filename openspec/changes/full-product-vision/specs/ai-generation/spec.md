## MODIFIED Requirements

### Requirement: Default generator selection
Previously, the mock generator was the default (offline-first, no API key needed). Now,
the Cerebras live generator SHALL be the default for signed-in users with sufficient
credits. The mock generator is the fallback for signed-out users and the free trial path.

#### Scenario: Signed-in user generates
- **WHEN** a signed-in user with ≥10 credits clicks Generate
- **THEN** the system uses the Cerebras live generator with the repair loop

#### Scenario: Signed-out user generates
- **WHEN** a signed-out user clicks Generate
- **THEN** the system uses the mock generator and displays a "Sign in for AI
  generation" prompt after the result

#### Scenario: User can override
- **WHEN** the user clicks the generator selector in the toolbar
- **THEN** the system allows switching between "AI (live)" and "Demo (offline)"
  regardless of sign-in state

### Requirement: Generation cost transparency
Previously, generation was free (mock) with no cost indication. Now, the system SHALL
display the credit cost before generation when using the live generator.

#### Scenario: Cost shown before generation
- **WHEN** a signed-in user with the live generator active hovers the Generate button
- **THEN** the system shows a tooltip: "Costs 10 credits. You have X remaining."

#### Scenario: Cost hidden for demo
- **WHEN** the mock generator is active
- **THEN** no cost is displayed (free)
