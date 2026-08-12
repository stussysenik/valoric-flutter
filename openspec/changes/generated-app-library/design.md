# Design: generated-app-library

## Goal

Expand the offline generated-app library from three to six document types so the
builder preview shows real variety and the full node vocabulary — especially
`grid`, `img`, `screen` — is exercised through the real parse→eval→emit path.

## Documents

All built with the existing `_n`/`_pos`/`_doc`/`_listCell`/`_strCell` helpers.
Child positions always come from `Ir.spread`, so they are valid base-62
fractions in ascending order.

### 1. Dashboard — keyword `dashboard` (also `analytics`, `metrics`)

A metrics overview. Exercises `grid` + `img`.

- Root stack (v, gap between-groups).
- Header: title "Analytics" + muted subtitle.
- A `grid` (Cols.c3, gap groupPad) of six stat cards. Each card is a stack with a
  big number, a label, and a tiny delta ("+12%"). Cards use `paper-mid` bg,
  hairline border, `radius: l`, `shadow: soft`.
- A chart block: a tall card (`img` placeholder with alt "Traffic this month")
  under a "Traffic" heading.

### 2. Tabbed app — keyword `tabs` (also `app`, `router`)

A multi-view app driven by a `screen` router. Exercises `screen` + `set`.

- One string cell `view`, init `'home'` — the router's `at`.
- Root stack: a tab bar (three buttons) + the `screen(at: 'view')` body.
- Each tab button is a `set` action: `{'a':'set','cell':'view','to':{'t':'str','value':'home'|'stats'|'profile'}}`.
- The `screen` has three child stacks, ids `home`/`stats`/`profile` (matching
  the `to` values and the cell's `init`). Each screen is distinct content:
  - `home`: a welcome hero + a `grid` of two quick-link cards.
  - `stats`: a `grid` (Cols.c2) of four stat cards.
  - `profile`: a form (name/email inputs + a Save button).

The `set` action's `to` values and the cell's `init` all resolve to screen child
ids, satisfying the router gate (`_routes` + the `at`-cell init check).

### 3. Gallery — keyword `gallery` (also `images`, `photos`)

An image-grid. Exercises `img` at scale inside `grid`.

- Root stack: title "Gallery" + muted subtitle.
- A `grid` (Cols.c3) of nine image cards. Each card: an `img` (distinct alt) +
  a caption. Cards use `paper-mid` bg, hairline border, `radius: l`.

## Dispatch

Extend `_select` with three new keyword checks before the existing ones. Order:
dashboard → gallery → tabs → (existing) todos → settings → landing default.

## Why these three

Each one maps to a node kind the current library neglects: dashboard → `grid`+
`img`, tabs → `screen`+`set`, gallery → `img` at scale. Together with the
existing landing/todos/settings, all nine node kinds now appear in at least one
canned document, and `screen` — the only navigation primitive — is finally
covered.

## Verification

- Extend `mock_generator_test.dart`'s parse loop to include the three new
  prompts; every document must parse to a `PApp` with a non-empty tree.
- Add a render test in `generated_theme_test.dart`: pump the tabbed app, assert
  the Home screen shows, tap the Stats tab, assert the Stats screen replaces it.
  This proves the `screen` router + `set` action work end to end through emit.
- `flutter analyze` 0 errors; `flutter test` all green.
