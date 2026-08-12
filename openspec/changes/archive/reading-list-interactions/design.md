# Design: reading-list-interactions

## Goal

Add a generated-app document that exercises the three interactive patterns the library
does not yet cover — `count()` derived live-counters, row-scoped `toggle` on a path, and
literal-key `move` between two lists — in one coherent product surface (a two-shelf
reading list). Raise both the quality floor *and* the engine-coverage breadth.

## Approach — three patterns, one document

The reading list is shaped so each underused capability maps to one visible feature:

1. **Live counters via `count()` derived cells.** Two int cells authored with
   `from:{fn:'count', of:{cell:'<shelf>'}}` (`parse.dart:~106`, `ir.dart:~1121`). At
   fold time each feeds a `show-int` edge into a badge text node. When a book moves, the
   shelf list changes, `pulse` re-evaluates the derived cells (`eval.dart:~254-275`), and
   the touched counter edges re-fire — the badges update with no manual refresh. This is
   the first document that proves derived cells end-to-end.

2. **Per-row favorites via row-scoped `toggle` on a path.** Each row renders a ♥ button
   with `act:{a:'toggle', path:{root:'<shelf>', steps:[{k:'row',v:''},{k:'field',v:'fav'}]}}`.
   `press` extracts the row from the button id's `__<key>` suffix (`eval.dart:~342-348`),
   and `AToggle` scopes the path with `Ir.bindRow(path, row)` (`eval.dart:~406`), so the
   flip lands on exactly that item. The indicator reads `fav` through a `show-bool` edge.
   This is the same mechanism the todos app uses for its per-row done-toggle.

3. **Move between shelves via literal-key buttons OUTSIDE the `each`.** `move`'s `key` is
   a literal string baked into the document (`parse.dart:~336`); `eval` matches by
   `kv == key` and never reads the press row (`eval.dart:~507-510`). A per-row move button
   inside `each` is therefore impossible. Instead one move button per *fixed-key* book is
   authored outside the `each`, labeled with the title, firing
   `{a:'move', from:'unread', to:'read', key:'<key>'}`. `AMove` is a safe no-op when the
   key isn't in `from` (writes both lists back unchanged, `eval.dart:524-549`), so pressing
   a book that's already moved does nothing.

## Node-id constraint (gate 2)

`_checkEntry` walks into every `each`'s kids and checks ids against one global `seen`
map (`parse.dart:~1245,1274-1276`). So authored node ids must be globally unique *across
both `each`s and the top-level tree*, even though edge resolution matches by authored
`dst` per row-item (`eval.dart:~687`). Resolution: the unread `each` prefixes its internal
ids `u-*`, the read `each` prefixes `r-*`, and each shelf gets its own field edges
(`{.title→u-title, .fav→u-fav-mark}` and `{...r-...}`). The heading id is `heading` to
avoid colliding with the (now prefixed) row titles.

## Documents

- `_readingList` (new): title + sub, an unread shelf (count badge + `each` of its 3 seeded
  books), a read shelf (count badge + `each`, starts empty), and a `move` panel of three
  literal-key buttons. Dispatched on `reading`/`book`/`library` (placed *before* the
  `list`→todos branch, since "reading list" contains "list").

## Verification

- `flutter test test/emit/generated_theme_test.dart` — the two new tests green:
  - moving a book unread→read drives the counters 3→2 and 0→1;
  - tapping ♥ flips exactly one row's indicator (1 true, 2 false remain).
- `flutter test` — full suite green.
- `flutter analyze` — 0 errors.
