# lessons — agent corrections

Append-only. One dated line per correction. Re-read at session start before
opening any new front. Knowledge here is how to work with this owner, not what
the product is (that is `JOURNAL.md`) and not a failure signature (that is
`ULTIMATE.md` §16).

- 2026-11-24 — When asked for a "creative framework," do not open with an equation or a TED-talk line. The owner rejected the formula, then the almanack, then the pick-table, then the mechanism language, until the answer started from the concrete picks and named the human moment in their Tuesday. Start bottom-up from the named artifacts; derive the abstraction after.
- 2026-11-24 — "Too broad" means the answer describes products in general. Use the actual repo names, the actual bad moment, and the actual workaround. No category names without a path attached.
- 2026-11-24 — Product language beats mechanism language with this owner: person, recurring bad moment, workaround, time removed, visible result — not checker, primitive, emitter.
- 2026-11-25 — This repo's commitlint `scope-enum` rejects `billing`; use `credits` or `stripe`. `api/` needs its own `package.json` with `"type": "module"` so ESM handlers load while root `commitlint.config.js` stays CommonJS. `node --test api/` does not expand a directory; pin `api/_lib/*.test.js`.
- 2026-11-25 — `pumpAndSettle` times out on the live preview's repeating motion. Pump a bounded number of frames when a modal sheet opens over the preview.
- 2026-11-25 — Check `git status` before appending to `JOURNAL.md`; staging the whole file can carry another agent's unstaged lines.
- 2026-11-25 — An idle state is a product decision. `templateGallery` was shipped in `lib/` but used only by tests, so the builder opened on an empty text box. Ready-made work must be visible on arrival or it does not exist for the user.
- 2026-11-25 — Every entry needs an exit. Opening a template had no route back to the gallery; a Templates button in the AppBar completed the loop. "Fully satisfying" means the user can keep going without a reload.
- 2026-11-25 — Flutter web paints into a canvas inside `flt-glass-pane` shadow DOM. To drive it over CDP, dispatch `pointerover`, `pointermove`, `pointerdown`, `pointerup` on the `flt-glass-pane` element; dispatching on the canvas does nothing. Accessibility snapshots stay stale for ~4s after navigation — wait before trusting them, and verify with a screenshot.
- 2026-11-25 — `web/index.html` points the favicon at `icons/favicon.png`, but only `web/favicon.png` existed, so the live builder logged a 404. Copy it into `web/icons/` so `flutter build web` carries it; re-check the console after a visual pass.
- 2026-11-25 — Dart `String.replaceAll` writes `$1` literally; group references need `replaceAllMapped((m) => '${m[1]}_${m[2]}')`. The emitter put `$1_$2` in model filenames and every template failed to parse until fixed.
- 2026-11-25 — Escape `$` last when generating Dart source. A text node reading `$189` emitted `Text('$189')`, which the analyzer reads as interpolation; `_escapeDart` now replaces it with `\$` after quotes and newlines.
- 2026-11-25 — When a slow gate fails, dump all fixture outputs to a scratch dir and run the real command over them in one shell pass before fixing. Re-running a 30-minute gate per defect found one error at a time; the single pass found three.
- 2026-11-25 — A test's failure reason must include stdout as well as stderr. `flutter pub get` printed its YAML parse error to stdout, so a stderr-only reason hid the actual cause.
