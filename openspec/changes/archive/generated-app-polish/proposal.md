# Proposal: generated-app-polish

## Why

The kernel, AI seam, and builder are all verified — but the *generated apps* a user
actually sees when a prompt lands are thin, and the headline app has a real content
defect. Two facts surfaced on inspection:

1. **The landing page renders blank feature cards.** It is the *default* app
   (`_select` falls through to `_landingPage`), yet its `feat-t`/`feat-b` text nodes
   have `content: ''` and the document's `edges` list is `[]`. The todos app feeds
   per-row text through edges (`{src:'.txt', dst:'task', …}`); the landing page has no
   such edges, so "Fast / Honest / Yours" and their bodies never appear. No test
   covers it. This is the first thing a user sees, and it is silently empty.

2. **The action algebra is under-exercised.** The mock documents use mostly
   `set`/`toggle`/`append`/`drop`. `incr`, `move`, and `patch` are barely used, so the
   richest interactive patterns a generated app can express aren't represented in the
   library that stands in for LLM output.

This increment fixes the defect and adds one genuinely interactive document — a poll
that live-updates vote counts via `AIncr` — to raise both the quality floor and the
breadth of the generated-app library. Every change is proven by a widget test.

## What changes

- `lib/src/ai/mock_generator.dart`
  - Add two edges to `_landingPage` so feature cards render their title and body
    (mirroring the todos app's `{src:'.title', dst:'feat-t', fn:'id-str', slot:'text'}`
    pattern).
  - Add a `_pollApp` document: fixed int cells per option, `show-int` edges rendering
    the live count, and `Vote` buttons firing `AIncr`. Wire it into `_select` for
    `poll`/`vote`/`voting`.
- `test/emit/generated_theme_test.dart`
  - Test that the landing page feature titles/bodies render.
  - Test that tapping a Vote button increments the shown count.

## Migration

None — additive to the mock generator and tests only.
