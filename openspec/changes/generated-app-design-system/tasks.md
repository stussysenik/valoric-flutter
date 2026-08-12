## 1. Generated-app theme

- [x] 1.1 Add a `GeneratedAppTheme` light `ThemeData` seeded from the paint palette's
      `blue-deep` (0xFF2563EB) via `ColorScheme.fromSeed`, and wrap `ValoricApp`'s
      `Scaffold` in it.
- [x] 1.2 Soften the `img` placeholder to a paper-tone box with centered alt text.

## 2. Refined controls

- [x] 2.1 Make `_Input` map the node's `border` (hair/thin/thick) to the
      `OutlineInputBorder` width/color and `radius` to its `borderRadius`; borderless
      inputs fall back to a subtle underline.
- [x] 2.2 Make `_button` render a filled variant (bg fill + white text) when `bg` is set,
      else a ghost variant (transparent + declared border + fg text).

## 3. Verify

- [x] 3.1 Add a widget test: the generated app mounts inside a `Theme` whose
      `colorScheme.primary` equals the blue-deep seed; a filled button and a ghost button
      both render.
- [x] 3.2 Run `flutter analyze` (0 errors) and `flutter test` (all green).
