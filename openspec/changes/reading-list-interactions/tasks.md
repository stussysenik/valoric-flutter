## 1. Documents

- [x] 1.1 Add `_readingList`: two seeded shelves (`unread`/`read`, lists of
      `{key,title,fav}` recs with fixed keys), two `count()` derived int cells feeding
      `show-int` live-counter badges, an `each` over each shelf (title + favorite
      indicator + per-row favorite button via row-scoped `toggle` on a path), and a
      `move` panel OUTSIDE the `each` — one literal-key `move` button per fixed-key
      book. Prefix each `each`'s internal ids (`u-*`/`r-*`) and give each shelf its own
      field edges (gate 2 requires globally unique authored node ids). Wire into
      `_select` for `reading`/`book`/`library` (before the `list`→todos branch).

## 2. Verify

- [x] 2.1 Add a widget test asserting moving a book unread→read decrements the unread
      counter and increments the read counter (live `count()` derived cells).
- [x] 2.2 Add a widget test asserting tapping a favorite button flips exactly that row's
      indicator.
- [x] 2.3 Run `flutter analyze` (0 errors) and `flutter test` (all green).
