# valoric-flutter

Flutter-web builder turns a sentence into an exportable Flutter project.

**Reviewed 2026-11-27** · 2026-08-12 → 2026-11-25 · 85 commits

- **What it is** — Dart IR kernel, two-gate parser, fold evaluator, and multi-file project emitter
- **Focus** — Charges for generations that parse; templates and export stay free
- **Learning outcome** — Open a template, edit live, step through history, then download a compiling project
- **Innovation** — A credit moves only after `PApp` parses, and the Stripe session id makes webhook delivery idempotent
- **Build** — 105 days, 85 commits

## Screenshots / evidence

![Builder gallery](docs/mocks/2026-11-24-billable-loop/builder-final-gallery.png)

Idle gallery captured in Chrome during the 2026-11-24 billable-loop pass

## Run

```bash
flutter run -d chrome
flutter test
flutter analyze
npm run test:api
bash scripts/build-web.sh

flutter run -d chrome \
  --dart-define=VALORIC_GENERATOR=cerebras \
  --dart-define=CEREBRAS_API_KEY=...
```

## Details

- 210 tests pass with one skipped; the slow gate checks all 11 emitted projects with `pub get` and `analyze`; live Stripe + Upstash provisioning is still owner-gated
