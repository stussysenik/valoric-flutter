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

#### Scenario: Empty prompt rejected
- **WHEN** the user clicks Generate with an empty or whitespace-only prompt
- **THEN** the system does not invoke the generator; the prompt input shows a subtle
      "Describe your app" hint

#### Scenario: Prompt too long rejected
- **WHEN** the user enters a prompt exceeding 2000 characters
- **THEN** the system truncates to 2000 characters with a "Prompt truncated" indicator
      and proceeds with the truncated text (does not block the user)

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

#### Scenario: Preview shows empty state before generation
- **WHEN** no app has been generated yet
- **THEN** the preview canvas shows the empty state (template gallery + recent
      projects strip) as defined by the `open-editor-workflow` spec

#### Scenario: Preview loading state
- **WHEN** a generation is in progress
- **THEN** the preview canvas shows a loading stage with a shimmer skeleton and
      the current generation status ("Generating…", "Adjusting… (2/5)")

### Requirement: Generation latency budget
The system SHALL complete the core generation loop (prompt submitted → app visible in
canvas) within 60 seconds for 95th percentile.

#### Scenario: Fast generation
- **WHEN** a user submits a prompt and the generator produces valid IR on the first attempt
- **THEN** the app renders in the canvas within 30 seconds

#### Scenario: Slow generation with retries
- **WHEN** the generator requires 3 correction cycles before producing valid IR
- **THEN** the system displays progress ("Attempt 2 of 5...") and completes within 60 seconds

#### Scenario: Timeout exceeded
- **WHEN** a generation exceeds 60 seconds
- **THEN** the system displays "Generation timed out. Please try again." and does
      NOT burn credits; the user can retry or modify the prompt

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

#### Scenario: Content edit mode toggle
- **WHEN** the user enables "Content edit" mode in the toolbar
- **THEN** text nodes in the preview become editable inline (cursor appears, node is
      highlighted); in non-edit mode, text nodes are read-only

#### Scenario: Edit applies to generated apps only
- **WHEN** the mock generator produces an app and the user edits text
- **THEN** the edit works identically to the live generator path (the edit mechanism
      is generator-agnostic)

#### Scenario: Content edit does not burn credits
- **WHEN** the user edits a text node
- **THEN** no credits are deducted (edits are free); only full regenerations cost credits
