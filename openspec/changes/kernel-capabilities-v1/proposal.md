# Proposal: kernel-capabilities-v1

## Why

Valoric's IR algebra + fold evaluator are the product. Every other change (builder,
IDE, design systems, composition rules) is packaging. The kernel is what generates
proven-correct apps from intent. Right now it handles card lists and polls — toys.

The kernel needs to prove it can express **real product complexity**: conditional
rendering, large-list windowing, optimistic actions with retry, live data binding.
These aren't speculative features. They're what every production app needs. The
support dashboard demo is the forcing function — each gap it hits becomes a new
kernel primitive that every future app inherits.

This change is **kernel-first, demo-proven**. The support dashboard isn't the
deliverable — the new kernel capabilities are. The dashboard just proves they work
together.

## What Changes

Each capability is a small, composable addition to the IR algebra + evaluator +
emitter. Independently testable. Independently valuable. The support dashboard is
the integration test.

1. **NIf node kind** — conditional rendering (show/hide based on cell value).
2. **Windowed NEach** — offset + limit for large lists (pagination/virtual scroll).
3. **ARetry action + SRefusal recovery** — optimistic writes that retry on failure.
4. **NLive cell binding** — external stream → cell → reactive re-render.
5. **Validation edges** — inline error messages driven by derived bool cells.
6. **Cross-screen undo** — RtHistory already records DevEvents; extend to undo
   across NScreen boundaries.

Plus the support dashboard mock app that exercises all six together.

## Capabilities

### New Capabilities
- `nif-node`: Conditional rendering node kind — `NIf(predicate, kids)`.
- `windowed-each`: NEach with `offset` + `limit` for pagination.
- `retry-action`: ARetry action with exponential backoff on SRefusal.
- `live-cell`: NLive cell origin — external stream binding.
- `validation-edges`: Inline validation messages via derived bool + text cells.
- `cross-screen-undo`: RtHistory spans screen transitions.

### Modified Capabilities
- `ir-algebra`: New sealed cases (NIf), new cell origin (NLive), new action (ARetry).
- `eval-runtime`: New switch cases for NIf, NLive re-pulse, ARetry recovery.
- `emit-target`: NIf → Visibility/AnimatedOpacity, windowed NEach → sliced list.
- `mock-generator`: Support dashboard demo (6+ coordinated screens).

## Impact

- **Affected code:**
  - `lib/src/ir/ir.dart` — NIf node kind, NLive cell origin, ARetry action.
  - `lib/src/ir/parse.dart` — validate NIf predicate, NLive config, ARetry params.
  - `lib/src/eval/eval.dart` — NIf eval (gate predicate), NLive re-pulse, ARetry loop.
  - `lib/src/emit/emit.dart` — NIf widget mapping, windowed list rendering.
  - `lib/src/ai/mock_generator.dart` — support dashboard demo app.
  - `lib/src/eval/history.dart` — cross-screen undo (if not already supported).
- **Tests:** New `test/ir/nif_test.dart`, `test/eval/windowed_each_test.dart`,
  `test/eval/live_cell_test.dart`, `test/eval/retry_test.dart`,
  `test/emit/support_dashboard_test.dart`.
- **Non-goals:** Cerebras integration for the support demo (mock-first), Stripe,
  builder UX changes, motion/animation (separate change), multi-file export.
