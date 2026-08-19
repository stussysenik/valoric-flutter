# Design: open-editor-workflow

## Goal

Make the builder editor the first thing a user sees on launch — immediate, ready,
zero ceremony — while keeping the marketing scaffold one click away as a destination.

## Entry-point restructuring

`RootScaffold` currently branches on `isSignedIn`: unsigned → `MarketingScaffold`,
signed-in → workspace dashboard. Restructure it so the default body is always
`BuilderScreen`, and marketing is a selectable destination.

### New `RootScaffold` shape

```
RootScaffold
├── _HeaderBar (slim: logo/home-link, project switcher, settings, sign-in)
└── body: switch(selectedDestination)
    ├── generate  → BuilderScreen        ← default
    ├── marketing → MarketingScaffold
    ├── projects  → ProjectsScreen (existing)
    ├── history   → HistoryScreen (existing)
    └── ...       → (existing destinations)
```

The unsigned landing is no longer the full marketing scaffold — it's the editor
framed by a slim header. The `NavSidebar` stays for destination switching; the
header carries the project switcher and marketing link.

### Why keep the sidebar

The sidebar is the navigation spine. Removing it would lose access to projects,
history, store, settings, docs. Keeping it means the editor is one destination
among many — but it's the *default* destination, so the user lands there first.

### Header bar

A slim (48px) top bar replacing the current workspace top bar on the editor
destination:

- **Left:** product name ("Valoric") as a home link → selects `generate`.
- **Center-left:** project-switcher dropdown (when projects exist).
- **Right:** settings icon, sign-in button (when unsigned).

The builder's own top bar (status, theme, palette, export, templates, credits,
sign-in) stays as the builder's internal chrome — the header is the *scaffold*
chrome above it.

## Empty-state template gallery

The current `_EmptyStage` is a centered icon + hint + horizontal chip row. Redesign
it as a richer first-run surface:

1. **Recent strip** (conditional): a horizontal row of recent-project cards, each
   showing the project name + a thumbnail/preview; tapping loads it.
2. **Template gallery:** a responsive grid (2 cols mobile, 3–4 cols desktop) of
   template cards. Each card shows a label, a short description, and a visual hint
   (icon or mini-preview). Tapping fills the prompt rail and generates.

### The templates

Eight templates, each a real prompt that dispatches today:

| Label       | Prompt                                          |
|-------------|-------------------------------------------------|
| Landing     | a landing page for a note-taking app            |
| Dashboard   | an analytics dashboard                          |
| Chat        | a chat messaging app                            |
| Todos       | a todo list                                     |
| Settings    | a settings form                                 |
| E-commerce  | an e-commerce product listing page              |
| Portfolio   | a portfolio showcase                            |
| Blog        | a blog with posts and comments                  |

These map to the `MockGenerator._select` keywords (or new ones added), so every
template produces a real, distinct app.

## Files

- `root_scaffold.dart` — restructure: default body = `BuilderScreen`; add slim
  header with project switcher + marketing link; add `NavDestination.marketing`.
- `nav_sidebar.dart` — add `marketing` destination entry.
- `builder_screen.dart` — accept a `showProjectSwitcher` mode; header gains the
  project-switcher dropdown and marketing link.
- `preview_canvas.dart` — `_EmptyStage` gains the template grid + recent strip;
  `PreviewCanvas` gains `recentProjects` + `onLoadProject` callbacks.
- `marketing_scaffold.dart` — no structural change; mount point moves only.

## Verification

- Widget test: pump `RootScaffold` unsigned → assert `BuilderScreen` is the body.
- Widget test: pump `RootScaffold` signed-in → assert `BuilderScreen` is the body.
- Widget test: select marketing destination → assert `MarketingScaffold` renders.
- Widget test: empty state shows template grid; tapping a template fills the prompt
  and generates.
- Widget test: recent strip appears when prior generations exist.
- `flutter analyze` 0 errors; `flutter test` all green.
