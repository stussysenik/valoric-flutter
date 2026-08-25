## 1. Emitter: Design system configuration

- [ ] 1.1 Create `DesignSystem` class in `lib/src/builder/app_theme.dart` with fields: background, foreground, accent, pagePadding, bodySize, headerSize, cardRadius, cardElevation
- [ ] 1.2 Add `DesignSystem.scandinavian` constant — white/ink/blue default
- [ ] 1.3 Add `DesignSystem.darkMode` constant — dark surface/light text/blue accent
- [ ] 1.4 Add `DesignSystem.warmEditorial` constant — warm paper/ink/amber accent
- [ ] 1.5 Reconfigure `GeneratedAppTheme` to use the Scandinavian palette (background, foreground, accent from `DesignSystem.scandinavian`)
- [ ] 1.6 Add `DesignModeScope` provider so the emitter reads the active `DesignSystem` from context

## 2. Emitter: NStack → Card

- [ ] 2.1 When `NStack` has `bg != null` or `radius != null` or `border != null` or `shadow != null`, render as `Card` with elevation instead of bare `Container`
- [ ] 2.2 Map `SpaceRank` to Material 3 spacing values (4/6/8/12/20/32/48)
- [ ] 2.3 Map `Radius` to `BorderRadius` (RaS=4, RaM=8, RaL=12, RaFull=999)
- [ ] 2.4 Map `Elev` to `Card` elevation (ElSoft=1, ElMid=2, ElDeep=4, ElHard=8)
- [ ] 2.5 Map `Stroke` to `BorderSide` (SkHair=0.5, SkThin=1, SkThick=2)
- [ ] 2.6 Honor `pad` (`Measure`) for internal padding

## 3. Emitter: NText → styled Text

- [ ] 3.1 Map `TypeStep` to font sizes (TsM2=10, TsM1=12, Ts0=14, Ts1=16, Ts2=18, Ts3=20, Ts4=24, Ts5=30, Ts6=36, Ts7=48, TsMono=13)
- [ ] 3.2 Map `Weight` to `FontWeight` (WtThin=100, WtLight=300, WtRegular=400, WtMedium=500, WtBold=700, WtHeavy=900)
- [ ] 3.3 Map `Family` to font family (FmSans=null/default, FmSerif='serif', FmMono='monospace')
- [ ] 3.4 Map `Track` to letter spacing (TrTight=-0.5, TrSnug=-0.2, TrNormal=0, TrLoose=0.5)
- [ ] 3.5 Map `Align` to `TextAlign` (AlStart, AlCenter, AlEnd)
- [ ] 3.6 Map `role` to Material 3 text theme roles (rHead→headlineMedium, rSub→titleMedium, rBody→bodyMedium, rNote→bodySmall, rVal→labelLarge)
- [ ] 3.7 Honor `fg` (`Paint`) for text color

## 4. Emitter: NButton → Material 3 buttons

- [ ] 4.1 When `bg != null`, render as `FilledButton` (primary action)
- [ ] 4.2 When `bg == null` and `border != null`, render as `OutlinedButton` (secondary action)
- [ ] 4.3 When `bg == null` and `border == null`, render as `TextButton` (tertiary action)
- [ ] 4.4 Honor `radius` for button border radius
- [ ] 4.5 Honor `fg` for button text/icon color
- [ ] 4.6 Honor `pad` for button padding
- [ ] 4.7 Honor `weight` and `step` for button text style

## 5. Emitter: NInput → Material 3 TextField

- [ ] 5.1 Render as `TextField` with `OutlineInputBorder` (not underline)
- [ ] 5.2 Honor `radius` for input border radius
- [ ] 5.3 Honor `border` for input border color/width
- [ ] 5.4 Honor `fg` for input text color
- [ ] 5.5 Honor `pad` for input padding

## 6. Emitter: NGrid → responsive card grid

- [ ] 6.1 Honor `SpaceRank` for gap between grid items
- [ ] 6.2 Honor `Cols` for column count (already works)
- [ ] 6.3 Ensure grid items stretch to fill width evenly

## 7. Emitter: NImg → real images

- [ ] 7.1 When `src` is a network URL (starts with http), render as `Image.network` with `BoxFit.cover`
- [ ] 7.2 When `src` is empty or not a URL, render the existing placeholder (keep current behavior)
- [ ] 7.3 Honor `radius` for image border radius
- [ ] 7.4 Honor `border` for image border

## 8. Editorial templates

- [ ] 8.1 Hand-craft a "Reading List" template in `templates.dart`: header with title + subtitle, grid of book cards (image, title, author, tag/badge), real seed data (6 books with real titles/authors)
- [ ] 8.2 Hand-craft a "Product Catalog" template: hero section with headline + CTA, filter/category bar, responsive product grid (image, name, price, rating), real seed data (8 products)
- [ ] 8.3 Each template uses the full `Style` algebra: `SpaceRank` for spacing, `TypeStep` for typography, `Paint` for color, `Radius` for cards, `Elev` for shadows
- [ ] 8.4 Each template has real content — no "Your text here" or "Button" placeholders

## 9. Composition engine scaffold

- [ ] 9.1 Create `lib/src/ai/composition_engine.dart` with `DesignKnowledge` class
- [ ] 9.2 Implement `composeReadingList()` — produces the same IR as the reading list template, but from code. Encodes: header (Ts5 + WtBold), subtitle (Ts1 + rSub), card grid (NGrid c3, SpaceRank.between), per-card styling (bg, radius, border, shadow, padding), per-card content layout (image + title + author + tag)
- [ ] 9.3 The composition encodes *why*: "cards use SpaceRank.within for internal padding and SpaceRank.between for grid gap" — as code comments that are the design knowledge
- [ ] 9.4 Wire the composition engine into the mock generator as an optional path (when prompt matches a known composition, use `DesignKnowledge` instead of the generic generator)

## 10. Integration + demo

- [ ] 10.1 `flutter analyze` — 0 errors
- [ ] 10.2 `flutter test` — all existing tests still green (emitter changes must not break the 270+ tests)
- [ ] 10.3 Manual verification: load each template, confirm it renders beautifully (cards, spacing, typography, color)
- [ ] 10.4 Manual verification: switch design system variant, confirm same content re-renders differently
- [ ] 10.5 Manual verification: tap buttons, navigate screens, confirm interactions still work
- [ ] 10.6 Record a 30-second demo: open Valoric → pick "Reading List" → beautiful editorial layout appears → tap card → detail screen → switch design system → re-renders → export → done
