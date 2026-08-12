# Proposal: builder-example-prompts

## Why

The builder is polished and complete, but its first-run experience is a passive
hint — "Describe an app and hit Generate." A user opening Valoric for the first
time sees no evidence of what it can produce, and no low-friction way to try it.
Every v0-style prompt surface leads with example prompts: clickable suggestions
that fill the prompt and run a generation, so the product demonstrates itself on
first open.

Right now the six document types the library ships (landing, dashboard, gallery,
tabbed, todos, settings) are discoverable only by reading source. Example prompts
surface them as the product's opening move.

## What changes

Add an example-prompts strip to the preview empty state. Each chip is a concrete
prompt (mapped to a real document type); clicking one fills the prompt rail and
triggers a generation, so the live preview populates immediately. The prompt rail
gets a matching hint that makes the action obvious.

## Affected files

- `lib/src/builder/preview_canvas.dart` — the `_EmptyStage` gains a row of
  example-prompt chips wired to a new `onTry` callback.
- `lib/src/builder/builder_screen.dart` — pass an `onTry` handler that sets the
  prompt text and calls `_generate`.
- `test/builder/builder_screen_test.dart` — a test: from the empty state,
  tapping an example prompt fills the prompt and starts a generation.
