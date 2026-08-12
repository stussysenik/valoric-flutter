## Context

The generated app is the product surface — the thing the user came to see. Right now
`ValoricApp` (emit.dart) folds the IR into a `Scaffold` with no theme wrapper, so every
Material widget inside falls back to the default light theme (default blue primary,
default `OutlineInputBorder`, default ripple). The result looks like a wireframe, not a
designed app. The mock documents already use the style algebra well (paints, radius,
shadow, border); the data is good, the *rendering* is not.

This increment is purely the emit target's read surface. Kernel, IR, parser, eval,
mock documents, and the builder chrome are all untouched.

## Goals / Non-Goals

**Goals:**
- Every generated app renders inside a cohesive light theme seeded from the existing
  paint palette, so all Material surfaces inherit one palette.
- Inputs honor the node's `border` (hair/thin/thick) and `radius` style instead of a
  hardcoded default border.
- Buttons render as intentional filled / ghost variants driven by the style algebra.
- A test proves the generated app mounts inside the seeded theme.

**Non-Goals:**
- No IR / grammar / kernel changes. No new dependencies.
- Not a rewrite of the paint→color tables (those work); this layers a theme + control
  refinements on top.

## Decisions

**Theme seeded from the existing blue paint via `ColorScheme.fromSeed`.** The paint
palette already defines `blue-deep` (0xFF2563EB). Seeding a light `ColorScheme` from it
gives a coherent palette (primary, surface, error, on-*) for free, and `ColorScheme.fromSeed`
is the boring, built-in tool — no hand-tuned token map. The generated app is light by
convention (the mock docs use `paper-*` / `ink-*` paints, which are light surfaces /
dark text), so a light theme is the correct default.

**A dedicated `GeneratedAppTheme` in `emit.dart`.** A small `ThemeData` builder that seeds
from the paint palette and wraps the `Scaffold`. Keeps the theme co-located with the
render logic it serves, and trivially testable (a test can assert the resolved primary).

**Inputs map `border` + `radius` to the `InputDecoration`.** A node with
`border: {w:"hair"}` + `radius:"m"` gets an `OutlineInputBorder` whose width/color and
`borderRadius` track the style. A node with no border gets a subtle `UnderlineInputBorder`
so it never looks like a bare default `OutlineInputBorder`. The `pad` style still drives
content padding.

**Buttons distinguish filled vs. ghost from the style algebra.** A button with a `bg`
paint is *filled* (bg fill + white text, no border). A button without `bg` is *ghost*
(transparent + border if declared + fg text). Both keep the `InkWell` feedback; the
variant is purely a function of the node's style, so the LLM controls it by styling the
node — no new IR.

**Images get a softer placeholder.** The flat gray box becomes a subtle paper-tone
placeholder with the alt text, so unloaded images read as intentional, not broken.

## Risks / Trade-offs

- **[Seed color drift] →** seeding from `blue-deep` ties the theme to a paint that already
  exists in the palette, so it can't drift from the mock documents' accent usage.
- **[Inputs losing focus-state legibility] →** the seeded `ColorScheme` drives the focus
  ring; `fromSeed` guarantees contrast. Verifiable in a test.
- **[Theme wrapper changes default text color] →** the light scheme's `onSurface` is dark,
  matching the `ink-*` paints the mock docs already use for `fg`. No clash.

## Migration Plan

Purely additive to the emit target. Ships as one commit; rollback is the prior commit.
Existing render behavior for surfaces (bg/radius/shadow/border) is unchanged — this only
adds the theme wrapper and refines controls.

## Open Questions

- Should the theme be user-toggleable (light/dark)? (Leaving single-light for this
  increment; the mock docs are light by convention. Toggle is a future increment.)
