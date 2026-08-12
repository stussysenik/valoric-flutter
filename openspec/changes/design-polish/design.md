## Context

The builder is structurally complete (`builder_screen.dart`, `preview_canvas.dart`,
`prompt_panel.dart`, `inspector_panel.dart`, `app_theme.dart`) and wired to the generator
seam. But several capabilities exist only as comments or not at all:

- **preview_canvas.dart** — the crossfade on regenerate is described in the file header but
  `_buildStage()` returns `ValoricApp(app: parsed!.app)` directly; there is no animation and
  no distinct loading state (the spinner lives only on the Generate button in the prompt panel).
- **inspector_panel.dart** — the header promises "a legend of the closed style tokens," but the
  rail only shows raw IR JSON + parse status. It does not surface which style tokens the current
  document actually uses.
- **mock_generator.dart** — canned documents use individual tokens but no consistent type-scale
  or vertical rhythm, so a generated landing page reads as a pile of nodes, not one designed thing.
- **app_theme.dart / builder_screen.dart** — the dark theme and top bar exist; the refinements
  are polish (status readback in the chrome, stronger wordmark, deliberate generation states).

The kernel (`parse`/`eval`/`emit`) is untouched by this change. All motion is pure
Flutter animation — no new dependencies.

## Goals / Non-Goals

**Goals:**
- A regenerate crossfades (fade + slight scale) between the previous and new app, with a
  purposeful loading state in the preview itself.
- The inspector reads back the style tokens present in the current document.
- Mock documents gain an opinionated type-scale + vertical rhythm convention.
- Builder chrome refinements (status in the top bar, refined wordmark, honest generation states).

**Non-Goals:**
- No change to the IR grammar, parser, eval, or emit. The kernel is load-bearing and done.
- No new dependencies. No third-party animation package.
- Not a full visual redesign — the existing dark theme and layout are sound; this is the
  refinement pass that makes them feel considered.

## Decisions

**Crossfade via `AnimatedSwitcher` in the preview.** `PreviewCanvas` is currently a
`StatelessWidget` that returns the new `ValoricApp` the instant `parsed` changes. Replacing
the stage with an `AnimatedSwitcher` (fade + slight scale, ~250ms) keyed on the document gives
a soft transition for free and keeps the widget stateless — the parent still owns `_parsed`.
A dedicated `_LoadingStage` (pulsing accent node) renders while `status == generating` and
`parsed` is unchanged. Rationale: `AnimatedSwitcher` is the boring, built-in tool; a custom
`AnimationController` would be more code for no visible gain.

**Style-token readback by walking the parsed `App`, not re-parsing the JSON.** The inspector
receives the same `PApp` the preview renders. A pure `collectStyleTokens(App)` walk over the
node tree gathers the distinct tokens (paints, radius, weight, track, step, family, shadow,
border stroke) into a small ordered set, grouped by category. Rationale: the parsed tree is
the source of truth the kernel already validated; walking it avoids a second JSON parse and
can only ever report tokens that actually passed the gates.

**Type hierarchy as a convention in the mock documents, not a new IR feature.** The IR has no
"heading level" — hierarchy is expressed via `step` (type scale), `weight`, `track`, and `gap`.
The mock generator's canned documents will apply a consistent mapping: hero = step 6/7 + bold,
section heading = step 3/4 + medium + tracked, body = step 1 + regular, label = step 0 +
medium. This makes generated apps read as designed without touching the kernel, and models a
convention the system prompt can later teach.

**Status surfaced in the top bar, not only the prompt header.** The `_StatusPill` currently
lives in the prompt panel header. The top bar is the persistent chrome — moving a compact
status indicator there means the user sees generation state from anywhere in the layout. The
pill stays in the prompt panel too (context near the Generate button), but the top bar gets
the canonical read.

## Risks / Trade-offs

- **[AnimatedSwitcher recreated on every status change] →** keying on the `PApp` instance, not
  status, so the crossfade only fires when the document actually changes, not on every setState.
- **[Token walk duplicates emit's token knowledge] →** `collectStyleTokens` reads the same
  `Style` fields emit reads; it must stay in sync with `Style`. Mitigation: a unit test asserts
  the walk agrees with emit for the mock documents.
- **[Crossfade could feel slow on rapid re-generations] →** ~250ms is short; if it drags, reduce
  to ~180ms. Measurable, not a guess.

## Migration Plan

No data, API, or schema changes — purely additive UI. Ships as one commit; rollback is the
prior commit. The crossfade and token readback are inert until a document exists, so existing
behavior (empty → first generation) is unchanged.

## Open Questions

- Should the token readback list *all* tokens present, or only the non-default ones that shape
  the design? (Leaning: non-default only — the interesting signal is what was deliberately chosen.)
