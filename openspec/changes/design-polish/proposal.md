## Why

The Valoric builder works end-to-end — a prompt becomes a live, interactive Flutter
app through the kernel — but the product surface has not yet been held to the bar the
user set: "build it till ivan zhao from notion would be happy." Right now the generated
apps render the closed Style algebra (depth, stroke, radius, letter-spacing) but they
snap in instantly, the builder chrome is utilitarian, and the result reads as a demo, not
a shipped tool. This increment is the design pass that closes that gap: motion, hierarchy,
and the small refinements that make the surface feel considered rather than assembled.

## What Changes

- **Motion on regenerate**: the live preview crossfades (fade + slight scale) between the
  previous and newly-generated app instead of an instant swap. Generation gets a purposeful
  loading state, not a frozen button.
- **Builder chrome refinement**: the top bar, status pill, and panels gain tighter spacing,
  a stronger wordmark/identity, and deliberate empty/loading/error states that match the
  generated apps' own honesty.
- **Type & spacing hierarchy**: the generated apps get a more opinionated type scale usage
  (display/heading/body/tracked labels) and consistent vertical rhythm so a generated
  landing page reads as one designed thing, not a pile of nodes.
- **Inspector as teaching surface**: the right rail surfaces the style tokens actually used
  in the current document, so the builder educates the user about the design system.

## Capabilities

### New Capabilities
- `preview-motion`: crossfade + loading transition when a generated app replaces the previous one.
- `builder-chrome`: refined top-bar identity, status states, and panel spacing.
- `generated-type-hierarchy`: opinionated type-scale + rhythm conventions baked into mock documents.
- `inspector-style-readback`: inspector lists the style tokens present in the current document.

### Modified Capabilities
- (none — no existing spec-level requirements change)

## Impact

- `lib/src/builder/preview_canvas.dart` — add animated crossfade + loading state.
- `lib/src/builder/builder_screen.dart`, `prompt_panel.dart`, `inspector_panel.dart`,
  `app_theme.dart` — chrome + state refinements.
- `lib/src/ai/mock_generator.dart` — type-scale/rhythm conventions in canned documents.
- No new dependencies; no API or parser changes; the kernel is untouched.
