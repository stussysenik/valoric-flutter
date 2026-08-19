# Capability: open-editor-workflow

## ADDED Requirements

### Requirement: The editor is the default landing surface

When a user opens the app — unsigned or signed in — they SHALL see the builder
editor as the primary surface on first load, with no navigation required to reach
it. The editor's prompt rail and live preview are immediately visible and ready.

#### Scenario: unsigned user opens the app

- **WHEN** a user opens Valoric with no signed-in session,
- **THEN** the first screen is the builder editor (prompt rail + live preview),
  not the marketing scaffold.

#### Scenario: signed-in user opens the app

- **WHEN** a user opens Valoric with an active session,
- **THEN** the first screen is the builder editor, not the workspace dashboard.

### Requirement: Marketing is a destination, not the entry point

The marketing scaffold SHALL remain reachable from a dedicated navigation entry
point (sidebar destination and/or header link) so product information is one click
away, but it SHALL NOT be the default body on launch.

#### Scenario: marketing is reachable from the sidebar

- **WHEN** the user selects the marketing destination in the sidebar,
- **THEN** the marketing scaffold renders as the body.

#### Scenario: marketing is reachable from the builder header

- **WHEN** the user taps the marketing/learn link in the builder header,
- **THEN** the marketing scaffold renders as the body.

### Requirement: The empty state is a template gallery

The builder's first-run empty state SHALL show a template gallery of 6–8 concrete
templates (each a real prompt that produces a distinct app), so a first-time user can
launch a full generation immediately. Tapping a template fills the prompt rail and
triggers a generation.

#### Scenario: template gallery is visible on first run

- **WHEN** no document has been generated yet,
- **THEN** the empty state shows a grid of template cards (Landing, Dashboard, Chat,
  Todos, Settings, E-commerce, Portfolio, Blog).

#### Scenario: tapping a template generates its app

- **WHEN** the user taps the "Chat" template card,
- **THEN** the prompt rail fills with the chat-app prompt and the preview generates
  and renders the chat app.

### Requirement: Prior generations surface on first run

If the user has generated apps in a previous session, the empty state SHALL show a
recent-projects strip above the template gallery, so they can reopen prior work
without it being lost.

#### Scenario: recent projects strip appears for returning users

- **WHEN** no document is loaded AND there are prior generations in local history,
- **THEN** the empty state shows a "Recent" strip listing the prior projects.

### Requirement: Header carries project switcher + marketing link

The builder header SHALL include a project-switcher dropdown (to switch between
saved projects or start a new one) and a link to the marketing destination.

#### Scenario: project switcher is in the header

- **WHEN** there are saved projects,
- **THEN** the header shows a project-switcher dropdown listing them; selecting one
  loads it into the editor.
