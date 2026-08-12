# Proposal: reading-list-interactions

## Why

The generated-app library now has six documents, but the *richest* patterns a generated
app can express are still uncovered. Two engine capabilities had no document exercising
them at all:

1. **Derived cells (`from:` + a collection λ).** The kernel supports `count()` as a
   derived cell that re-evaluates in `pulse` whenever a source cell changes
   (`eval.dart:~254-275`), but no mock document authored one. A live counter that updates
   when rows move is the canonical case — and it's the one a v0-style product would show.

2. **`move` between lists.** `AMove` is the only action that writes *two* lists at once
   (`eval.dart:549`), but every existing document that edits a list uses `append`/`drop`
   on a single list. A reading list that shuttles books between an unread and a read
   shelf is the natural shape — and it surfaces a real IR constraint: `move`'s `key` is a
   **literal string** (`parse.dart:~336`), so a per-row "move this row" button inside an
   `each` is *not expressible* (`each` replicates one template, so every row's button would
   carry the same key). Move buttons must be authored *outside* the `each`, one per
   fixed-key item. This is a design fact future documents (and the system prompt) must
   respect.

This increment adds one document that exercises *all three* of the underused interactive
patterns at once — derived `count` live-counters, row-scoped `toggle` on a path
(favorites, which *do* work per-row via `bindRow`), and literal-key `move` — so the
library's breadth and the engine's coverage both advance together. Every change is proven
by a widget test.

## What changes

- `lib/src/ai/mock_generator.dart`
  - Add a `_readingList` document: two seeded shelves (`unread`/`read`, lists of
    `{key,title,fav}` recs with fixed keys), two `count()` derived int cells feeding
    `show-int` live-counter badges, an `each` over each shelf rendering the title, a
    favorite indicator, and a per-row favorite button (row-scoped `toggle` on a path),
    and — *outside* the `each` — one literal-key `move` button per fixed-key book
    shuttling it `unread`→`read`. Wired into `_select` for `reading`/`book`/`library`.
  - Gate 2 requires all authored node ids to be globally unique *including inside `each`*
    templates (`parse.dart:~1245,1274-1276` share one `seen` map), so the two `each`s
    prefix their internal ids (`u-*`/`r-*`) and each shelf carries its own field edges.
- `test/emit/generated_theme_test.dart`
  - Test that moving a book unread→read decrements the unread counter and increments the
    read counter (the live `count()` derived cells re-evaluate on the move).
  - Test that tapping a favorite button flips exactly that row's indicator (row-scoped
    `toggle` via `bindRow`).

## Migration

None — additive to the mock generator and tests only. Documents the `move` literal-key
constraint in `memory/move-literal-key.md` so future documents don't waste a pass on an
unexpressible per-row move button.
