# Reorder List — proposal

The reading-list and kanban increments proved `move` with a literal key shuttling
cards between *separate* lists. The `before` parameter — which re-inserts the moved
item before a named anchor in the *destination* list — is still unused. It is the
natural primitive for **single-list reorder** (move an item up/down / before another).

## Problem

There is no generated-app document that reorders items *within* one list. `before`
is the seam, but it carries a **vanish hazard**: if the anchor key is not present in
the destination list, the item is removed from `from` and never re-added. That hazard
is only safe to exercise where the anchor is *guaranteed* present — a closed single
list where every candidate anchor is a sibling that is always there.

## Proposal

Add a `_reorderList` mock document: one closed list of ranked items, with per-item
"move before sibling" buttons authored OUTSIDE the `each` (move's key is a literal
string). Because every move targets the same list it reads from (`from == to`) and
every anchor is a guaranteed-present sibling, `before` reorder is safe by
construction. This is the first document that uses `before`, and the first that
reorders within a single list.

This extends the proven kanban/reading-list move pattern to the last unexercised
corner of the `move` action.
