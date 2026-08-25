## ADDED Requirements

### Requirement: Emitter honors the full Style algebra
The emitter SHALL read and render every non-null field of the `Style` struct. A `Style` field that is set in the IR SHALL produce a visible effect in the rendered output. No `Style` field SHALL be silently ignored.

#### Scenario: Spacing comes from SpaceRank
- **WHEN** an `NStack` has `gap: SpaceRank.between`
- **THEN** the rendered stack has 20px gap between children (48px at `SpaceRank.page`, 32px at `SpaceRank.sections`, 20px at `SpaceRank.between`, 12px at `SpaceRank.groupPad`, 8px at `SpaceRank.within`, 6px at `SpaceRank.inline`, 4px at `SpaceRank.micro`)

#### Scenario: Typography comes from TypeStep and Weight
- **WHEN** an `NText` has `step: Ts5` and `weight: WtBold`
- **THEN** the rendered text uses 30px font size and FontWeight.w700

#### Scenario: Color comes from Paint
- **WHEN** an `NStack` has `bg: PBlue(BlueTone.t2)`
- **THEN** the rendered container has background color #5C7CFF

#### Scenario: Elevation comes from Elev
- **WHEN** an `NStack` has `shadow: Elev.ElMid`
- **THEN** the rendered card has medium elevation (Material 3 elevation level 2)

#### Scenario: Radius comes from Radius
- **WHEN** an `NStack` has `radius: Radius.RaL`
- **THEN** the rendered container has 12px border radius

#### Scenario: Border comes from Stroke
- **WHEN** an `NStack` has `border: Stroke.SkThin`
- **THEN** the rendered container has a 1px border

### Requirement: NStack with surface properties renders as Card
The emitter SHALL render an `NStack` as a Material 3 `Card` when any of `bg`, `radius`, `border`, or `shadow` is non-null. An `NStack` with no surface properties SHALL render as a plain `Column`/`Row`.

#### Scenario: Styled stack renders as Card
- **WHEN** an `NStack` has `bg: PPaper(t0)` and `radius: RaM` and `shadow: ElSoft`
- **THEN** the emitter renders a Material 3 `Card` with white background, 8px radius, and soft elevation

#### Scenario: Unstyled stack renders as Column
- **WHEN** an `NStack` has no `bg`, `radius`, `border`, or `shadow`
- **THEN** the emitter renders a plain `Column` (or `Row` for `Dir.dh`) with gap spacing

### Requirement: NButton renders as Material 3 button variant
The emitter SHALL render `NButton` as `FilledButton` when `bg` is non-null, as `OutlinedButton` when `border` is non-null but `bg` is null, and as `TextButton` when both are null.

#### Scenario: Filled button
- **WHEN** an `NButton` has `bg: PBlue(BlueTone.t2)`
- **THEN** the emitter renders a `FilledButton` with the accent color background and white text

#### Scenario: Outlined button
- **WHEN** an `NButton` has `border: SkThin` and no `bg`
- **THEN** the emitter renders an `OutlinedButton`

#### Scenario: Text button
- **WHEN** an `NButton` has no `bg` and no `border`
- **THEN** the emitter renders a `TextButton`

### Requirement: NText renders with role-appropriate Material 3 text style
The emitter SHALL map `role` to Material 3 text theme roles: `rHead` → headlineMedium, `rSub` → titleMedium, `rBody` → bodyMedium, `rNote` → bodySmall, `rVal` → labelLarge.

#### Scenario: Heading role
- **WHEN** an `NText` has `role: rHead`
- **THEN** the rendered text uses the Material 3 headlineMedium text style (with `step` and `weight` overrides applied)

#### Scenario: Body role (default)
- **WHEN** an `NText` has `role: rNone` or `rBody`
- **THEN** the rendered text uses the Material 3 bodyMedium text style

### Requirement: Design system configuration
The emitter SHALL read the active `DesignSystem` from context and use it for all spacing, typography, and color decisions. Switching the `DesignSystem` SHALL re-render the same IR with a different aesthetic.

#### Scenario: Scandinavian default
- **WHEN** the active design system is `DesignSystem.scandinavian`
- **THEN** the emitter uses white background, ink-black text, blue accent, 8px base spacing

#### Scenario: Dark mode variant
- **WHEN** the active design system is `DesignSystem.darkMode`
- **THEN** the emitter uses dark surface, light text, blue accent, same spacing scale

#### Scenario: Same IR, different design system
- **WHEN** the user switches from `DesignSystem.scandinavian` to `DesignSystem.darkMode`
- **THEN** the same content re-renders with dark background and light text, preserving all structure and spacing

### Requirement: Editorial templates produce beautiful layouts
The system SHALL include at least 2 hand-crafted editorial templates (reading list, product catalog) that use the full `Style` algebra and produce layouts that look like real apps — not wireframes.

#### Scenario: Reading list template
- **WHEN** the user loads the "Reading List" template
- **THEN** the preview shows a header (title + subtitle), a responsive grid of book cards (image, title, author, tag), with proper spacing, typography hierarchy, and card styling

#### Scenario: Product catalog template
- **WHEN** the user loads the "Product Catalog" template
- **THEN** the preview shows a hero section (headline + CTA button), a category bar, a responsive product grid (image, name, price, rating), with proper spacing and styling

#### Scenario: No placeholder content
- **WHEN** any editorial template is loaded
- **THEN** no text node says "Your text here" or "Button"; all content is realistic

### Requirement: Composition engine produces IR from intent
The `DesignKnowledge` class SHALL encode design knowledge as executable code. Calling a composition method SHALL produce a valid `App` (IR) that the emitter renders beautifully.

#### Scenario: composeReadingList produces valid IR
- **WHEN** `DesignKnowledge.composeReadingList(items: [...])` is called
- **THEN** it returns a valid `App` that passes both parser gates and renders as a beautiful reading list

#### Scenario: Composition encodes design reasoning
- **WHEN** reading the `composeReadingList` source
- **THEN** the code comments explain *why* spacing/typography/color choices were made (Scandinavian principles), not just *what* the values are

### Requirement: Exported projects maintain design quality
When a user exports a project (HTML, Dart, or zip), the exported output SHALL maintain the design quality of the preview.

#### Scenario: HTML export matches preview
- **WHEN** the user exports the reading list template as HTML
- **THEN** the exported HTML renders with the same spacing, typography, and color as the preview

#### Scenario: Dart export matches preview
- **WHEN** the user exports as Flutter/Dart code
- **THEN** the generated code uses the same Material 3 widgets and styling as the preview
