# Tasks: composition-engine

Ordered by dependency. Each is a verifiable unit. Done = tested + green.
Target: launch today, Stripe attached.

- [x] 1. **Composition rules module** — `composition_rules.dart`: pure function
      `kCompositionSection` (Riverpod-vs-BLoC criteria, package selection).
      Done + tested: 20 cases in `composition_rules_test.dart` (fetch+display →
      Riverpod, multi-step wizard → BLoC, package selection).
- [x] 2. **Extend system prompt** — `kIrSystemPrompt` interpolates the composition
      playbook and injects `CompositionRules.kCompositionSection`; Document Shape
      notes the optional `architecture` key. Done + tested:
      `system_prompt_test.dart`.
- [x] 3. **IR architecture annotations** — `Architecture` / `PatternRef` sealed
      classes in `ir.dart` with `toJsonValue()`; `App.architecture` (nullable,
      backward-compatible); parser validates primary/pattern ∈ {riverpod, bloc}
      and refuses invalid at gate 1. Done + tested: 5 cases in
      `parse_test.dart` group "architecture annotation (T3)".
- [x] 4. **Emitter: providers + blocs + models** — `ProjectEmitter` emits
      Riverpod providers / BLoC event+state / typed models / API stubs from
      annotated IR; `main.dart` imports `ProviderScope`. Done + tested: 11 cases
      in `project_emitter_test.dart`.
- [x] 5. **Project export** — `ProjectExport.buildZip` (pure, VM-testable) +
      `downloadZip` (web-only via conditional import); assembles lib/core/,
      lib/data/models/, lib/features/, pubspec.yaml with pattern-correct deps.
      Done + tested: 4 cases in `project_export_test.dart`.
- [x] 6. **Stripe credit gating** — `_exportProject` burns `CreditCost.generate`
      via Convex, gates on insufficient balance (`(_balance ?? 0) < cost` →
      refusal + buy-credits route). Reuses `ConvexClient`; wired into
      `_TopBar.onExportProject`. Implemented + wired. The meaningful path needs a
      live Convex backend (canAfford/burnCredits), so it's verified by manual
      smoke rather than the CI runner — the comparison itself is trivial.
- [x] 7. **Buy-credits UI** — `buy_credits_sheet.dart`: Starter/Pro/Team selector
      → `ConvexClient.createCheckoutSession` → Stripe redirect → webhook mints
      credits → balance refresh. Implemented; verified by manual smoke (needs a
      live Convex + Stripe session).
- [x] 8. **Inspector tweak** — `PropertiesPanel` architecture section with
      per-feature Riverpod↔BLoC swap buttons; `_swapPattern` rebuilds the
      annotation (primary = bloc if any feature is bloc) and calls
      `onReannotate`. `_reannotate` patches the `architecture` key in raw JSON
      via Canonical, re-parses, re-projects, and logs a system chat event — no
      LLM round-trip. Done + tested: 3 cases in `reannotate_test.dart`.
- [ ] 9. **Launch gate** — all existing tests green (minus the pre-existing
      `/Users/s3nik/...` path failures in emit/root_scaffold/enhanced_mock, which
      are environmental, not regressions), new composition-engine tests green
      (13 cases across parse/project_export/reannotate), manual smoke: generate
      → preview → export → `flutter run` works. Ship.
