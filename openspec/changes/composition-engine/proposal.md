# Proposal: composition-engine

## Why

The Valoric kernel is real and verified — IR → parse → eval → emit works, 270+ tests pass. But the product surface cannot compose anything useful. The emitter ignores the design algebra (renders bare Material widgets), templates are static placeholder IR, and there is no layer that understands *how to compose*. A user opens Valoric and sees wireframes.

This change builds the architecture that compounds: a composition engine that owns design knowledge as code, an emitter that renders that knowledge beautifully through Material 3, and hand-crafted editorial templates that prove the system works. The bet: "Describe what you want, and our design knowledge composes it beautifully — guaranteed to work, exportable everywhere."

## What Changes

- **Emitter refactored to honor the full Style algebra.** Every `Style` field (bg, fg, pad, radius, border, shadow, step, weight, family, track, align, role) is read and rendered. `SpaceRank` drives all spacing. `TypeStep` drives all font sizes. `Paint` drives all colors. No hardcoded pixel values in the emitter.
- **Material 3 configured as the rendering engine.** `GeneratedAppTheme` becomes a proper Scandinavian-minimalist theme: white backgrounds, ink-black text, one blue accent, muted surfaces. `Card`, `FilledButton`, `TextButton`, `TextField` with `OutlineInputBorder` — not bare `Container` + `InkWell`.
- **Design system as configuration.** A `DesignSystem` class encapsulates the design language (palette, spacing, typography, radius, elevation). The default is Scandinavian minimalism. Variants (dark mode, warm editorial) are `DesignSystem` constants that re-render the same IR differently.
- **Hand-crafted editorial templates.** 2 templates (reading list + product catalog) with real content, real styling, real spacing hierarchy. These prove the emitter works and become the training data for the composition engine.
- **Composition engine scaffold.** `DesignKnowledge` class with one composition method (`composeReadingList`) that encodes design knowledge as executable code. The moat begins.

## Capabilities

### New Capabilities
- `emitter-design-system`: The emitter reads and renders the full `Style` algebra through Material 3, configured by a `DesignSystem`.
- `design-system-variants`: The same IR renders differently based on the selected `DesignSystem` configuration (Scandinavian default, dark mode, warm editorial).
- `editorial-templates`: Hand-crafted IR templates with real content and real styling that produce beautiful editorial layouts.
- `composition-engine`: Design knowledge as executable code — `DesignKnowledge.composeX()` methods that produce IR from high-level intent.

### Modified Capabilities
- `emitter-rendering`: The existing emitter (`emit.dart`) is refactored from bare Material widgets to properly configured Material 3 widgets that honor the full style algebra. The walk over 9 `NodeKind` cases stays exhaustive; only the rendering per case changes.
- `generated-app-theme`: `GeneratedAppTheme` is reconfigured from default Material blue to the Scandinavian palette.

## Impact

- **Affected code:**
  - `lib/src/emit/emit.dart` — the primary change. Every `_nodeRaw` case refactored to honor `Style` fields and render proper Material 3 widgets.
  - `lib/src/builder/app_theme.dart` — `GeneratedAppTheme` reconfigured with Scandinavian palette; new `DesignSystem` class.
  - `lib/src/builder/templates.dart` — 2 hand-crafted editorial templates added (reading list, product catalog).
  - `lib/src/ai/composition_engine.dart` — new file. `DesignKnowledge` class with `composeReadingList()`.
  - `lib/src/ai/composition_rules.dart` — the existing Riverpod/BLoC selector becomes a thin case of the composition engine.
- **New dependencies:** None. Material 3 is part of Flutter. No new packages.
- **No kernel changes.** The IR, parser, and evaluator are untouched. The closed algebra stays closed.
- **No generator changes.** The mock generator is untouched. Better output comes from better templates + the composition engine, not from changing the generator.
- **Design impact:** Every existing template, every generated app, every exported project instantly looks better. The emitter is the single leverage point.
- **Revenue impact:** Beautiful output is what converts trial users to paying customers. The fission-ai credits system (already built) monetizes generation; beautiful generation is what makes people want to generate.
