## 1. Restructure entry point

- [x] 1.1 Add `NavDestination.marketing` to `nav_sidebar.dart` (icon: info/flag, label: "Home").
- [x] 1.2 Restructure `root_scaffold.dart`: default body is `BuilderScreen` (framed by a slim
      header: logo/home-link, project switcher, settings, sign-in) for the `generate`
      destination; add `marketing` → `MarketingScaffold`; keep existing destinations.

## 2. Header chrome

- [x] 2.1 Add a slim header bar to `RootScaffold` with product-name home link (→ generate),
      project-switcher dropdown (→ load project), settings icon, sign-in button.
- [x] 2.2 Wire project switcher to `ProjectStore` to list saved projects and load the
      selected one into the editor.

## 3. Empty-state template gallery

- [x] 3.1 Redesign `_EmptyStage` in `preview_canvas.dart`: add a responsive template grid
      (8 templates: Landing, Dashboard, Chat, Todos, Settings, E-commerce, Portfolio,
      Blog), each a real prompt.
- [x] 3.2 Add a conditional recent-projects strip above the grid when prior generations
      exist; tapping a recent project loads it.
- [x] 3.3 Thread `onTry`, `recentProjects`, `onLoadProject` callbacks from
      `builder_screen.dart`.

## 4. Verify

- [x] 4.1 Widget test: unsigned `RootScaffold` → `BuilderScreen` is the default body.
- [x] 4.2 Widget test: signed-in `RootScaffold` → `BuilderScreen` is the default body.
- [x] 4.3 Widget test: selecting marketing destination renders `MarketingScaffold`.
- [x] 4.4 Widget test: empty state shows template grid; tapping a template fills the
      prompt and generates.
- [x] 4.5 Widget test: recent strip appears when prior generations exist.
- [x] 4.6 Run `flutter analyze` (0 errors) and `flutter test` (all green).
