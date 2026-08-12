# Design: generated-app-polish

## Goal

Make the *default* generated app render its actual content, and add one document that
exercises the underused `AIncr` action so the generated-app library demonstrates a
live-updating interaction — not just toggles and list edits.

## Approach — mirror the proven todos pattern

The todos app is the reference for two mechanisms this increment relies on:

1. **Per-row text via edges.** A list cell's record fields flow into each'd text nodes
   through `{src:'<field>', dst:'<node>', fn:'id-str', slot:'text'}` edges. At fold time
   `_fieldSlot` matches `e.dst` against the (unscoped) template id and reads the field
   from the row `item` (`eval.dart:684-696`). The landing page's feature cards replicate
   this exactly: the `features` list cell already carries `title`/`body` fields; we add
   the two edges that were missing.

2. **Whole-cell int increment via `AIncr`.** `AIncr(cell)` increments one fixed int cell
   (`eval.dart:417`). A per-row field can't be incremented directly (no path-based incr),
   so the poll uses one int cell per option — a clean fit for a fixed ballot. The live
   count is shown through a `show-int` edge (`{src:'<cell>', dst:'<text>', fn:'show-int',
   slot':text'}`). Re-render after a press re-runs touched edges, so the displayed count
   updates without any extra wiring.

## Documents

- `_landingPage` (patched): edges `[]` → two field edges feeding `feat-t`/`feat-b`.
- `_pollApp` (new): a title, a fixed set of options (each an int cell seeded to a small
  number), a row per option showing the option label, the live count (show-int edge), and
  a `Vote` button (`AIncr`). A `Reset` button sets every count back to 0 via `ASet`.
  Dispatched on `poll`/`vote`/`voting`.

## Verification

- `flutter test test/emit/generated_theme_test.dart` — the two new tests green.
- `flutter test` — full suite green.
- `flutter analyze` — 0 errors.
