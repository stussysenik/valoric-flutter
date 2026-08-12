# Filterable List — design

## IR shape

One authored list `items` of recs `{key, title, category}`, seeded six items across three
categories (so the filter visibly narrows the list):

| key | title               | category |
|-----|---------------------|----------|
| i1  | Write the brief     | work     |
| i2  | Ship the landing    | work     |
| i3  | Sketch the workflow | work     |
| i4  | Call the plumber    | home     |
| i5  | Plan the week       | home     |
| i6  | Read the new book   | leisure  |

A `str` cell `cur` holds the active category (init `work`). A derived list cell `shown`
filters `items` by `category == cur`. A derived int `shown-n` counts `shown`.

## Node tree

```
stack (dir v)
 ├─ heading: "Inbox", sub: "Filter by category."
 ├─ controls: stack (dir h)          ← OUTSIDE each
 │    ├─ all-btn   (set cur 'work')
 │    ├─ home-btn  (set cur 'home')
 │    └─ leisure-btn (set cur 'leisure')
 ├─ status: stack (dir h)
 │    └─ count   (show-int of shown-n)   ← live badge
 └─ list (each, src: shown)              ← DERIVED source
      └─ row (stack dir h): title, category-pill
```

Category buttons live OUTSIDE the `each` (they `set` a top-level cell, no row scoping).
The `each` reads the *derived* `shown` cell — the first computed `each` source. The count
badge re-evaluates reactively: derived cells re-evaluate on every pulse when a source
changes (eval.dart:254), and `shown` reads `cur`, so tapping a badge re-filters the list and
the count updates in one frame.

## Why `filter` is safe here (and only here)

`filter` removes items by exact `eqVal` match on a record field (ir.dart:750) — an absent
field matches nothing. `category` is present on every record and `cur` is always one of the
three real categories, so the predicate always matches a non-empty subset. There is no
vanish hazard (unlike `move`/`before`): filtering never removes the list itself, and the
derived cell is recreated on every pulse from the intact `items`.

## Id discipline

Single `each`, single prefixed edge set: `{.title → title, .category → pill}` (id-str). The
`shown` cell references `items` and `cur`; `shown-n` references `shown` — a 3-cell derived
chain the topological order (eval.dart:113) resolves in one pass.

## Test plan

1. `initial filter is work` → three work titles render, count badge reads "3", a `home`
   title is absent.
2. `tap home re-filters` → two home titles render, count reads "2", a work title is gone.
3. `tap leisure re-filters` → one leisure title renders, count reads "1".

The count badge is the unambiguous signal: it's a single derived int that can't be confused
with row content, exactly like the reading-list/kanban live counts.
