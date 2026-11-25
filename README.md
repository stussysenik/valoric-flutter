# valoric

A Flutter-web builder that turns a sentence into a working Flutter project.
One closed-algebra IR kernel, one exhaustive Flutter emitter, one paid loop.

**The product rule:** the builder and the export are free; a credit pays for a
live AI generation that parses into a working app. A refusal or a failed call
costs the buyer nothing.

## The money loop

1. **Build free** — offline mock generator, 11 finished templates, export any time, no account
2. **Buy** — hosted Stripe Checkout: 10 / $9, 50 / $39, 200 / $149 credits
3. **Mint** — `api/stripe-webhook.js` verifies the raw-body signature, issues a `VLR-XXXX-XXXX-XXXX` key and a Redis credit counter; the Stripe session id makes delivery idempotent
4. **Restore** — `/success.html` polls `GET /api/license?session_id=` until the webhook lands, then shows the key with a Copy button; the buyer pastes it into **Buy credits → Restore**
5. **Spend** — `POST /api/consume` runs only after a generation parses to `PApp`; `DECR` plus a compensating `INCR` keeps the counter from going negative
6. **Export** — `ProjectEmitter` produces a multi-file Flutter project; `ProjectExport` zips it; always free

There is no sign-in and no user table. The license key is the identity.

## Boundaries

- Dart only this cycle. The 33 `valoric-*` repos are a pattern library; their `exportTo` seams are deferred, not shipped.
- The IR has 10 sealed node kinds: stack, text, button, input, each, image, grid, screen, path, if. Games, audio tools and compiler ports are out of scope until a paying buyer names one.
- Backend is five Vercel serverless functions over Upstash Redis REST. The `convex` npm dependency is unused — there is no `convex/` directory.
- Flutter is the delivery shell and the paid target. It was chosen because the emitter already exists, not because the GUI is the moat.

## Layers

| Layer | Path | Role |
|---|---|---|
| IR kernel | `lib/src/ir/` | Closed algebras, 10 node kinds, two-gate parser |
| Eval | `lib/src/eval/` | `state = fold(ledger)`, immutable runtime, time travel |
| Canonical | `lib/src/canonical/` | Integer-only, byte-stable JSON |
| Emit | `lib/src/emit/` | Flutter widgets and the multi-file project emitter |
| Templates | `lib/src/builder/templates.dart` | 11 finished apps built through the Dart IR API |
| Builder | `lib/src/builder/builder_screen.dart` | Prompt rail, live preview, export, credits chip, buy sheet |
| Billing | `lib/src/billing/` | License algebra, HTTP client, key store, chip, pricing sheet |
| AI | `lib/src/ai/` | Stateless generator seam: offline mock by default, Cerebras behind `--dart-define` |
| API | `api/` | Checkout, webhook mint, license lookup, credit consume |
| Surfaces | `web/landing.html`, `web/success.html`, `web/index.html` | Static pricing, payment receipt, Flutter builder under `/app/` |

## What you can do in an afternoon

Open any of 11 finished templates from the gallery, edit a live todo, expense
or store app, undo and redo any step with the time-travel bar, regenerate from
an edited prompt, export the Flutter project, and restore a bought key from
**Buy credits**. None of it needs an account. Templates and export are free.

The gallery is the entry point: the builder does not open on an empty box.
After opening an app, **Templates** in the top bar returns to the gallery.

## Run and verify

```bash
flutter run -d chrome                  # offline mock, no keys required
flutter test                          # all Dart tests
flutter analyze                       # must be 0 issues
npm run test:api                      # billing API units, no Redis or Stripe needed
bash scripts/build-web.sh             # assemble publish/: / and /app/
```

For live generation:

```bash
flutter run -d chrome \
  --dart-define=VALORIC_GENERATOR=cerebras \
  --dart-define=CEREBRAS_API_KEY=...
```

The API reads `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`,
`UPSTASH_REDIS_REST_URL` and `UPSTASH_REDIS_REST_TOKEN` from the environment.
Never commit them. `--dart-define` can override `VALORIC_API_URL` for native
builds; on web the API base is the page origin.

## Status — 2026-11-25

Branch `feature/continue`. Gates: `flutter test` → 210 pass, 1 skipped
(includes the slow emitted-project gate); `flutter analyze` → 0 issues;
`npm run test:api` → 11 pass.

Shipped: template gallery restored and exposed as the idle surface, deep link
fixed, license algebra, HTTP client, webhook mint, license and consume
endpoints, builder credit gate, buy sheet, success page, honest credit pricing,
Templates return, centered preview frame. The loop was driven in Chrome and
captured under `docs/mocks/2026-11-24-billable-loop/builder-*.png`.

Every emitted project passes `flutter pub get` and `flutter analyze`. The gate
is `flutter test --tags slow test/emit/analyzer_clean_test.dart` — 11 templates,
fresh temp dirs, 43s. Verified gate means the export compiles; it does not mean
a generated app was run on a device.

Not shipped: live Stripe + Upstash provisioning with a real purchase
(Task 10, owner-gated).

## Read next

- `docs/superpowers/plans/2026-11-24-billable-loop.md` — the exact remaining tasks and step-by-step gates
- `JOURNAL.md` — why each decision was made, including deviations from the plan
- `docs/BLUEPRINT.md` — the product formula
- `docs/ALMANACK.md` — the lenses used to pick what to build
- `CLAUDE.md` — kernel conventions and non-negotiables
