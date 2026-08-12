# Kanban Board — design

## IR shape

Three list cells seeded with fixed-key cards:

| list      | seeded cards (key/title)        |
|-----------|---------------------------------|
| `todo`    | `t1` Write specs, `t2` Prototype |
| `doing`   | `d1` Review design               |
| `done`    | (empty)                          |

Each card is a rec `{key, title, star}` (`star` bool, all false initially).

Derived cells: `todo-n`, `doing-n`, `done-n` = `count()` of each list. `show-int` edges
feed badges `todo-count`, `doing-count`, `done-count`.

## Node tree

```
stack (dir v)
 ├─ heading: "Kanban", sub: "Three columns, live counts."
 ├─ columns: grid (cols 3)
 │    ├─ todo-col   → todo-head (label + todo-count) + todo-list (each)
 │    ├─ doing-col  → doing-head + doing-list (each)
 │    └─ done-col   → done-head + done-list (each)
 └─ moves: stack (dir v)   ← OUTSIDE each
      ├─ move-t1-doing  (move t1: todo→doing)
      ├─ move-d1-doing  (move d1: done→doing)   [a "send back" button]
      ├─ move-d1-done   (move d1: doing→done)
      └─ move-t2-done   (move t2: todo→done)
```

## Id discipline (Gate 2 global uniqueness)

Each `each` prefixes its internal ids; each column carries its own field edges:

- todo each: `td-row`, `td-title`, `td-star-mark`, `td-star`
- doing each: `dg-row`, `dg-title`, `dg-star-mark`, `dg-star`
- done each: `dn-row`, `dn-title`, `dn-star-mark`, `dn-star`

Field edges: `{.title→td-title,.star→td-star-mark}` (todo), `{.title→dg-title,...}`
(doing), `{.title→dn-title,...}` (done). `show-bool` renders the star state; the star
button is a row-scoped `toggle` on path `[row, field star]`.

## Move semantics

`move` writes BOTH lists and is a safe no-op when `key` isn't in `from`. So a "send
design back" button (`move d1: done→doing`) is a no-op until `d1` has actually reached
Done — honest, no special-casing. Counts re-evaluate in `pulse`.

## Test plan

1. `initial counts are 2 / 1 / 0` → proves three derived count cells render.
2. `moving a card todo→doing updates both counts` (2,1,0 → 1,2,0).
3. `tapping a star flips only that row` (toggle is row-scoped).
