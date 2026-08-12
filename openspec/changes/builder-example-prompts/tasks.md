## 1. Empty state

- [ ] 1.1 Redesign `_EmptyStage` in `preview_canvas.dart` to show a horizontal
      scrolling row of six example-prompt chips (Landing/Dashboard/Gallery/Tabs/
      Todos/Settings), each carrying a real prompt; tapping calls `onTry`.
- [ ] 1.2 Add an `onTry` callback to `PreviewCanvas` and thread it from
      `builder_screen.dart` (`_tryExample`: set prompt text + generate).

## 2. Verify

- [x] 2.1 Add a widget test: from the empty state, an example chip is visible;
      tapping it fills the prompt and renders a generated preview.
- [x] 2.2 Run `flutter analyze` (0 errors) and `flutter test` (all green).
