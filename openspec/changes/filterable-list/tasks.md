# Filterable List — tasks

- [ ] 1. Extend `_readExpr`'s `fn` case in `parse.dart` to parse the `{fn, of, field, to}`
      filter payload into `XFn(FFilter(Pred(field, to)), of)`. Update the ir.dart:153 comment.
- [ ] 2. Add `_select` branch (`inbox`/`filter`/`category`/`facet`) + `_filterList` getter to
      `mock_generator.dart` (authored list, filter-derived cell, each over it, category buttons
      outside the each, live count badge).
- [ ] 3. Add widget tests to `generated_theme_test.dart` (initial work filter, tap home, tap
      leisure — asserting the live count badge).
- [ ] 4. `flutter analyze` clean (changed files) + `flutter test` full suite green.
- [ ] 5. Commit (`feat(ai): filterable list — reactive each source`), archive.
