## 1. Verify

- [x] 1.1 Add `test/ai/cerebras_generator_test.dart` driving `CerebrasGenerator`
      through a `MockClient` (fake HTTP): refusal→correction on turn 2, valid on
      turn 1, and bounded exhaustion throws `GenerationException`.
- [x] 1.2 Fix the stale empty-state assertion in `preview_motion_test.dart`
      (hard-coded the old string replaced by the builder-example-prompts
      increment).
- [x] 1.3 Run `flutter analyze` (0 errors) and `flutter test` (all 31 green).
