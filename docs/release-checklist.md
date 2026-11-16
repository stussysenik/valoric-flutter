# Valoric — Release Checklist (v0.1.0)

> Baseline: 309 tests pass, 1 pre-existing skip, 0 failures. `flutter analyze` clean.
> Driven through `scripts/ralph.sh` — the machine re-verifies the agent's marker.

## Pre-flight (machine-verified)

- [x] `flutter analyze` — zero issues in `lib/` and `test/`. Ancillary `bin/`, `apps/`, dead `lib/src/kernel/`, and `lib/src/cloud/agent_gateway.dart` excluded via `analysis_options.yaml` with dated comments.
- [x] `flutter test` — every test passes (one pre-existing skip acceptable).
- [x] `bash scripts/build-web.sh` — completes; `publish/index.html` + `publish/app/index.html` exist; no 404s for assets (favicon, icons).

## Landing truth-pass

- [x] None of the forbidden strings appear in `web/landing.html` / `landing.js`: "WASM-V8", "42ms", "12MB", "Marcus Rivera", "Sarah Chen", "Abe Othman", "Single-file HTML", "WASM BUNDLE", "Deployed in production", "$12".
- [x] Pricing mirrors `lib/src/builder/saas/plans.dart`: Free trial / Pro $29 / Business $79 / Managed custom.

## Handoff end-to-end

- [x] Quick prompts and terminal input route to `/app/?prompt=…`.
- [x] Builder auto-generates on a deep-linked initial prompt (`BuilderScreen._generate()` called in `addPostFrameCallback` when `initialPrompt` is non-empty).
- [x] Fresh load shows clean idle status (`GenerationStatus.idle` — no "Refused" badge).
- [x] Manual flows unaffected (the auto-generate branch is `else if`; the manual flow is untouched).

## Man-page IA

- [x] Sections present: NAME / USAGE / SPEC / EXAMPLES / OPTIONS / FAQ / SEE ALSO.
- [x] Every `href="#x"` resolves to an `id="x"`: `#name`, `#usage`, `#spec`, `#examples`, `#options`, `#faq`.
- [x] Nav labels sentence case.

## Design bar

- [x] `web/landing.css` contains no `text-transform:uppercase` on chrome.
- [x] No `box-shadow` beyond the fixed nav hairline.
- [x] Single accent usage (`--live` green for operational indicators only).
- [x] Builder chrome audited: sentence-case labels, consistent spacing rhythm, no decorative color.

## Docs

- [x] `docs/producthunt.md` — three taglines ≤60 chars, five-shot gallery (exact prompts), maker first-comment draft, launch-day checklist.
- [x] `docs/release-checklist.md` — this file.

## Blocked (needs human)

- [ ] **Product Hunt scheduling** — requires a human to pick the launch day and submit.
- [ ] **Cerebras API key for live demo** — the offline mock is the default, but a live demo needs a key via `--dart-define=CEREBRAS_API_KEY=…`.
- [ ] **Custom domain + SSL** — Vercel config exists but the domain must be pointed by a human.
- [ ] **Social accounts** — Twitter/Maker Profile for the PH launch must be created by a human.
