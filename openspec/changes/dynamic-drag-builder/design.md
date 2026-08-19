# Design: Dynamic Drag-and-Drop Builder

## Context

Valoric's builder has a working kernel (IR → parse → eval → emit, 177 tests)
and a mock generator that emits valid IR. But the surface is static: the
component palette click-inserts a *prompt snippet* that an LLM may act on
later. The user never sees their action land. This change makes drag the
primary build act and makes the result land live.

The surface is a single minimalist essentialist view (spec task 4.1, "Focus
View") that becomes the default. The three-panel IDE stays available as an
"Advanced" toggle for power users.

## Goals / Non-Goals

**Goals**
- Drag palette component → lands in live app in <1s, with motion.
- Real copy on every surface the user reads.
- Dropped nodes are *valid IR* (cells/edges/ids correct), re-evaled, rendered.
- B2B-framed default; honest empty/loading/success states.
- All 177 existing tests stay green.

**Non-Goals**
- Stripe, credits, deploy, gallery (sequenced after).
- Prompt-first as default (demoted to "refine").
- Mobile native.

## Decisions

### D1 — Drag-first, prompt-as-refine
The palette tiles become `Draggable<CompKind>`. The canvas is a
`DragTarget<App>`. Drop = append a valid node to the IR, `Eval.init`, re-render.
The prompt box stays as a secondary "describe to refine" input that calls the
existing `_generate()`.

### D2 — Real IR mutation, not a parallel model
Dropped nodes are constructed as typed IR (`NText`, `NButton`, `NStack`, …)
with correct cells/edges/unique ids, appended to the root `NStack`'s kids.
Re-evaluated through the existing `Eval.init` + `RtHistory` pipeline. No
separate "canvas model" — the IR is the single source of truth.

### D3 — Honest empty state
When nothing is built, the canvas shows a designed empty stage: a single
short headline + the gesture hint ("Drag a component here"). Not a fake
success, not a banner over a broken list.

### D4 — Interactive-by-default
A dropped `NButton` binds a fresh counter cell (`AIncr`) so clicking it in the
live preview increments a number. The "dynamic" proof is immediate: what you
build does something the moment it exists.

## Risks

| Risk | Mitigation |
|------|-----------|
| Id collisions on repeated drops | Monotonic counter from `_nextId(app)` seeded by current node count |
| Drop on non-stack root | Root is always an NStack in drag mode; wrap if needed |
| Re-eval cost on every drop | `Eval.init` over a small tree is <1ms; fine for v1 |
| Builder regressions | All 177 tests green before and after; new widget tested in isolation |

## Migration

- New file: `lib/src/builder/drag_canvas.dart` (the drag surface).
- BuilderScreen gains a `_dragMode` flag (default true); toggles the center
  content between `DragCanvas` and the existing three-panel IDE.
- No schema changes; no data migration.
