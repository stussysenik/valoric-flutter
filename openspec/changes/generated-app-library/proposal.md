# Proposal: generated-app-library

## Why

The generated app is the product surface — it is what the user sees and operates
after a prompt. Right now `MockGenerator` ships only three simple document types
(a landing page, a todos app, a settings form), and the IR's `grid`, `img`, and
`screen` node kinds go almost entirely unexercised. That means:

- The builder preview can only ever show three shapes, so it reads as a demo, not
  a product that turns *any* prompt into a distinct app.
- Three of the nine node kinds (`NGrid`, `NImg`, `NScreen`) are effectively
  untested through the real parse→eval→emit path a Cerebras document would take.
- `screen` in particular is the only navigation primitive — without it, no
  generated app can have more than one view.

A richer canned library proves the kernel handles the full node vocabulary and
gives the builder a surface worth showing. The Cerebras path feeds the exact same
gates, so every document that passes here is a document the real LLM could emit.

## What changes

Add new deterministic document types to `lib/src/ai/mock_generator.dart` that
exercise the underused node kinds, wired to prompt keywords:

- A **dashboard** (`grid`-driven): a metrics overview laid out as a responsive
  card grid (`NGrid` with `Cols.c3`), a chart placeholder (`NImg`), and stat
  cards. Exercises `grid` + `img` + `text` + `stack`.
- A **tabbed app** (`screen`-driven): a multi-view app where a `screen` router
  switches between Home / Stats / Profile views via `set` actions. Exercises
  `screen` + `set` + the full gate that binds a router's `at` cell to its screen
  child ids.
- A **gallery** (`img`-heavy): a masonry-style grid of image cards, each with a
  caption. Exercises `img` at scale inside `grid`.

Each new document is built with the existing `_n`/`_pos`/`_doc` helpers, so
child positions come from `Ir.spread` and can't drift from the grammar.

## Affected files

- `lib/src/ai/mock_generator.dart` — new documents + keyword dispatch.
- `test/ai/mock_generator_test.dart` — extend the parse loop to cover the new
  prompts.
- `test/emit/generated_theme_test.dart` — add a render assertion for the
  `screen` router (switching views), the only node kind with interactive behavior
  beyond what the existing tests cover.
