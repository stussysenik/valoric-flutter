# Journal

Append-only. One dated entry per change. A changed mind is a new entry marking
the old one superseded; the log never forgets. Decisions live here, not in code
comments.

---

## 2026-11-24 — plan the billable loop; restore the template gallery

**Restored** `lib/src/builder/templates.dart` from `archive/`. Commit `2aa9d09`
("archive old builder surface") deleted the file but left its two test files, so
`flutter test` had been failing to compile two suites since then. The archived
copy is the newer of the two versions (11 templates with the `appBuilder`
contract, not the older JSON dialect). Measured after the restore: `+182 ~1`
passing, `flutter analyze` 0 errors once `archive/**` and `references/**` are
excluded. The previously claimed "241 tests green" was never true on this tree.

**Rejected:** reconstructing templates from the tests. The tests pin cell names
and behaviour precisely enough to do it, but a 575-line IR document rewritten by
hand would be a second source of truth for the same gallery. Restoring the
archived file keeps one.

**Decided:** the paid unit is a live generation that parses, not an export.
Export stays free. The marginal cost is the LLM call; the mock gallery is the
trial; and "you only pay for an app that works" is a claim v0 and Lovable cannot
make. This deviates from `docs/mocks/2026-11-24-billable-loop/design.md`, which
gated export — the mock is superseded on that line, not the other way round.

**Decided:** no accounts. A license key is the identity. Convex is an unused npm
dependency with no `convex/` directory behind it; the backend is five Vercel
functions over Upstash Redis. Removing the unused dep is deferred to the task
that touches `package.json`.

**Written:** `docs/superpowers/plans/2026-11-24-billable-loop.md` — ten tasks,
baseline first, then the entitlement algebra, the client, the mint, the spend,
the builder gate, the success page, the analyzer-clean gate, the dead deep link,
and the owner-gated purchase proof.

**Unverified, named:** the `DECR`/`INCR` credit compensation is atomic per
command, not per transaction; Upstash is exercised only in Task 10. The success
page's polling has no unit test, only a screenshot.

**Found, not fixed:** `web/landing.html:235-256` sells `$29/mo` and `$79/seat`
with seats, audit log and version history — none of which exist in code.
Task 7 replaces that table with the three real credit packs.

## 2026-11-24 — distill the product formula

**Written:** `docs/BLUEPRINT.md`. The formula is `P = N × Δ × R × S` — named
person, measurable shrink, unprompted return, shell quality. Multiplicative on
purpose: `N` and `R` are binary, and `S` is capped at 1, so 252 shells with no
named person and no second sale multiply to zero. Shell velocity is a sunk cost,
not a moat.

**Rejected:** the TED-talk framing and the earlier `Refuse → Emit → Prove`
checklist. Both were descriptions; the owner asked for the specific formula and
the blueprint, so the durable version is one equation plus six kill-gated steps.

**Applied:** the first move is not a new port. It is one of the five named
substrates times a named person times a second sale. `docs/superpowers/plans/`
is the first application of step 3 onward.

## 2026-11-24 — write the almanack

**Written:** `docs/ALMANACK.md`. The formula in `BLUEPRINT.md` was too literal to
generate ideas, so the durable version is a lens book: five named lenses (Shell
Trap, Second Use, Traveling Artifact, Outliving Problem, Capped Multiplier) and
~50 aphorisms across six sections. Each line is meant to change what the reader
notices, not to summarise what happened.

**Superseded:** `BLUEPRINT.md` stays as the mechanical rule; the almanack is the
creative one. Neither replaces the other.

**Kept:** the closing line, "Shrink a problem, not a stack."

## 2026-11-25 — start building; green the baseline

**Shipped:** `a364092 fix(builder): restore template gallery` — restored
`lib/src/builder/templates.dart`, excluded `archive/**` and `references/**` from
analysis, corrected the stale counts and layer table in `CLAUDE.md`.

**Shipped:** `c01f22a fix(builder): seed prompt from url` — Task 9 pulled forward
from the plan because the analyzer gate reported one live warning at
`lib/main.dart:47`. The landing page's `/app/?prompt=` deep link was computed and
discarded; it now seeds the rail, with two widget tests in
`test/builder/deep_link_test.dart`.

**Verified:** `flutter test` → `+184 ~1: All tests passed!`; `flutter analyze` →
`No issues found!` on branch `feature/continue`.

**Deviation from plan:** Task 9 moved ahead of Tasks 2–8. A tracked warning in
the delivery gate is worse than a three-line fix, and the plan's own Task 1
promised `No issues found!`.

## 2026-11-25 — build the billing core and the mint

**Shipped:** `711ef16 feat(billing): add license algebra` — pure Dart key
validation and `CreditBalance`. One test initially failed because the canonical
key is 18 characters, not 19; fixed in the same task.

**Shipped:** `ee1df24 feat(credits): add http client` — `BillingClient` with an
injected `http.Client`, typed failures, and the pack table mirrored from the
API. Seven tests with `MockClient`, no socket.

**Shipped:** `c5c5fe4 feat(stripe): mint credits on payment` — raw-body signature
verification (the old handler read `req.body` with `bodyParser: false`, which is
`undefined`), Crockford license keys, and idempotent mint keyed by Stripe session
id. `ses:` is written last as the commit marker so a partial failure cannot make
a retry skip the mint.

**Shipped:** `fd9b0bc feat(credits): add license endpoints` — `/api/license` and
`/api/consume` as thin adapters over pure handlers. Credit spending is
`DECR` plus a compensating `INCR` on overrun; no Lua, self-healing after a
crash between the two commands.

**Verified:** `npm run test:api` → 11 pass, 0 fail. `flutter test` → `+197 ~1`.
`flutter analyze` → `No issues found!`.

**Deviations from plan:** commit scope `billing` was rejected by the repo's
commitlint `scope-enum`; billing commits now use `credits` or `stripe`. Added
`api/package.json` with `"type": "module"` so Node treats the ESM handlers as
ESM while root `commitlint.config.js` stays CommonJS, and pinned the test script
to `api/_lib/*.test.js` because `node --test api/` does not expand a directory.

**Unverified by design:** Upstash and Stripe are exercised only by the fake Redis
in tests. Real provisioning and the duplicate-webhook replay stay in Task 10,
which is owner-gated because it spends money.

## 2026-11-25 — wire the builder, price honestly, document the build

**Shipped:** `78a765f` + `fce14cc` — credits chip, buy sheet, key restore, and
the spend gate on `PApp`. Four widget tests pin free mode, one charge per parsed
app, the 402 sheet, and key restore. Committed before the analyzer gate was
clean; the two `curly_braces` infos were fixed in the follow-up commit.

**Shipped:** `9b68f64` — success page polls `/api/license` with six backoffs and
never calls a 404 a failure; landing pricing replaced the unsupported $29/mo and
$79/seat tiers with the three real credit packs. Stripe cancel URL now lands on
the pricing table. Visual proof in `docs/mocks/2026-11-24-billable-loop/`:
`landing.png`, `pricing.png`, `success.png`, `success-key.png`.

**Shipped:** `1429973` + `433777a` + `c42bc87` — `README.md` states the money
loop and the boundaries; `DOCS.md` is the board with Active and Tasks;
`CLAUDE.md` gained the billing, API and surfaces rows; the plan, almanack,
blueprint and journal are committed.

**Verified:** `flutter test` → `+201 ~1: All tests passed!`; `flutter analyze` →
`No issues found!`; `npm run test:api` → 11 pass, 0 fail; `bash scripts/build-web.sh`
→ `publish/` with `/`, `/app/` and `/success.html`.

**Deviations from plan:** two new Flutter dependencies, `shared_preferences` and
`url_launcher`, where the plan allowed one. A license key needs persistence and
hosted checkout needs an opener on both web and mobile; in-memory state would
have made Restore impossible. `api/package.json` and the pinned test glob are
recorded in the previous entry.

## 2026-11-25 — make the builder worth an afternoon

**Found:** the shipped builder opened on a blank prompt. `templateGallery` had
11 finished apps but was referenced only by tests and archived code. There was
also no route back to the gallery once an app opened, and the preview hugged
the top-left of a wide viewport.

**Shipped:** `36f5e27 feat(builder): open with a template gallery` — 11 tappable
cards on the idle surface. A tap loads the finished `App` directly, costs no
credit, and seeds the prompt rail for editing. Three widget tests.

**Shipped:** `f1b5e49 feat(builder): add template return and preview frame` —
Templates button returns to the gallery, the preview is centered in a bounded
bordered card, and `web/icons/favicon.png` fixes the live 404. One more widget
test.

**Verified:** `flutter test` → `+205 ~1: All tests passed!`; `flutter analyze` →
`No issues found!`; `npm run test:api` → 11 pass, 0 fail. Served the rebuilt app
at `http://localhost:8080/app/` and drove it in Chrome: gallery → Todo List →
interactive preview → checkbox toggle moved the ledger `1/1 → 2/2` → Templates →
gallery with the prompt preserved. Console has no errors, only the framework's
own deprecation notice. Visual proof in
`docs/mocks/2026-11-24-billable-loop/builder-final-{gallery,preview}.png`,
`builder-interacted.png` and `builder-return.png`.

**Self-learning loop:** `tasks/lessons.md` created this session, reviewed before
the first edit, and appended with four new lines: idle state as a product
decision, every entry needs an exit, CDP pointer dispatch on Flutter web, and the
favicon miss. The probe screenshots were deleted; only the four proof frames
stay in the mock folder.

## 2026-11-25 — the export claim is now proven

**Found:** Task 8 was the only gate between "export works" and "export is a
zip of plausible Dart". RED run: `todo` failed `pub get` with `Duplicate mapping
key` at pubspec line 14 — the emitter wrote `flutter: sdk: flutter` from the
flat deps map and again as a nested YAML key.

**Method:** rather than re-running the 30-minute gate after each fix, a throwaway
test dumped all 11 emitted projects to `/tmp/valoric-emit-dump`, then one shell
pass ran `pub get` + `analyze` on each. That exposed all three defects at once:
the duplicate `flutter` key, `String.replaceAll` writing literal `$1_$2` into
model filenames, and a duplicate `key` field in every record-backed model.
A fourth defect only showed in `product-catalog`: a `$189` text literal became
Dart interpolation. The dump test was deleted; the slow gate is the proof.

**Shipped:** `2344cb3 test(emit): verify generated projects` — `dart_test.yaml`
declares the `slow` tag, `test/emit/analyzer_clean_test.dart` creates 11 fresh
temp projects and requires exit 0 from both commands, and five fast unit tests
pin each emitter defect. `project_emitter.dart` stayed under its 512-line cap
(it is 511): dead pattern/model tracking was removed, not compressed into
denser lines.

**Verified:** `flutter test --tags slow test/emit/analyzer_clean_test.dart` →
`+1: All tests passed!` in 43s; `flutter test` → `+210 ~1`; `flutter analyze` →
0 issues; `npm run test:api` → 11 pass. The gate proves the export compiles;
it does not prove a generated app runs on a device, and the board says so.

**Deviation:** the plan's sample test asserted only `pub.stderr` in the reason.
The real failure printed its parse error to stdout, so the test includes
`stdout` too — a failure that hides its own cause is not a repro.

## 2026-11-27 — portfolio README

- Replaced README with a portfolio showcase; retained every run and live-generation command
- Evidence: tracked capture docs/mocks/2026-11-24-billable-loop/builder-final-gallery.png
