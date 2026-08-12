# Kanban Board — proposal

The generated-app library's documents so far exercise single-list patterns (todos,
reading list) and static layouts (landing, gallery, dashboard). None exercises the
action algebra's **multi-list coordination**: moving a card across *several* lists at
once, with each list's live `count()` re-evaluating. The reading list proved two-list
`move`; this extends it to three.

## What

A three-column kanban board (To Do / In Progress / Done). Each column is a list cell of
cards (recs of `{key, title, star}`). Cards shuttle between columns via literal-key
`move` buttons authored **outside** each `each` (move's key is a literal string, so a
per-row move button is not expressible — same constraint as the reading list). Each
column header shows a live `count()` badge (derived `int` → `show-int`). Each card has a
per-row star toggle (row-scoped `toggle` on a path, works inside `each`).

## Why now

- **Breadth.** This is the first document that coordinates three lists through one action
  algebra (`move`), proving the algebra scales past two lists. It's also the most visually
  distinctive generated app yet — a recognizable product surface, not a form or a list.
- **The literal-key constraint, compounded.** With three lists, the move panel has more
  buttons (one per card per direction), which stress-tests Gate 2's global node-id
  uniqueness and the edge-resolution-per-row machinery harder than the reading list did.
- **Honest surface.** `move`'s `before` parameter is still unused across the entire
  library; this document stays on literal-key moves (safe, no-op when the key isn't in
  `from`) and leaves `before` for a dedicated reorder increment where its vanish-hazard
  can be contained in a single closed list.

## Scope

In: three list cells, three derived `count()` cells, three `each`s with prefixed ids, a
move panel outside the eachs, per-row star toggles, widget tests proving a card move
updates both affected column counts and the star toggle flips per-row.

Out: `before`-based reorder (separate increment), drag-drop (not in the algebra), WIP
limits, card creation (would need `append` — proven already in todos).
