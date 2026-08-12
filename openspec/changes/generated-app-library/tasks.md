## 1. Documents

- [x] 1.1 Add a `dashboard` document (grid of stat cards + img chart placeholder)
      dispatched by `dashboard`/`analytics`/`metrics`.
- [x] 1.2 Add a `tabbed` document (`screen` router + `set` tabs: home/stats/profile)
      dispatched by `tabs`/`router`.
- [x] 1.3 Add a `gallery` document (grid of img cards with captions) dispatched by
      `gallery`/`images`/`photos`.
- [x] 1.4 Wire the three new keywords into `_select` before the existing todos /
      settings checks.

## 2. Verify

- [x] 2.1 Extend `mock_generator_test.dart`'s parse loop to cover the three new
      prompts (each parses to a `PApp`).
- [x] 2.2 Add a render test: pump the tabbed app, assert Home shows, tap the Stats
      tab, assert Stats replaces it (proves `screen` + `set` through emit).
- [x] 2.3 Run `flutter analyze` (0 errors) and `flutter test` (all green).
