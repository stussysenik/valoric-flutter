## ADDED Requirements

### Requirement: Prompt-driven generation
The system SHALL accept a natural language prompt from the user and produce a working
application through the pipeline: prompt → AI generation → IR parse (2-gate) → eval → render.

#### Scenario: Successful generation from prompt
- **WHEN** a signed-in user with sufficient credits enters a prompt and clicks "Generate"
- **THEN** the system invokes the live generator, parses the IR through both gates,
  evaluates the app, and renders it in the canvas within 60 seconds

#### Scenario: Generation produces invalid IR
- **WHEN** the AI generator produces IR that fails gate 1 (shape) or gate 2 (graph)
- **THEN** the repair loop feeds the exact refusal (gate, path, message) back to the
  model as a correction turn, up to 5 attempts

#### Scenario: All repair attempts exhausted
- **WHEN** the repair loop fails to produce valid IR after 5 attempts
- **THEN** the system displays a refusal message to the user and does NOT burn credits

### Requirement: Real-time preview
The system SHALL render the generated app in a device-frame preview canvas that supports
mobile/tablet/desktop viewports with a toggle.

#### Scenario: Preview renders generated app
- **WHEN** generation completes successfully
- **THEN** the preview canvas displays the app in the selected device frame with
  interactive elements (buttons, inputs) wired to the eval runtime

#### Scenario: Viewport toggle
- **WHEN** the user switches between mobile/tablet/desktop
- **THEN** the preview canvas re-renders at the corresponding breakpoint without
  re-generating the app

### Requirement: Generation latency budget
The system SHALL complete the core generation loop (prompt submitted → app visible in
canvas) within 60 seconds for 95th percentile.

#### Scenario: Fast generation
- **WHEN** a user submits a prompt and the generator produces valid IR on the first attempt
- **THEN** the app renders in the canvas within 30 seconds

#### Scenario: Slow generation with retries
- **WHEN** the generator requires 3 correction cycles before producing valid IR
- **THEN** the system displays progress ("Attempt 2 of 5...") and completes within 60 seconds

### Requirement: Content editing
The system SHALL allow inline editing of text nodes directly in the preview canvas without
re-generating the full app.

#### Scenario: Edit text node
- **WHEN** the user clicks a text node in the preview and types new content
- **THEN** the runtime's `Eval.update` produces a new `Rt` with the edited text, and the
  canvas re-renders immediately

#### Scenario: Edit persists as version
- **WHEN** the user edits text and then generates a new version
- **THEN** the previous edit is preserved in the version history and can be reverted
