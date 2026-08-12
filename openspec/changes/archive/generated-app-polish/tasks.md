## 1. Verify

- [ ] 1.1 Patch `_landingPage`: add two field edges (`title`→`feat-t`, `body`→`feat-b`)
      so the default app's feature cards render their content.
- [ ] 1.2 Add a widget test asserting the landing page feature titles/bodies render.
- [ ] 1.3 Add `_pollApp`: fixed int cells per option, `show-int` edges for the live
      count, `Vote` buttons via `AIncr`; wire into `_select`. (No Reset: `ASet`
      writes exactly one cell, so a multi-cell reset is not expressible — don't ship
      a button that silently only resets one.)
- [ ] 1.4 Add a widget test asserting tapping a Vote button increments that option's
      shown count by exactly one and leaves the others unchanged.
- [ ] 1.5 Run `flutter analyze` (0 errors) and `flutter test` (all green).
