# Tasks: kernel-capabilities-v1

Ordered by dependency. Each is a verifiable unit. Done = tested + green.

- [x] 1. **NIf node kind — IR + parse**
  - Add `NIf(predicate: Expr, kids: ChildEntry[])` to `NodeKind` sealed class in `ir.dart`.
  - Add JSON serialization (`toJsonValue` / `fromJsonValue`).
  - Extend `parse.dart` gate 1: predicate must be a cell reference holding `VBool`; refuse otherwise.
  - Test: 3 cases in `test/ir/nif_test.dart` (valid NIf parses, non-bool predicate refuses, NIf in each parses). ✅

- [x] 2. **NIf — eval**
  - Extend `Eval._seed` to handle NIf (seed kinds/paths/slots for kids).
  - Extend `Eval._foldKind` to evaluate predicate: if true, render kids; if false, return empty NStack.
  - Extend topo-order and edge resolution to handle NIf nodes.
  - Test: 3 cases in `test/eval/nif_eval_test.dart` (true renders kids, false renders nothing, toggle updates). ✅

- [x] 3. **NIf — emit**
  - Extend `Emit._nodeRaw` to handle NIf: read predicate cell, render kids or `SizedBox.shrink()`.
  - Exhaustive switch — adding the case is compile-forced.
  - Test: 3 cases in `test/emit/nif_emit_test.dart` (visible when true, hidden when false, toggles on cell write). ✅

- [x] 4. **Windowed NEach — IR + parse**
  - Add `offset: Expr?` and `limit: Expr?` to `NEach` (nullable, default null).
  - Gate 1: if present, must be int cells or int literals.
  - Backward-compatible: existing NEach JSON without offset/limit still parses.
  - Gate 2: `_checkWindowExpr` validates offset/limit yield int. ✅

- [x] 5. **Windowed NEach — eval**
  - In `Eval._foldKind`'s NEach case: compute offset/limit from cells, slice the list.
  - Null offset → 0. Null limit → list.length.
  - Render kids over the slice only.
  - Test: 3 cases in `test/eval/windowed_each_test.dart` (full list when null, offset 2 limit 2 → 2 items, change offset via cell write). ✅

- [ ] 6. **ARetry action — IR + parse**
  - Add `ARetry(inner: ActionData, maxAttempts: int, baseDelayMs: int)` to `ActionData`.
  - Gate 1: maxAttempts > 0, baseDelayMs >= 0, inner is a valid action.
  - Test: 3 cases in `test/ir/retry_test.dart` (valid retry parses, maxAttempts=0 refuses, negative delay refuses).

- [ ] 7. **ARetry — eval**
  - Extend `Eval._write` to handle ARetry: try inner, on SRefusal retry with exponential backoff.
  - Backoff: `delay = baseDelayMs * 2^attempt`. Max attempts exhausted → return last SRefusal.
  - Test: 3 cases in `test/eval/retry_test.dart` (success on first try, success after retries, exhaustion returns refusal).

- [ ] 8. **NLive cell origin — IR + parse**
  - Add `NLive(uri: String, parser: Expr?)` as a new cell origin (mutually exclusive with `init`/`from`).
  - Gate 1: exactly one of `init`, `from`, `live` must be present.
  - Test: 3 cases in `test/ir/live_cell_test.dart` (valid live parses, init+live refuses, no origin refuses).

- [ ] 9. **NLive — eval**
  - Eval doesn't subscribe. Document that callers pulse with Write when data arrives.
  - Cell starts at type's zero. When Write arrives, normal pulse flow handles it.
  - Test: 2 cases in `test/eval/live_cell_test.dart` (initial zero, Write updates cell → derived recompute).

- [ ] 10. **Validation pattern (documentation)**
    - No new IR. Document the pattern: derived bool cell + derived text cell + edge to NText.
    - Add to system prompt so Cerebras generator knows the pattern.
    - Test: 2 cases in `test/eval/validation_pattern_test.dart` (valid → no error, invalid → error shows).

- [ ] 11. **Cross-screen undo — test**
    - Use existing `RtHistory`. Write a test that proves undo spans screens.
    - Claim ticket (queue screen) → navigate to detail → undo → ticket unclaims → queue updates.
    - Test: 1 case in `test/eval/cross_screen_undo_test.dart`.

- [ ] 12. **Support dashboard mock app**
    - Add `_supportDashboard` to `mock_generator.dart`.
    - 3 screens: queue (search + filter + list), detail (messages + actions), analytics (KPIs).
    - Uses NIf (role-based nav), windowed NEach (ticket list), ARetry (claim action),
      NLive (real-time tickets), validation (reply form).
    - Test: 1 case in `test/emit/support_dashboard_test.dart` (generates, renders, all interactions work).

- [ ] 13. **Launch gate**
    - All existing tests stay green (241 pass).
    - New kernel tests green (~25 cases across all capabilities).
    - Support dashboard generates and every interaction works end-to-end.
    - `flutter analyze` clean (0 errors).
