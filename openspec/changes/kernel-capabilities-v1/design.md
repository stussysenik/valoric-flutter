# Design: kernel-capabilities-v1

## Context

Valoric's kernel (IR algebra + fold evaluator + emit target) handles card lists and
polls. Real products need conditional rendering, large-list windowing, resilient
actions, live data, validation, and cross-screen undo. These aren't features —
they're **properties of a capable kernel**. This change adds six small, composable
capabilities, each proven by the support dashboard integration demo.

## Goals / Non-Goals

**Goals**
- Six new kernel capabilities, each independently testable and valuable.
- Support dashboard demo exercises all six in one cohesive product.
- IR stays a closed algebra — every switch remains exhaustive.
- Eval stays a pure fold — no mutable state leaks.
- All existing tests stay green (241 pass).

**Non-goals**
- Cerebras generator producing the support IR (mock-first, live later).
- Animation/microinteractions (separate change — motion layer).
- Builder UX changes (separate change).
- Stripe, credits, export (already shipped or separate).

## Decisions

### D1 — NIf is a node kind, not an edge
Conditional rendering could be an edge (hide slot when false) or a node kind.
**Node kind wins**: it composes with every parent (Stack, Grid, Each, Screen),
keeps edges simple (they only move data, not visibility), and the emit mapping is
trivial (Visibility widget). An edge-based approach would need conditional logic
in every emitter case.

### D2 — Windowed NEach via offset/limit params
Not a new node kind. NEach already iterates a list. Adding `offset` and `limit`
fields (default: 0 and list.length) means windowing is backward-compatible — existing
apps don't change. The evaluator slices in `_foldKind`'s NEach case. The emitter
renders the slice. Pagination controls are just buttons that `set` the offset cell.

### D3 — ARetry wraps SRefusal, doesn't replace it
`SRefusal` stays the typed failure. `ARetry` is a new action that catches SRefusal
from its inner action and retries with backoff. This means retry is composable —
any action (set, append, patch, move) can be wrapped in retry without modifying the
action itself. The evaluator's retry loop: try → on SRefusal, wait 2^attempt ms,
retry up to maxAttempts.

### D4 — NLive is a cell origin variant
Cells state exactly one origin: `init` or `from`. Adding `NLive` (stream URI) as
a third origin keeps the invariant (exactly one origin, gate 1 enforces). When an
external event arrives, the caller pulses with a Write to the live cell. The evaluator
doesn't know about streams — it just sees a new Write. Clean separation: the runtime
stays pure, the caller owns the subscription.

### D5 — Validation is derived cells + edges, not a new node
No `NValidation` node. Validation is:
- A derived bool cell: `is_valid = name != '' && email contains '@'`
- A derived text cell: `error_msg = if name == '' then 'Required' else ...`
- An edge: `error_msg` → `NText` slot

This reuses existing primitives (derived cells + edges) and keeps the IR minimal.
The emitter already renders NText from slot values. No new node kind needed.

### D6 — Cross-screen undo via existing RtHistory
`RtHistory` already records every DevEvent. Undo walks back through events regardless
of which screen they came from. The support demo proves this: claim a ticket on the
queue screen, navigate to detail, undo — the claim reverses and the queue updates.
No new history machinery — just a test proving the existing machinery spans screens.

## Capability Specifications

### C1 — NIf node kind

**IR:**
```
NIf(predicate: Expr, kids: ChildEntry[])
```
- `predicate`: a cell reference or boolean expression.
- `kids`: rendered when predicate is true, omitted when false.
- `pos`: inherits from parent (like all children).

**Eval:**
- Gate: predicate must be a cell that holds VBool.
- Emit: `Visibility(visible: cellValue, child: ...)` or `AnimatedOpacity`.

**Test:** Admin sees analytics tab, agent doesn't. Toggle role → tab appears/disappears.

### C2 — Windowed NEach

**IR:**
```
NEach(src: String, offset: Expr?, limit: Expr?, kids: ChildEntry[])
```
- `offset`: int cell or literal — start index (default 0).
- `limit`: int cell or literal — max items (default: list length).
- Backward-compatible: null offset/limit = full list.

**Eval:**
- Compute offset/limit from cells at fold time.
- Slice the list: `items[offset : min(offset+limit, items.length)]`.
- Render kids over the slice.

**Test:** 1000 items, offset=50, limit=20 → renders items 50-70. Change offset →
renders 70-90.

### C3 — ARetry action

**IR:**
```
ARetry(inner: ActionData, maxAttempts: int, baseDelayMs: int)
```
- `inner`: any action to retry.
- `maxAttempts`: retry count (default 3).
- `baseDelayMs`: initial backoff (default 1000ms, doubles each attempt).

**Eval:**
- Try inner action.
- On SRefusal: schedule retry after `baseDelayMs * 2^attempt`.
- On success: return SOk.
- On exhaustion: return last SRefusal.

**Test:** Mock SRefusal on first two attempts, success on third → action succeeds
after two retries.

### C4 — NLive cell origin

**IR:**
```
Cell(id, ty, live: LiveConfig?)
LiveConfig(uri: String, parser: Expr?)
```
- Mutually exclusive with `init` and `from` (gate 1 enforces).
- `uri`: stream identifier (WebSocket URL, SSE endpoint, etc.).
- `parser`: optional expression to transform incoming data.

**Eval:**
- Eval doesn't subscribe. Caller pulses with Write when data arrives.
- Re-evaluation happens through normal pulse → derived cells → edges.

**Test:** External Write to live cell → derived cells recompute → edges fire →
UI updates.

### C5 — Validation (derived cells + edges)

**Pattern:**
```
Cell(is_valid, bool, from: XBin(...))      // derived: name != '' && email != ''
Cell(error_msg, str, from: XFn(...))       // derived: error text
Edge(error_msg → error_text_node, slot: text)
```

**Eval:** Standard derived cell evaluation. No new eval logic needed.

**Test:** Empty name → error shows. Type valid name → error clears. All derived,
all reactive.

### C6 — Cross-screen undo

**Existing machinery:**
- `RtHistory` records every DevEvent.
- `undo()` walks back one event.
- `jumpTo()` teleports to any point.

**Test:** Claim ticket → navigate → undo → ticket unclaims → queue re-renders.
Proves history spans screens.

## Risks

| Risk | Mitigation |
|------|------------|
| NIf predicate complexity grows | Restrict to cell references in v1; expressions in v2 |
| Windowing breaks existing apps | Null offset/limit defaults to full list; backward-compatible |
| Retry adds eval complexity | Retry loop is in Eval.press only; pure fold unchanged |
| Live cell breaks purity | Eval doesn't subscribe; caller owns subscription; Write is the only entry |
| Cross-screen undo has edge cases | Start with full-history undo; scope-aware undo in v2 |

## Migration

- New: `NIf` case in `NodeKind` sealed class.
- New: `NLive` case in `CellOrigin` (or equivalent).
- New: `ARetry` case in `ActionData` sealed class.
- Modified: `NEach` gets optional `offset`/`limit`.
- Modified: `Eval._foldKind` handles NIf + windowing.
- Modified: `Eval._write` handles ARetry.
- Modified: `parse.dart` validates new forms.
- New: Support dashboard in `mock_generator.dart`.
- New: Tests for each capability + integration test.
