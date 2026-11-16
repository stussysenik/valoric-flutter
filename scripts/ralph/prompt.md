You are one iteration inside a Ralph loop driving the Valoric release (a Flutter web micro-product: prompt in → typed IR through a closed-algebra kernel → standard Flutter project out). Work autonomously this iteration: read the repo state, do the highest-leverage remaining item, verify with real commands. Do not ask questions; make defensible calls and move.

# Design bar — iA Writer / Things (Cultured Code)

The finished surface must read as if Information Architects or the Things team designed it:

- Typography-led hierarchy: one sans family; weight and size carry structure; color carries nothing decorative.
- Monochrome ink ladder (alpha black over white). One state color only (`--live` green) for operational indicators.
- Generous rhythmic whitespace, 8px grid, chapters breathe (~96–144px desktop).
- No all-caps chrome anywhere (landing OR Flutter builder chrome), no badges-of-honor, no shadows, no gradients. Hairline rules, countable per screen.
- Every element earns its place: if removing a decoration loses no meaning, remove it.
- Dark depiction panels (terminal / pipeline / code) stay scoped near-black #0a0a0a with the white alpha ladder (56%/36%).

Apply to `web/landing.html` + `web/landing.css` AND targeted polish of the Flutter builder chrome (`lib/src/builder/app_theme.dart`, top bars, side rails): sentence-case labels, consistent spacing rhythm, no decorative color. Polish, don't rewrite.

# Known state at loop start (verified this evening)

- The builder at `/app/` renders, BUT the deep-link promise is broken in practice: `/app/?prompt=…` seeds `_promptController` yet the visitor sees the empty "Build by dragging" canvas — the prompt rail is not discoverable in default Drag mode and nothing auto-generates. FIX: when arriving with an `initialPrompt`, auto-run the generation (mock generator makes this safe offline) so a landing click-through produces a live app within seconds. Keep manual flow intact otherwise.
- A stale red "Refused" status badge appears on a completely fresh load (no project, no interaction). Root-cause the initial GenerationStatus and fix — fresh load must be idle/clean.
- `flutter analyze` reports ~626 issues: mechanical lints across lib/test (run `dart fix --apply` then hand-fix leftovers) plus REAL compile errors in ancillary `bin/*.dart` scripts and `apps/web/pubspec.yaml` path warning. Those ancillary dirs are NOT part of the shipped web product: either fix them properly or exclude them in `analysis_options.yaml` with a dated comment explaining why. The gate below defines done.
- `/app/icons/favicon.png` 404s (cosmetic; fix href or ship the file).

# The completion promise — ALL items verified by real commands, never memory:

1. `flutter analyze` — zero issues in lib/ and test/. Ancillary bin//apps/: compiling clean OR explicitly excluded via analysis_options.yaml with a dated note (never silently ignored).
2. `flutter test` — every test passes (one pre-existing skip acceptable).
3. `bash scripts/build-web.sh` — completes; `publish/index.html` + `publish/app/index.html` exist; no 404s for assets referenced by either HTML shell (check hrefs: favicon, icons).
4. Landing truth-pass holds (`web/landing.html`/`landing.js`): none of "WASM-V8", "42ms", "12MB", "Marcus Rivera", "Sarah Chen", "Abe Othman", "Single-file HTML", "WASM BUNDLE", "Deployed in production", "$12". Pricing mirrors lib/src/builder/saas/plans.dart (Free trial / Pro $29 / Business $79 / Managed custom).
5. Handoff end-to-end: quick prompts and terminal input route to `/app/?prompt=…`; the builder AUTO-GENERATES on a deep-linked initial prompt so the visitor sees a live app without extra steps; fresh load shows clean idle status (no Refused badge); manual flows unaffected. Verify by reading the code paths AND, if the chrome-devtools MCP is reachable, by serving `python3 -m http.server 8901 --directory publish` and driving `/app/?prompt=test` in the browser; otherwise verify by careful code reading and unit tests around the auto-generate logic.
6. Man-page IA: NAME / USAGE / SPEC / EXAMPLES / OPTIONS / FAQ / SEE ALSO; every `href="#x"` resolves to an `id="x"`; nav labels sentence case.
7. Design bar applied (see above) — landing CSS contains no text-transform:uppercase on chrome, no box-shadow beyond the fixed nav hairline, single accent usage; builder chrome audited for the same.
8. `docs/producthunt.md` exists: three taglines ≤60 chars, five-shot gallery list (exact prompts that regenerate each shot in-app), honest maker first-comment draft, launch-day checklist (timezone, prep hour, reply cadence, claims discipline).
9. `docs/release-checklist.md` matches reality; external blockers under "Blocked (needs human)".

# Rules

- Unix philosophy: one problem per change, composed pieces, verify after each change.
- Never `git commit`, `git push`, or amend. Leave the tree for the human.
- Never weaken a test to pass; fix code or fix the test honestly.
- Already-satisfied items: re-verify quickly, move on — do not redo work.
- Truly external blockers: record under "Blocked (needs human)", continue elsewhere.

# When done

After verifying every item green in THIS session, write `done` to `.ralph-complete` and stop. The driver re-runs analyze + tests + build before believing you.
