# Valoric for Flutter

> The open-source substrate where invalid software is unrepresentable.

**Core formula:** `state = fold(ledger)`. An `App` is immutable data; the runtime
folds expression evaluation over it. No object holds hidden state. The canvas, the
text, and the running app are projections of one artifact.

This is a faithful port of a Haxe kernel (`kernel/ir/Ir.hx`, `kernel/scale/Scale.hx`,
`kernel/eval/Eval.hx`). The closed algebras and sealed sums are the whole point —
exhaustiveness *is* the compiler. A switch that forgets a case fails to compile, and
that is the difference between a compiler and a generator.

---

## Architecture

**Data flow (one direction, no shortcuts):**
```
natural language ──▶ Generator seam ──▶ IR JSON ──▶ parseApp (2 gates)
                                                          │
                                                   PApp ──┤── PRefusal
                                                          ▼
                                                   Eval.build (fold)
                                                          ▼
                                                   Emit → Flutter widgets
```

| Layer | Path | Role |
|-------|------|------|
| IR | `lib/src/ir/ir.dart` | Closed algebra: `Ty`, `Val`, `Expr`, `Fn`, `ActionData`, `NodeKind`, `App`, `Cell`, `EdgeData` |
| Parser | `lib/src/ir/parse.dart` | Two-gate judge: `g1Shape` (shape) → `g2Graph` (graph). Returns `PApp` / `PRefusal` |
| Canonical | `lib/src/canonical/` | Byte-stable JSON: integer-only ledger, UTF-8 byte-ordered keys, deterministic |
| Scale | `lib/src/scale/` | Style algebra. `style.dart` = data surface (`Style` + sealed `Paint`); `scale.dart` = token tables / `cssOf` |
| Eval | `lib/src/eval/eval.dart` | `state = fold(ledger)`. `Rt` runtime, `Eval.build`, `Write`, glitch-freedom via `evals` counter |
| History | `lib/src/eval/history.dart` | `RtHistory` time-travel: `DevInitial / DevGenerated / DevPressed / DevEdited / DevTeleported` |
| Emit | `lib/src/emit/emit.dart` | Flutter render target — folds the evaluated `App` into widgets |
| AI | `lib/src/ai/` | `Generator` seam: `mock_generator` (default, offline) + `cerebras_generator` (live). `system_prompt.dart` = IR-grammar contract |
| Builder | `lib/src/builder/` | Product surface: prompt rail, live preview, template gallery, project export |
| Templates | `lib/src/builder/templates.dart` | 11 finished apps built through the Dart IR API, correct by construction |
| Billing | `lib/src/billing/` | License key algebra, HTTP client, key store, credits chip, pricing sheet |
| API | `api/` | Stripe checkout + webhook mint, Upstash credit counter, license and consume handlers |
| Surfaces | `web/landing.html`, `web/success.html` | Static pricing and payment receipt; Flutter builder served under `/app/` |

---

## The IR algebra (the 10 node kinds)

`NodeKind` is a sealed sum. Every kind says how a node behaves; `Role` says what
semantic part it plays (`rHead/rSub/rBody/rNote/rNav/rItem/rMedia/rVal/rNone`).

| Kind | Key fields | Purpose |
|------|------------|---------|
| `NStack` | `dir` (`dh`/`dv`), `gap` (`SpaceRank`), `kids` | Vertical/horizontal layout |
| `NText` | `content` | Text |
| `NButton` | `label`, `act` (`ActionData`) | Triggers an action |
| `NInput` | `cell`, `placeholder` | Binds input to a cell |
| `NEach` | `src` (list cell), `kids` | Reactive repeater — iterates a **list cell only** |
| `NImg` | `src`, `alt` | Image |
| `NGrid` | `cols` (`c2`/`c3`/`c4`/`c6`), `gap`, `kids` | Responsive card grid |
| `NScreen` | `at` (TStr cell holding shown screen id), `kids` | Router — the only navigation primitive |
| `NPath` | `cmds` (integer-lattice `PathCmd` list) | Vector path with integer-scaled NURBS control points |
| `NIf` | `predicate` (VBool cell), `kids` | Conditional rendering — visibility driven by data |

`App = { v: 0, cells: Cell[], edges: EdgeData[], root: Node, clock: String? }`

- A `Cell` states exactly one origin: an `init` value **or** a `from` expression — never both, never neither (gate 1 refuses).
- `clock` is time-as-value: one TInt cell the **caller** pulses every delta. Time is a value the document names, never a service the runtime owns.
- `EdgeData = { src, fn, dst, slot }` — the data-flow graph edges the evaluator folds over.

**Style** (`Style`) is a struct of nullable, default-null fields — every field is
optional so adding one never breaks old documents. Paint is a sealed sum
(`PRole/PInk/PPaper/PBlue/PAmber/PGreen/PRed`), each variant carrying its own tone.
All switches over these are exhaustive at compile time.

---

## Conventions (non-negotiable)

1. **Closed algebras only.** New `Ty`/`Val`/`Expr`/`NodeKind`/`ActionData` cases go
   in `ir.dart` as sealed-class variants. Every `switch` over them must stay exhaustive —
   that exhaustiveness is the kernel's correctness guarantee. Never a raw `dynamic`
   escape hatch.
2. **Immutability.** `App`, nodes, cells, values — all immutable. The runtime returns
   new copies; nothing mutates in place. `Write` is the only unit of change, and the
   ledger folds over it.
3. **Canonical JSON is integer-only and deterministic.** No floats ("float
   unrepresentable in ledger v0"). Keys emitted in UTF-8 byte order. Two equal values
   always serialize to the same bytes.
4. **Generator seam is stateless + re-entrant.** `generate(prompt)` may be called many
   times per session. `Prompt.prior` carries the previous IR JSON for iteration.
   `GenerationException` is the typed failure — never string-match.
5. **Time is a value, not a service.** The `clock` cell is pulsed by the caller; the
   runtime never owns a timer.
6. **Faithful port.** The Haxe kernel is the spec. When in doubt, mirror its structure.
7. **No object holds hidden state.** `UI = f(state)`. Components dispatch intents and
   render data; business logic lives in isolated, testable modules.

---

## Build & run

```bash
flutter run -d chrome                      # mock generator, offline, default
flutter run -d chrome --dart-define=VALORIC_GENERATOR=cerebras \
              --dart-define=CEREBRAS_API_KEY=...   # live LLM
```

The builder runs with **no network out of the box** — the mock generator is the
default so the product demonstrates itself offline. The Cerebras key comes from
`--dart-define`, never hardcoded.

**Assets:** `assets/corpus/todos.json` is a compile-time const embed (via
`scripts/embed_corpus.py`). On Flutter web, `rootBundle` truncates assets — the
corpus is embedded as a const, not read at runtime. Don't change that.

---

## Testing

```bash
flutter test                 # full suite (201 tests, 1 skipped)
flutter analyze              # must be 0 errors, 0 warnings
npm run test:api             # billing API units (11 tests, no Redis or Stripe)
```

- **Cheap signals first.** Unit + widget tests are the gate; no browser/E2E unless
  the user explicitly asks. Prove a test is real by making it go red first.
- **Lean4-verified testing is expensive** and only worth it when the spec is
  rock-solid — don't reach for it on a moving target.
- The Cerebras repair-loop test (`test/ai/cerebras_generator_test.dart`) uses a
  `MockClient` (fake HTTP, no key, no network) — that's the pattern for testing the
  live path deterministically.

---

## In-flight work (OpenSpec)

Driven through `openspec/changes/`. Baseline: **270 pass, 1 pre-existing skip, 0 failures**. Most infrastructure (Convex backend, credit burn, `Architecture` annotation, `ProjectEmitter`, buy-credits UI, sign-in gate, restructured `root_scaffold`) landed via desktop-sync; the gaps below are the genuine remaining pieces.

| Change | Status | Gap |
|--------|--------|-----|
| `builder-example-prompts` | **done** | Empty-state prompt chips + `onTry` callback built and tested |
| `design-polish` | **done** | Preview motion, inspector readback, type hierarchy, chrome all built and tested |
| `cerebras-repair-loop` | done | — |
| `generated-app-design-system` | done | — |
| `generated-app-library` | done | — |
| `dynamic-drag-builder` | **done** | DragCanvas + palette + interactive-by-default + BuilderScreen-default; `drag_canvas_test.dart` green |
| `mcp-pipeline-composer` | **done** | Composition engine, annotated IR, ProjectEmitter multi-file export, zip download, credit-gated export, inspector re-annotation |
| `connected-product-surface` | **partial** | Backend + client + burn + builder-first nav done. Remaining: populate `app.architecture` at gen-time from composition algorithm; tests |
| `fission-ai` | **partial** | Convex backend + `ConvexClient` + 3 free-trial credits (`users.ts`) + sign-in gate done. Remaining: client-side credit-loop tests |
| `open-editor-workflow` | **done** | Header bar + project switcher + sign-in + `NavDestination.marketing` + template gallery (8 templates) + recent strip + callbacks + `open_editor_workflow_test.dart` (9 tests) green. Center tab strip overflow fixed via horizontal scroll. |
| `full-product-vision` | **partial** | Convex backend + client + credit gating/burn + free trial done. Remaining: transaction-history view, Focus View default, return-URL handling, generation-cost tooltip; tests |
| `backend-pocketbase` | **superseded** | Deleted (desktop-sync); Convex-only decision (full-product-vision D4). Archived, not built |

---

## Key files

- `lib/main.dart` — thin launch surface; generator selection via `--dart-define`
- `lib/src/ir/ir.dart` — the algebra (read this first; everything else follows)
- `lib/src/ir/parse.dart` — the two-gate judge
- `lib/src/eval/eval.dart` — `Eval.build`, `Rt`, `Write`
- `lib/src/emit/emit.dart` — the Flutter render target
- `lib/src/ai/generator.dart` — the seam + `Prompt`/`Generated`/`GenerationException`
- `lib/src/ai/system_prompt.dart` — the IR-grammar contract the model obeys
- `lib/src/builder/builder_screen.dart` — orchestrator; owns generation + state
- `lib/src/builder/preview_canvas.dart` — live preview; where motion + empty stage live
- `lib/src/builder/inspector_panel.dart` — right rail; style-token readback
- `lib/src/ai/composition_rules.dart` — Riverpod-vs-BLoC selection playbook (injected into the system prompt)
- `lib/src/builder/properties_panel.dart` — inspector; architecture pattern-swap re-annotation surface (T8)
- `lib/src/emit/project_emitter.dart` — emits a multi-file Flutter project from annotated IR
- `lib/src/builder/project_export.dart` — pure zip builder + web download (credit-gated)

---

## Flutter AI tooling (installed)

| Component | Location | Purpose |
|-----------|----------|---------|
| Dart MCP server | `.mcp.json` → `dart mcp-server` | Hot reload, widget inspector, pub, analysis, formatting, tests |
| Agent skills | `.agents/skills/` (22 skills) | Domain task blueprints (routing, testing, layout, etc.) |
| Flutter rules | `.agents/rules/flutter_rules.md` | Official Flutter team style guide |
| Project rules | `CLAUDE.md` (this file) + `AGENTS.md` | Project conventions + agent compatibility |

For the official Flutter rules, load `.agents/rules/flutter_rules.md` into context when writing Dart/Flutter code outside the kernel algebra.
