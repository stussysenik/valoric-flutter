# Design: composition-engine

## Context

The Valoric kernel is a faithful, verified port — IR → parse → eval → emit is real and tested (270+ tests passing). But the product surface cannot compose anything useful today. Three gaps:

1. **The emitter ignores the design algebra.** The `Style` struct carries 15 fields (bg, fg, pad, radius, border, shadow, align, family, weight, step, track, measure, motion, role, x/y). The `Paint` algebra has 8 variants × 3 tones = 24 colors. `SpaceRank` has 7 steps. `TypeStep` has 11 steps. The emitter defaults almost all of them and renders bare Material widgets — `Text`, `InkWell`, `Container`. The result looks like a wireframe regardless of what the IR encodes.

2. **No design knowledge lives in the system.** Templates are static IR snippets. The mock generator produces generic placeholder content ("Your text here", "Button"). There is no layer that understands *how to compose* — no knowledge of typographic hierarchy, spacing rhythm, color usage, or layout patterns.

3. **The drag builder drops atoms, not composites.** Users drag raw `NText`, `NButton`, `NStack` — the 9 node kinds. No Card, no Section Header, no List Item, no Badge. Building anything requires composing atoms by hand, which is exactly the boilerplate the kernel was meant to eliminate.

This design closes all three gaps with one architecture: **a composition engine that owns design knowledge as code, an emitter that renders that knowledge beautifully through Material 3, and a library of hand-crafted editorial templates that prove the system works.**

## Design Philosophy

### Scandinavian × Dieter Rams

The system encodes the design principles of the Scandinavian movement and Dieter Rams' 10 principles as executable rules:

| Principle | Encoding |
|-----------|----------|
| As little design as possible | Every pixel earns its place. No decoration without function. |
| Honest | A card looks like a card. A button looks like a button. No fake materials. |
| Thorough down to the last detail | Spacing is mathematically consistent. Typography follows a deliberate scale. |
| Long-lasting | No trends. The design looks as good in 10 years as today. |
| Scandinavian restraint | Generous whitespace. Cool, muted palette. Function dictates form. |
| Lagom ("just the right amount") | One accent color. One type scale. One spacing system. |

### The IR/emitter split

The IR carries **design intent** (this is a card, this is a heading, this is a primary action). The **design system** decides how to render intent (this card has 8px radius, 1px border, shadow at 4dp). This split means:
- The kernel stays a pure, closed algebra (9 atoms, exhaustive switches)
- The emitter stays generic (it renders whatever IR it's given)
- Design knowledge lives in the **composition layer** between them

### Material 3, configured not replaced

Flutter's Material 3 is already Scandinavian-minimalist when configured correctly. Cross-platform, Skia/Impeller-accelerated, accessible, animated. The system configures Material 3 once with the design language — it does not build custom widgets for everything. This is the Scandinavian principle applied to engineering: use what exists, configure it beautifully, don't reinvent.

## Goals / Non-Goals

**Goals:**
- A user opens Valoric and sees beautiful editorial layouts — not wireframes
- The emitter renders the full `Style` algebra: spacing, color, typography, elevation, radius
- Hand-crafted templates prove the system can produce Pentagram-quality output
- A composition engine encodes design knowledge as code (the moat)
- Design system variants let users choose aesthetics without changing content
- Everything exports to real Flutter code that compiles and runs everywhere

**Non-Goals:**
- Real-time collaboration (post-revenue)
- Plugin/extension system (post-revenue)
- Visual drag-and-drop styling (the composition engine encodes styling, not a WYSIWYG editor)
- Pixel-perfect Figma import (the IR is the canonical representation, not Figma)
- Custom rendering engine (Material 3 is the engine; we configure it)

## Architecture

### Layer model

```
User intent (prompt / drag / template pick)
        │
        ▼
┌─────────────────────────────────┐
│   Composition Engine            │  ← owns design knowledge as code
│   DesignKnowledge.composeX()    │  ← produces IR from intent
│   - composeReadingList()        │
│   - composeProductCatalog()     │
│   - composeDashboard()          │
│   - composeHeroSection()        │
└──────────────┬──────────────────┘
               │ produces IR
               ▼
┌─────────────────────────────────┐
│   IR Kernel (closed algebra)    │  ← 9 atoms, exhaustive, verified
│   App, Cell, Edge, Node         │
└──────────────┬──────────────────┘
               │ parsed IR
               ▼
┌─────────────────────────────────┐
│   Emitter (Material 3 target)   │  ← renders IR beautifully
│   NStack → Card                 │
│   NText → styled Text           │
│   NButton → FilledButton        │
│   NInput → TextField            │
└──────────────┬──────────────────┘
               │ Flutter widgets
               ▼
┌─────────────────────────────────┐
│   Skia / Impeller               │  ← cross-platform rendering
│   iOS, Android, Web, Desktop    │
└─────────────────────────────────┘
```

### The composition engine

```dart
/// Owns design knowledge as code. Each method encodes a composition pattern
/// — what nodes to create, how to style them, what spacing/typography/color
/// to apply — and returns a valid IR [App] the emitter renders beautifully.
class DesignKnowledge {
  /// An editorial reading list: header, grid of cards (image + title +
  /// author + tag), tap opens detail. Encodes Scandinavian principles:
  /// generous whitespace, one accent color, clear type hierarchy.
  App composeReadingList({required List<Content> items, ...});

  /// A product catalog: hero section, filter bar, responsive card grid,
  /// detail navigation.
  App composeProductCatalog({required List<Product> items, ...});

  /// A dashboard: sidebar nav, stats row, data table, chart area.
  App composeDashboard({required List<Metric> metrics, ...});
}
```

### The emitter's design system

A single `DesignSystem` configures Material 3:

```dart
class DesignSystem {
  final Paint background;      // PPaper default
  final Paint foreground;      // PInk default
  final Paint accent;          // PBlue default
  final SpaceRank pagePadding; // SpaceRank.page
  final TypeStep bodySize;     // TypeStep.Ts1
  final TypeStep headerSize;   // TypeStep.Ts5
  final Radius cardRadius;     // Radius.RaM
  final Elev cardElevation;    // Elev.ElSoft

  /// The default: Scandinavian minimalism
  static const scandinavian = DesignSystem(
    background: PPaper(PaperTone.t0),
    foreground: PInk(InkTone.t2),
    accent: PBlue(BlueTone.t2),
    pagePadding: SpaceRank.page,
    bodySize: TypeStep.Ts1,
    headerSize: TypeStep.Ts5,
    cardRadius: Radius.RaM,
    cardElevation: Elev.ElSoft,
  );
}
```

### Rendering rules

The emitter maps IR + DesignSystem to widgets:

| NodeKind | Condition | Renders as |
|----------|-----------|------------|
| `NStack` | `bg != null` or `radius != null` | `Card` with elevation |
| `NStack` | no style | `Column`/`Row` with gap spacing |
| `NText` | `role: rHead` | Material 3 `headlineMedium` |
| `NText` | `role: rSub` | Material 3 `titleMedium` |
| `NText` | default | Material 3 `bodyMedium` |
| `NButton` | `bg != null` | `FilledButton` |
| `NButton` | `bg == null` | `TextButton` |
| `NInput` | always | `TextField` with `OutlineInputBorder` |
| `NGrid` | always | Responsive `Wrap` with gap |
| `NEach` | always | Repeated children (works today) |
| `NScreen` | always | Animated page transition (works today) |
| `NIf` | always | Conditional render (works today) |

### Spacing and typography

Every spacing value in the emitter comes from `SpaceRank` via the DesignSystem. Every font size comes from `TypeStep`. The emitter never hardcodes a pixel value:

```dart
double _gap(SpaceRank g) => switch (g) {
  SpaceRank.micro => 4.0,
  SpaceRank.inline => 6.0,
  SpaceRank.within => 8.0,
  SpaceRank.groupPad => 12.0,
  SpaceRank.between => 20.0,
  SpaceRank.sections => 32.0,
  SpaceRank.page => 48.0,
};
```

## Decisions

### D1 — One opinionated default, variants as configuration

The default design system is Scandinavian minimalism. It is not a toggle the user sees on first load — it's the aesthetic. A design system selector (second variant, dark mode, warm editorial) re-renders the same IR with a different `DesignSystem` config. The IR never changes; only the rendering config does.

**Rationale:** "As little design as possible" applies to the product surface too. One beautiful default beats four mediocre options. Variants are added as `DesignSystem` constants, not new widget sets.

**Alternative considered:** A design system builder (user picks colors, fonts, spacing). Rejected — that's a different product (Figma). Valoric encodes design knowledge; the user benefits from that knowledge without configuring it.

### D2 — Material 3 is the rendering engine

The emitter maps IR to Material 3 widgets (`Card`, `FilledButton`, `TextField`, `Text` with Material 3 text themes). No custom widget library. Material 3 is configured once with the design language via `ThemeData`.

**Rationale:** Material 3 is cross-platform, Skia/Impeller-accelerated, accessible (screen readers, contrast, focus indicators), animated (page transitions, ripple effects), and familiar (iOS/Android users recognize it). Building a custom widget library would take months and miss all of this for free.

**Alternative considered:** Custom `ValoricCard`, `ValoricButton`, etc. — rejected. Would need to reimplement accessibility, animation, platform adaptation, and theming that Material 3 already provides.

### D3 — The composition engine is the long-term moat

Design knowledge lives as executable code in `DesignKnowledge`, not as static template files. Each composition method encodes *why* decisions are made (spacing hierarchy, color usage, typographic rhythm), not just *what* the output is.

**Rationale:** Templates are additive (each new template is a file). Knowledge is multiplicative (each new composition teaches the system about patterns that apply everywhere). The composition engine compounds. And it's defensible — anyone can copy templates; copying encoded design judgment requires copying the entire philosophy.

**Alternative considered:** A template library only. Rejected — templates are dead knowledge, can't adapt to content, can't be mixed and matched programmatically.

### D4 — Templates teach, then get absorbed into the engine

The first 4-6 editorial templates are hand-crafted as IR with real content and real styling. As patterns emerge ("every template has a card-like stack"), those patterns get encoded into `DesignKnowledge`. The templates become the training data for the composition engine.

**Rationale:** You can't automate what you haven't first done manually. Hand-crafted templates reveal what the IR needs to express and what the emitter needs to render. They're the spec for the composition engine.

### D5 — No new node kinds for composites

Cards, sections, and list items are composed from existing atoms (`NStack` + `NText` + `NButton`). No `NCard`, `NSection`, or `NHeader` node kinds. The IR stays at 9 atoms; composites are a composition-layer concept.

**Rationale:** The closed algebra is the kernel's correctness guarantee. Adding node kinds for rendering convenience weakens that guarantee for no benefit. A "Card" is a stack with specific styling — that's a rendering concern, not a kernel concern. The composition engine produces card-like IR; the emitter renders it as a card. The kernel never needs to know.

## Risks / Trade-offs

- **Material 3 look-and-feel is "Google-y".** → Mitigation: a well-configured Material 3 theme with the right palette, typography, and spacing is indistinguishable from premium Scandinavian design. The devil is in the details the emitter currently ignores.
- **One design system feels limiting to power users.** → Mitigation: variants are just `DesignSystem` configs. Adding a dark mode or warm palette is a 10-line constant, not a rewrite. But the default is opinionated — that's the point.
- **The composition engine is harder to build than templates.** → Mitigation: start with one composition (`composeReadingList`), prove it works, expand. The weekend delivers the foundation + first composition, not the full library.
- **The drag builder still drops atoms, not composites.** → Mitigation: the drag builder's palette can offer "Card" as a convenience that emits a pre-styled `NStack`. The user sees "Card"; the IR sees a stack. Phase 3 work.

## Migration Plan

1. **Emitter first** — configure Material 3 Scandinavian theme, map all `NodeKind` cases to proper Material 3 widgets, honor the full `Style` algebra. Every existing template and generated app instantly looks better with one file changed.
2. **Hand-craft 2 editorial templates** — a reading list and a product catalog, with real content and real styling. These prove the emitter works and teach us what good IR looks like.
3. **Add a design system variant** — dark mode or a warm editorial palette. Proves the architecture: same IR, different `DesignSystem` config.
4. **Scaffold the composition engine** — `DesignKnowledge` class with `composeReadingList()`. Absorb the patterns from the hand-crafted templates.
5. **Integrate, test, demo** — a 30-second screen recording that sells the vision.

**Rollback:** The emitter changes are isolated to `lib/src/emit/emit.dart` and `lib/src/builder/app_theme.dart`. If the new emitter breaks, revert those two files. The kernel, parser, evaluator, and generator are untouched.

## Open Questions

- **How many design system variants at launch?** — Scandinavian default + dark mode is enough for the demo. A warm editorial palette is a nice-to-have.
- **Should the drag builder palette offer composite shortcuts in Phase 1?** — No. Phase 1 is emitter + templates. The drag builder gets composite shortcuts when the composition engine exists to produce the IR.
- **Real content source for templates?** — Hard-coded seed data in the template definitions. A content API is post-revenue.
