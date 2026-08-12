# Reorder List — design

## IR shape

One closed list `ranked` of recs `{key, title, pos}`, seeded four items:

| key | title        | pos |
|-----|--------------|-----|
| a   | Write specs  | 1   |
| b   | Prototype    | 2   |
| c   | Review design| 3   |
| d   | Ship it      | 4   |

`pos` is a faithful 1-based rank mirror (int) — a derived-free way to assert order
in tests: the rendered row shows its `pos`, so the sequence of pos values reads the
current order. (The `each` renders rows in list order, so pos-sequence == order.)

## Node tree

```
stack (dir v)
 ├─ heading: "Ranked", sub: "Reorder by moving before a sibling."
 ├─ ranked-list (each)
 │    └─ r-row (stack dir h): r-title, r-pos
 └─ moves: stack (dir v)   ← OUTSIDE each
      ├─ up-b  (move b before a)   → b jumps ahead of a
      ├─ up-c  (move c before a)   → c jumps to the front
      └─ down-c (move c before d)  → c drops one slot
```

All moves use `from == to == ranked`, so the list rewrites itself. Every anchor (`a`,
`d`) is a sibling guaranteed present → `before` is safe (no vanish).

## Why this contains the vanish hazard

`before` vanishes an item only when the anchor is absent from the destination. Here
the destination is always `ranked` and every anchor is another item in `ranked`, so
the anchor is *always* present. A `before`-based reorder is only demonstrably safe in
this single-closed-list shape — which is exactly why this is its own increment.

## Id discipline

Single `each` → one prefixed edge set: `{.title→r-title, .pos→r-pos}` (id-str,
show-int). No cross-column prefixing needed (one list).

## Test plan

1. `initial order is a,b,c,d` → pos sequence 1,2,3,4 renders.
2. `move b before a reorders to b,a,c,d` → pos of b now leads.
3. `move c before a brings c to front` → c leads, others shift.
