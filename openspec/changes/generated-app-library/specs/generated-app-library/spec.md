# Capability: generated-app-library

## ADDED Requirements

### Requirement: A dashboard document exercises grid and img

The generated app library SHALL include a dashboard-style document laid out as a
responsive card grid (`NGrid` with `Cols.c3`) plus a chart placeholder (`NImg`),
so the `grid` and `img` node kinds are exercised through the real
parse→eval→emit path.

#### Scenario: a dashboard prompt renders a card grid

- **WHEN** the prompt contains "dashboard", "analytics", or "metrics",
- **THEN** the builder renders a grid of stat cards and a chart placeholder, and
  the document parses to a `PApp`.

### Requirement: A tabbed document exercises the screen router

The generated app library SHALL include a multi-view document driven by a
`screen` router whose `at` cell is switched by `set` actions, so the `screen`
node kind and its router gate (every `set` `to` and the cell `init` resolve to a
screen child id) are exercised end to end.

#### Scenario: tapping a tab switches the visible screen

- **WHEN** the prompt contains "tabs", "app", or "router",
- **THEN** the builder renders a tab bar over a `screen` body, and tapping a tab
  replaces the visible screen with the named one.

#### Scenario: the router gate binds the at cell to screen child ids

- **WHEN** the tabbed document is parsed,
- **THEN** the router's `at` cell `init` and every `set` action's `to` value equal
  one of the screen's child ids, so `parseApp` returns a `PApp` (not a
  `PRefusal`).

### Requirement: A gallery document exercises img at scale

The generated app library SHALL include a gallery document — a grid of image
cards each with a caption — so `NImg` renders at scale inside a grid.

#### Scenario: a gallery prompt renders a grid of image cards

- **WHEN** the prompt contains "gallery", "images", or "photos",
- **THEN** the builder renders a grid of image cards, and the document parses to
  a `PApp`.

### Requirement: all new documents pass both parser gates

Every new canned document SHALL parse to a `PApp` with a non-empty node tree,
proving it is valid Valoric IR through the same gates a Cerebras-produced
document takes.
