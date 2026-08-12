# Design: builder-example-prompts

## Goal

Make the builder demonstrate itself on first open: from the empty state, a user
can tap a concrete example prompt and watch the live preview populate — no typing
required.

## Empty state redesign

The current `_EmptyStage` is a centered icon + two lines of hint text. Redesign
it as:

- The icon + a short lead-in ("Try one, or write your own").
- A horizontal scrolling row of example-prompt chips. Each chip shows a short
  label and carries the full prompt text. Chips use the builder's raised-panel
  styling (paper-mid bg, hairline border, rounded) so they read as tactile, not
  flat links.

### The examples

Six chips, one per document type, each a real prompt that dispatches today:

| Label       | Prompt                                  |
|-------------|-----------------------------------------|
| Landing     | a landing page for a note-taking app    |
| Dashboard   | an analytics dashboard                  |
| Gallery     | a photo gallery                         |
| Tabs        | an app with tabs                        |
| Todos       | a todo list                             |
| Settings    | a settings form                         |

These match the `MockGenerator._select` keywords, so every chip produces a real,
distinct app.

### Interaction

Tapping a chip calls `onTry(prompt)`. `BuilderScreen` handles it by setting the
prompt controller's text and calling `_generate()`, exactly as if the user had
typed it and hit Generate. The preview crossfades into the generated app.

## Why a horizontal scroll

Six chips at ~150px each exceed the empty-state width on mobile/desktop. A
horizontal `ListView` keeps the layout one clean row at any width, and signals
there are more options without a second line of chips crowding the empty state.

## Files

- `preview_canvas.dart` — `_EmptyStage` becomes a `StatelessWidget` taking an
  `onTry` callback; adds the chip row. `PreviewCanvas` gains the `onTry` field.
- `builder_screen.dart` — pass `onTry: _tryExample` to `PreviewCanvas`; add
  `_tryExample` (set text + generate).

## Verification

- Widget test: pump the builder (mock generator), confirm an example chip is
  visible in the empty state, tap it, confirm the prompt text is set and
  generation produces a rendered preview.
- `flutter analyze` 0 errors; `flutter test` all green.
