# Filterable List — spec

## Capabilities

### `parse-filter-payload`

The parser builds a filter expression from a payload-carrying wire form.

**Given** `_readExpr` encounters `{fn: 'filter', of: <expr>, field: <str>, to: <expr>}`
**When** it parses the `fn` operand
**Then** it returns `XFn(FFilter(Pred(field, to)), of)` and the existing `_predOperand`
gate-2 check validates the predicate type against the record field.

**And** the payload-less λs (`count`, `id-str`, …) still route through `readFn` unchanged.

### `reactive-derived-each`

An `each` reads a derived cell as its source and re-renders when the derivation changes.

**Given** a `filter`-derived list cell `shown` whose predicate reads a `str` cell `cur`
**When** an action writes `cur` (a `set` button)
**Then** the pulse re-evaluates `shown` (eval.dart:254), the `each` re-renders the narrowed
list, and a `count()` badge re-reads the new length — all in one frame.

## Requirements

- `filter` parses only from the `{fn, of, field, to}` shape; any other key set refuses.
- `to` may be `XCell` (reactive), `XLit` (static), or any expr `_readExpr` builds.
- The predicate field must exist on the record and match the operand type (existing gate 2).
- A `_filterList` document renders through `parseApp` → `PApp` (not `PRefusal`).
- Tapping each category button re-filters the list and updates the live count badge.
