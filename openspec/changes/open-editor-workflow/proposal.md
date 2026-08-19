# Proposal: open-editor-workflow

## Why

The builder is the product — a surface that turns a prompt into a live, interactive
Flutter app. But on launch, a user doesn't see it. An unsigned user lands on the
11-section marketing scaffold; a signed-in user lands on the B2B workspace dashboard.
Both must navigate (Start building / Generate) before they can do anything. The
editor's empty state is a passive hint.

The user's directive: "you open it and it's good and like you can create the full
flutter applications." The editor should be the first thing you see — immediate,
ready, zero ceremony.

## What changes

1. **Editor is the entry point.** `RootScaffold` restructures: the default body is
   `BuilderScreen`. The marketing scaffold moves to a separate destination, reachable
   from the header and sidebar, not the entry point.
2. **Minimal chrome for the unsigned landing.** A slim top bar (logo, Generate
   active, settings, sign-in) framing the editor — not the full `NavSidebar` + workspace.
3. **Marketing becomes a destination.** `MarketingScaffold` is wired to a new
   `NavDestination.marketing` and linked from the builder header ("Learn more" / product
   name home link) so it stays one click away.
4. **Empty state earns the hero moment.** The first-run empty state surfaces a richer
   template gallery (6–8 templates: landing, dashboard, chat app, todos, settings,
   e-commerce, portfolio, blog), a recent-projects strip if there are prior generations,
   and a project-switcher dropdown in the header. The prompt rail stays the primary
   action — the gallery accelerates first-run time-to-value.

## Affected files

- `lib/src/builder/root_scaffold.dart` — restructure: default body = `BuilderScreen`
  with slim chrome; marketing as a destination.
- `lib/src/builder/builder_screen.dart` — accept the new chrome mode; header gains a
  project switcher + marketing link.
- `lib/src/builder/nav_sidebar.dart` — add `NavDestination.marketing`.
- `lib/src/builder/preview_canvas.dart` — `_EmptyStage` gains a template gallery +
  recent-projects strip.
- `lib/src/builder/marketing_scaffold.dart` — no structural change; only its mount
  point moves.
- `test/builder/root_scaffold_test.dart` — verify unsigned landing = editor.
- `test/builder/builder_screen_test.dart` — project switcher + marketing link.
