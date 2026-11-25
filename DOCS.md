# DOCS — developer's board

Role: this file is the board. `JOURNAL.md` is the why; the plan in
`docs/superpowers/plans/` is the how; `README.md` is the what.

## Active

**Goal:** one billable loop in `valoric-flutter` — $9 buys 10 live generations,
the emitted Flutter project is free, and a buyer gets the same result twice.

**Branch:** `feature/continue` · last verified 2026-11-25

**Gates (last run):** `flutter test` 210 pass / 1 skip · `flutter analyze` 0
issues · `npm run test:api` 11 pass · `flutter test --tags slow
test/emit/analyzer_clean_test.dart` 11 templates `pub get` + `analyze` at exit 0
in 43s · rebuilt web assembled into `publish/` and driven in Chrome at
`http://localhost:8080/app/`

**Remaining:**

- Task 10 — owner-gated: provision Upstash and Stripe, deploy, buy a Starter pack in test mode, replay the webhook, confirm no double mint.

**Known gaps, named:** Upstash and Stripe are exercised only by a fake Redis in
tests. The `DECR`/`INCR` credit compensation is atomic per command, not per
transaction; a crash between the two is self-healing on the next call. The
success page's polling is verified by screenshot, not a unit test. Emitted
projects are proven to resolve and analyze, not to run on a device — the gate
stops at the compiler.

## Tasks

- 2026-11-24 — wrote the billable-loop plan and the mock; found the baseline was red, not green
- 2026-11-25 — restored `templates.dart`; 28 template tests green again — `a364092`
- 2026-11-25 — fixed `/app/?prompt=` deep link and its dead `initialPrompt` — `c01f22a`
- 2026-11-25 — license algebra, 6 tests — `711ef16`
- 2026-11-25 — billing HTTP client, 7 tests — `ee1df24`
- 2026-11-25 — Stripe webhook mints with idempotent session marker — `c5c5fe4`
- 2026-11-25 — license and consume endpoints, 11 API tests — `fd9b0bc`
- 2026-11-25 — builder credit gate, chip, buy sheet, 4 widget tests — `78a765f`, `fce14cc`
- 2026-11-25 — success page and credit-pack pricing; visual proof in `docs/mocks/2026-11-24-billable-loop/` — `9b68f64`
- 2026-11-25 — README and board written so the next session starts cold
- 2026-11-25 — template gallery on the idle surface, 3 tests — `36f5e27`
- 2026-11-25 — Templates return, centered preview frame, favicon fix — `f1b5e49`
- 2026-11-25 — launches and driven end to end in Chrome; `tasks/lessons.md` opened and appended
- 2026-11-25 — Task 8: emitted projects analyze clean, 11/11 templates — `2344cb3`
