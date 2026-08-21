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

#### Scenario: Focus view toolbar
- **WHEN** the builder is in focus view
- **THEN** the toolbar shows: theme toggle, device frame toggle (mobile/tablet/desktop),
      and the "Advanced" toggle — but hides the graph/web/editor/dashboard tabs and
      code mode toggle (those are IDE-mode features)

#### Scenario: Transition animation
- **WHEN** the user toggles between focus and advanced mode
- **THEN** the layout animates smoothly (cross-fade + slide, ≤ 300ms) so the canvas
      appears to expand/contract rather than snap

#### Scenario: Prompt bar layout in focus view
- **WHEN** the builder is in focus view
- **THEN** the prompt input spans the full width below a slim header, with the
      Generate button inline on the right and a template-gallery button on the left

#### Scenario: Credit balance in focus view
- **WHEN** a signed-in user views the builder in focus view
- **THEN** the credit balance indicator ("X credits") appears in the top-right corner
      with a "Buy credits" link that opens the buy-credits sheet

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

#### Scenario: Generator selector visible
- **WHEN** the builder toolbar is visible
- **THEN** a generator selector allows switching between "AI (live)" and "Demo
      (offline)" regardless of sign-in state

#### Scenario: Cost tooltip on Generate
- **WHEN** a signed-in user with the live generator active hovers the Generate button
- **THEN** the system shows a tooltip: "Costs 10 credits. You have X remaining."

#### Scenario: Cost hidden for demo
- **WHEN** the mock generator is active
- **THEN** no cost tooltip is displayed (generation is free)
