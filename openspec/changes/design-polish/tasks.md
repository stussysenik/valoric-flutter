## 1. Preview motion

- [x] 1.1 Add a `_LoadingStage` widget (pulsing accent indicator) to preview_canvas.dart
- [x] 1.2 Wrap the preview stage in an `AnimatedSwitcher` (fade + slight scale, ~250ms) keyed on the rendered document instance, so regenerations crossfade and first-gen/status-only changes do not
- [x] 1.3 Add a widget test: regenerate triggers the crossfade (AnimatedSwitcher present), first generation shows no prior, loading state shows while generating

## 2. Inspector style-token readback

- [x] 2.1 Add a pure `collectStyleTokens(App)` function that walks the node tree and returns the distinct non-default style tokens grouped by category (paint, radius, weight, track, step, family, shadow, border stroke)
- [x] 2.2 Render the token readback in inspector_panel.dart below the status row, hidden when no document exists
- [x] 2.3 Add a unit test asserting the walk reports the expected tokens for the mock landing page and stays in sync with the Style fields emit reads

## 3. Generated type hierarchy

- [x] 3.1 Apply the type-scale convention to mock_generator.dart canned documents (hero step 6/7 bold, section step 3/4 medium tracked, body step 1 regular, label step 0 medium) and the vertical-rhythm gap convention (between-sections / between-groups / within)
- [x] 3.2 Add a test asserting the mock landing page hero uses a large step (>= 6) and sections use between-sections gap

## 4. Builder chrome

- [x] 4.1 Add a compact canonical status indicator to the top bar in builder_screen.dart reflecting GenerationStatus
- [x] 4.2 Refine the top bar wordmark/identity in app_theme.dart / builder_screen.dart
- [x] 4.3 Verify the empty, loading, and error states render honestly across preview + inspector

## 5. Verify

- [x] 5.1 Run `flutter analyze` (0 errors) and `flutter test` (all green including new tests)
- [x] 5.2 Manually confirm: regenerate crossfades, inspector lists tokens, mock apps read as designed
