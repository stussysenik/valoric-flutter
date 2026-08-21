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

#### Scenario: Auto-switch to live on sign-in
- **WHEN** a user signs in while the mock generator is active and they have sufficient
      credits
- **THEN** the system switches to the live generator and displays a brief "AI generation
  unlocked" toast

#### Scenario: Auto-switch to demo on insufficient credits
- **WHEN** a signed-in user's balance drops below 10 credits during a session
- **THEN** the system does NOT auto-switch; the next Generate attempt shows the
      insufficient-credits prompt (not a silent fallback)

### Requirement: Generation cost transparency
Previously, generation was free (mock) with no cost indication. Now, the system SHALL
display the credit cost before generation when using the live generator.

#### Scenario: Cost shown before generation
- **WHEN** a signed-in user with the live generator active hovers the Generate button
- **THEN** the system shows a tooltip: "Costs 10 credits. You have X remaining."

#### Scenario: Cost hidden for demo
- **WHEN** the mock generator is active
- **THEN** no cost is displayed (free)

#### Scenario: Cost in button label
- **WHEN** the live generator is active and the user is signed in
- **THEN** the Generate button label reads "Generate (10 cr)" with the credit cost
      as a muted suffix

### Requirement: Repair loop progress indication
When the AI generator produces invalid IR and the repair loop engages, the system SHALL
show progress to the user.

#### Scenario: Repair attempt visible
- **WHEN** the generator requires a correction cycle (gate failure → retry)
- **THEN** the system displays "Adjusting… (attempt 2 of 5)" in the status area

#### Scenario: All repair attempts exhausted
- **WHEN** the repair loop fails to produce valid IR after 5 attempts
- **THEN** the system displays "The AI couldn't produce a valid app after 5 tries.
      Try rewording your prompt." and does NOT burn credits

#### Scenario: Repair succeeds on later attempt
- **WHEN** the generator produces valid IR on attempt 3
- **THEN** the system renders the app normally and the repair attempts are NOT shown
      to the user (only the final result matters); the burn happens once as usual

#### Scenario: Generation latency indicator
- **WHEN** a generation is in progress
- **THEN** the system shows a progress indicator with elapsed time; if the generation
      exceeds 30 seconds, the message switches to "This is taking longer than usual…"
