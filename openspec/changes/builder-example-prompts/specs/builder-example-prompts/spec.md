# Capability: builder-example-prompts

## ADDED Requirements

### Requirement: The empty state shows example prompts

The preview empty state SHALL show a row of clickable example prompts — one per
document type — so a first-time user can see what the product builds and launch a
generation without typing.

#### Scenario: example chips are visible before any generation

- **WHEN** no document has been generated yet,
- **THEN** the empty state shows example-prompt chips (Landing, Dashboard,
  Gallery, Tabs, Todos, Settings).

### Requirement: Tapping an example prompt generates its app

Tapping an example-prompt chip SHALL fill the prompt rail with the prompt text
and trigger a generation, so the live preview populates with the matching app.

#### Scenario: tapping "Dashboard" builds a dashboard

- **WHEN** the user taps the "Dashboard" example chip in the empty state,
- **THEN** the prompt rail fills with "an analytics dashboard" and the preview
  generates and renders the dashboard app.
