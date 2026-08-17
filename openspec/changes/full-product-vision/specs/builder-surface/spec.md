## MODIFIED Requirements

### Requirement: Builder default view
Previously, the builder opened in the three-panel IDE view (nav sidebar / canvas /
inspector) for all users. Now, the builder SHALL open in a simplified "focus view" by
default: prompt bar at top, full-width canvas below, minimal chrome. The three-panel IDE
mode is accessible via an "Advanced" toggle for power users.

#### Scenario: New user opens builder
- **WHEN** a user who has never opened the builder navigates to it
- **THEN** the system shows the focus view: centered prompt input, device-frame canvas
  below, credit balance in the top-right corner

#### Scenario: Switch to advanced mode
- **WHEN** the user clicks "Advanced" in the toolbar
- **THEN** the system transitions to the three-panel IDE layout (nav sidebar, canvas,
  inspector) with the node graph and properties panel

#### Scenario: Preference persisted
- **WHEN** the user has previously used advanced mode
- **THEN** the builder reopens in the mode last used (persisted in localStorage)

### Requirement: Builder credit integration
Previously, the builder's generate button bypassed the credit system when using the mock
generator. Now, the builder SHALL integrate credit gating for the live generator path
while keeping the mock generator as the free demo/trial path.

#### Scenario: Mock generator (free)
- **WHEN** a signed-out user or a user with the "Demo" toggle active clicks Generate
- **THEN** the system uses the mock generator without burning credits

#### Scenario: Live generator (gated)
- **WHEN** a signed-in user clicks Generate with the live generator active
- **THEN** the system checks credits, burns 10 on success, and surfaces buy-credits
  on insufficient balance
