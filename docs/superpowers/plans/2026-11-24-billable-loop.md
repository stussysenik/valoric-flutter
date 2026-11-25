# Valoric Billable Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn `valoric-flutter` from a working builder into a product that takes money — a $9 credit pack that buys live AI generations, with an analyzer-clean Flutter zip as the deliverable.

**Architecture:** The Flutter web app stays the product surface. A new pure-Dart billing layer holds the license key and calls five Vercel serverless endpoints; those endpoints own Stripe signature verification and an Upstash Redis credit counter. No accounts, no sign-in, no user table — a license key is the identity. Credits are spent **after** a generation parses to `PApp`, so a refusal or a failed call costs the buyer nothing.

**Tech Stack:** Flutter 3.41 / Dart 3.9 · `shadcn_ui` + `mix` (existing) · `shared_preferences` (new, one dep) · Vercel serverless JS · Stripe `22.5.0` (existing) · Upstash Redis over REST (no SDK) · `node --test` for API units

**Spec:** `docs/mocks/2026-11-24-billable-loop/design.md` (the owner-reviewed surface) plus the verified baseline below. This plan is the ledger for the cycle; `openspec/changes/` keeps the long-horizon proposals and is not duplicated here.

---

## Context — what is actually true on disk (verified 2026-11-24)

| Claim | Reality | Evidence |
|---|---|---|
| 241 tests green | Was red; `templates.dart` deleted by `2aa9d09`, 2 test files failed to compile | `flutter test` → `+154 -2 ~1` before restore, `+182 ~1` after |
| 9 node kinds | 10: `NStack NText NButton NInput NEach NImg NGrid NScreen NPath NIf` | `lib/src/ir/ir.dart:403-475` |
| Convex backend | **No `convex/` directory exists.** `convex` is an unused npm dep | `ls convex` → absent; `grep -rn convex lib/` → none |
| Credits in app | **Zero** credit code in `lib/` | `grep -rn credit lib/` → none |
| Webhook mints | Verifies the signature, logs, returns 200, mints nothing | `api/stripe-webhook.js:45` |
| Webhook raw body | `bodyParser: false` but reads `req.body` → `undefined` at runtime | `api/stripe-webhook.js:29,69-73` |
| Export is gated | Ungated; `buildZip` takes an `App` and returns bytes | `lib/src/builder/project_export.dart:27-35` |
| Pricing is coherent | Landing sells $29/mo + $79/seat (seats, audit log, version history — none exist); API sells $9/10 credits | `web/landing.html:235-256` vs `api/create-checkout-session.js:21-38` |
| Deep link works | `initialPrompt` is computed and never passed anywhere | `lib/main.dart:47` (`unused_local_variable`) |
| Analyzer clean | 0 errors in shipped code; 3130 issues from `archive/` + `references/` are not excluded | `flutter analyze` |

```mermaid
flowchart LR
  subgraph web["Flutter web — /app/"]
    B[builder_screen] --> G{Generator seam}
    G -->|mock, free| M[offline templates]
    G -->|live, 1 credit| C[Cerebras]
    B --> L[billing layer<br/>license key + balance]
    B --> E[ProjectEmitter] --> Z[zip export]
  end
  subgraph vercel["Vercel serverless — /api/"]
    CO[create-checkout-session]
    WH[stripe-webhook]
    LI[license]
    CN[consume]
  end
  R[(Upstash Redis<br/>lic: ses: cred:)]
  S[Stripe Checkout] -->|checkout.session.completed| WH --> R
  CO --> S
  LI --> R
  CN --> R
  L --> LI
  L --> CN
  B --> CO
```

**The one product decision this plan locks:** the paid unit is a **live generation that parses**, not an export. Export stays free. Reasons: the marginal cost is the LLM call, the mock gallery is the trial, and "you only pay for an app that works" is a claim v0 and Lovable cannot make. Gating export would charge for a zip that costs nothing to produce.

---

## Global Constraints

- Dart SDK `^3.9.0`, Flutter `^3.41.0` — do not raise.
- Closed algebras only. New `Ty`/`Val`/`Expr`/`NodeKind` cases go in `lib/src/ir/ir.dart` as sealed variants; every `switch` stays exhaustive. No `dynamic`.
- Canonical JSON stays integer-only and byte-stable (`lib/src/canonical/`).
- `App`, nodes, cells, values stay immutable. `Write` is the only unit of change.
- No object holds hidden state. `UI = f(state)`.
- `flutter test` green and `flutter analyze` at 0 errors are the gate for every task.
- Exactly one new Flutter dependency: `shared_preferences`. One new npm dependency: none.
- Secrets come from env only: `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`, `CEREBRAS_API_KEY`. Never committed, never in `--dart-define` for secrets that bill.
- Package table is the single source of truth for prices and must be identical in `api/create-checkout-session.js` and `lib/src/billing/packages.dart`:
  `starter` 10 credits / 900¢ · `pro` 50 / 3900¢ · `team` 200 / 14900¢.
- Commits are `type(scope): three lowercase words`.

## Review Focus

Five failure modes the spec implies and no happy-path test covers. Each has a named test in the task that owns the code.

1. **Stripe redirects before the webhook lands.** The buyer lands on `/success` with no key minted yet. Expected: the page waits and then shows the key — never "payment failed". → Task 3 (`licenseForSession` returns `null` on 404) and Task 7 (poll with backoff, 30s ceiling).
2. **Stripe delivers the same event twice.** Expected: one key, credits unchanged. → Task 4 (idempotent mint by session id).
3. **Two tabs consume at the same moment.** Expected: never negative, exactly one succeeds at the last credit. → Task 4 (`consumeCredit` DECR/guard/INCR against a fake store).
4. **The generation fails or is refused after the user paid attention.** Expected: no credit charged. → Task 6 (charge only on `PApp`).
5. **The buyer clears browser storage.** Expected: the key is recoverable — shown on the success page and re-enterable in the app. → Task 6 (restore field) and Task 7 (key + copy on success).

---

### Task 1: Green the baseline and tell the truth in the docs

**Files:**
- Create: `lib/src/builder/templates.dart` (restore from `archive/src/builder/templates.dart`)
- Modify: `analysis_options.yaml` (exclude `archive/**`, `references/**`)
- Modify: `CLAUDE.md` (test count, node-kind count, layer table)
- Test: `test/builder/templates_floor_test.dart`, `test/builder/finished_app_flow_test.dart` (already exist, currently fail to compile)

**Interfaces:**
- Consumes: nothing.
- Produces: `class AppTemplate { final String id; final App Function() appBuilder; }` and `const List<AppTemplate> templateGallery` with ids `todo`, `expenses`, `store`, `chat`, `dashboard`, `settings`, `blog`, `portfolio`, `reading-list`, `landing`, `product-catalog`.

- [ ] **Step 1: Prove the failure**

Run: `flutter test test/builder/templates_floor_test.dart`
Expected: FAIL — `Error when reading 'lib/src/builder/templates.dart': No such file or directory`

- [ ] **Step 2: Restore the gallery**

```bash
cp archive/src/builder/templates.dart lib/src/builder/templates.dart
```

The archived copy differs from the pre-delete git blob and is the newer one (11 templates, `appBuilder` contract).

- [ ] **Step 3: Run the two suites**

Run: `flutter test test/builder/templates_floor_test.dart test/builder/finished_app_flow_test.dart`
Expected: PASS — 28 tests, `All tests passed!`

- [ ] **Step 4: Exclude the non-shipped trees from analysis**

Add to `analyzer.exclude` in `analysis_options.yaml`:

```yaml
    # Archived and vendored sources — not part of the shipped product (2026-11-24).
    - archive/**
    - references/**
```

- [ ] **Step 5: Run the full gate**

Run: `flutter test && flutter analyze`
Expected: `+182 ~1: All tests passed!` and `No issues found!`

- [ ] **Step 6: Correct `CLAUDE.md`**

Replace the stale numbers and rows with the measured ones: test count `182 (+1 skipped)`, node kinds `10` with `NPath` and `NIf` added to the table, and delete the `IDE`, `Design` and `Wizard` rows — `lib/src/builder/` holds only `builder_screen.dart` and the export files.

- [ ] **Step 7: Commit**

```bash
git add lib/src/builder/templates.dart analysis_options.yaml CLAUDE.md
git commit -m "fix(builder): restore template gallery"
```

---

### Task 2: The entitlement model, pure

**Files:**
- Create: `lib/src/billing/license.dart`
- Test: `test/billing/license_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `enum LicenseStatus { active, revoked, unknown }`
  - `class LicenseKey { static bool isValid(String raw); static String normalize(String raw); }`
  - `class CreditBalance { const CreditBalance({required int remaining, required LicenseStatus status}); bool get canGenerate; }`
  - `class License { const License({required String key, required CreditBalance balance}); }`

- [ ] **Step 1: Write the failing test**

```dart
// test/billing/license_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/billing/license.dart';

void main() {
  test('accepts a canonical key', () {
    expect(LicenseKey.isValid('VLR-7K3M-9QP2-XT4N'), isTrue);
  });

  test('rejects a wrong prefix, wrong length and ambiguous letters', () {
    expect(LicenseKey.isValid('ABC-7K3M-9QP2-XT4N'), isFalse);
    expect(LicenseKey.isValid('VLR-7K3M-9QP2'), isFalse);
    // Crockford base32 excludes I, L, O, U.
    expect(LicenseKey.isValid('VLR-IIII-OOOO-LLLL'), isFalse);
  });

  test('normalize trims, upper-cases and drops spaces', () {
    expect(LicenseKey.normalize('  vlr-7k3m-9qp2-xt4n '), 'VLR-7K3M-9QP2-XT4N');
  });

  test('zero credits cannot generate', () {
    const b = CreditBalance(remaining: 0, status: LicenseStatus.active);
    expect(b.canGenerate, isFalse);
  });

  test('a revoked license cannot generate even with credits', () {
    const b = CreditBalance(remaining: 50, status: LicenseStatus.revoked);
    expect(b.canGenerate, isFalse);
  });
}
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/billing/license_test.dart`
Expected: FAIL — `Error: Couldn't resolve the package 'valoric' ... license.dart`

- [ ] **Step 3: Implement `lib/src/billing/license.dart`**

`isValid` checks prefix `VLR`, three groups of four, and every character in the Crockford alphabet `0123456789ABCDEFGHJKMNPQRSTVWXYZ`. `normalize` trims, upper-cases and removes whitespace. `canGenerate` is `remaining > 0 && status == LicenseStatus.active`. All three are pure functions on `String` and `int` — no IO, no clock.

- [ ] **Step 4: Run it and watch it pass**

Run: `flutter test test/billing/license_test.dart`
Expected: PASS — 5 tests

- [ ] **Step 5: Commit**

```bash
git add lib/src/billing/license.dart test/billing/license_test.dart
git commit -m "feat(billing): add license algebra"
```

---

### Task 3: The billing client

**Files:**
- Create: `lib/src/billing/billing_client.dart`
- Create: `lib/src/billing/packages.dart`
- Test: `test/billing/billing_client_test.dart`

**Interfaces:**
- Consumes: `LicenseKey`, `CreditBalance`, `LicenseStatus` from Task 2.
- Produces:
  - `class CreditPackage { const CreditPackage({required String id, required String label, required int credits, required int priceCents}); }`
  - `const List<CreditPackage> creditPackages` — `starter`, `pro`, `team`
  - `class BillingClient { BillingClient({required Uri baseUrl, required http.Client http}); Future<Uri> createCheckout(String packageId); Future<String?> licenseForSession(String sessionId); Future<CreditBalance> balance(String key); Future<int> consume(String key); }`
  - `sealed class BillingFailure implements Exception` with `NetworkFailure`, `ServerFailure`, `InsufficientCredits`

- [ ] **Step 1: Write the failing test** (pattern: `test/ai/cerebras_generator_test.dart` uses `MockClient`)

```dart
// test/billing/billing_client_test.dart
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:valoric/src/billing/billing_client.dart';

BillingClient clientThat(http.Response Function(http.Request) respond) =>
    BillingClient(
      baseUrl: Uri.parse('https://valoric.test'),
      http: MockClient((r) async => respond(r)),
    );

void main() {
  test('createCheckout posts the package id and returns the hosted URL', () async {
    final c = clientThat((r) {
      expect(r.url.path, '/api/create-checkout-session');
      expect(jsonDecode(r.body)['packageId'], 'starter');
      return http.Response(jsonEncode({'url': 'https://checkout.stripe.test/x'}), 200);
    });
    expect(
      (await c.createCheckout('starter')).toString(),
      'https://checkout.stripe.test/x',
    );
  });

  test('licenseForSession returns null while the webhook is pending', () async {
    final c = clientThat((_) => http.Response('{"error":"pending"}', 404));
    expect(await c.licenseForSession('cs_test_1'), isNull);
  });

  test('consume returns the remaining credits', () async {
    final c = clientThat((_) => http.Response('{"remaining":9}', 200));
    expect(await c.consume('VLR-7K3M-9QP2-XT4N'), 9);
  });

  test('consume maps 402 to InsufficientCredits', () async {
    final c = clientThat((_) => http.Response('{"error":"no credits"}', 402));
    expect(() => c.consume('VLR-7K3M-9QP2-XT4N'), throwsA(isA<InsufficientCredits>()));
  });

  test('a 500 maps to ServerFailure, not a crash', () async {
    final c = clientThat((_) => http.Response('boom', 500));
    expect(() => c.balance('VLR-7K3M-9QP2-XT4N'), throwsA(isA<ServerFailure>()));
  });

  test('a socket error maps to NetworkFailure', () async {
    final c = BillingClient(
      baseUrl: Uri.parse('https://valoric.test'),
      http: MockClient((_) async => throw const SocketException('down')),
    );
    expect(() => c.balance('VLR-7K3M-9QP2-XT4N'), throwsA(isA<NetworkFailure>()));
  });
}
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/billing/billing_client_test.dart`
Expected: FAIL — `Error: Couldn't resolve the package 'valoric' ... billing_client.dart`

- [ ] **Step 3: Implement both files**

`packages.dart` mirrors the API table exactly (10/900, 50/3900, 200/14900). `BillingClient` sends JSON with `Content-Type: application/json`, decodes with `jsonDecode`, and funnels every non-2xx through one private `_fail(int status)` that returns `InsufficientCredits` for 402 and `ServerFailure` otherwise. Every request is wrapped so `SocketException` and `http.ClientException` become `NetworkFailure`. No retries in the client — the caller decides.

- [ ] **Step 4: Run it and watch it pass**

Run: `flutter test test/billing/billing_client_test.dart`
Expected: PASS — 6 tests

- [ ] **Step 5: Commit**

```bash
git add lib/src/billing/ test/billing/billing_client_test.dart
git commit -m "feat(billing): add http client"
```

---

### Task 4: The webhook mints a key

**Files:**
- Create: `api/_lib/redis.js`
- Create: `api/_lib/license.js`
- Create: `api/_lib/license.test.js`
- Modify: `api/stripe-webhook.js` (raw body, mint, idempotency)
- Modify: `package.json` (add `"test:api": "node --test api/"`)

**Interfaces:**
- Consumes: Stripe session metadata `{ package, credits }` from the existing checkout creator.
- Produces:
  - `redis(command, ...args) -> Promise<unknown>` — Upstash REST, no SDK
  - `newLicenseKey(bytes) -> string` — `VLR-XXXX-XXXX-XXXX`
  - `mintPayload({ email, credits, sessionId }) -> { email, credits, sessionId, created, status }`
  - `consumeCredit(redisFn, key) -> Promise<number>` — remaining, or `-1` when empty
  - `LICENSE_PREFIX = 'lic:'`, `CREDIT_PREFIX = 'cred:'`, `SESSION_PREFIX = 'ses:'`

- [ ] **Step 1: Write the failing test**

```js
// api/_lib/license.test.js
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { newLicenseKey, mintPayload, consumeCredit } from './license.js';

const fakeRedis = (seed = {}) => {
  const store = new Map(Object.entries(seed));
  const fn = async (cmd, key, ...rest) => {
    const n = Number(store.get(key) ?? 0);
    if (cmd === 'DECR') { store.set(key, String(n - 1)); return n - 1; }
    if (cmd === 'INCR') { store.set(key, String(n + 1)); return n + 1; }
    if (cmd === 'SET') { store.set(key, rest[0]); return 'OK'; }
    if (cmd === 'GET') return store.get(key) ?? null;
    throw new Error(`unexpected ${cmd}`);
  };
  return { fn, store };
};

test('license keys are unique, canonical and avoid ambiguous letters', () => {
  const seen = new Set();
  for (let i = 0; i < 1000; i++) {
    const k = newLicenseKey();
    assert.match(k, /^VLR-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$/);
    seen.add(k);
  }
  assert.equal(seen.size, 1000);
});

test('mint payload records the session for idempotency', () => {
  const p = mintPayload({ email: 'a@b.c', credits: 10, sessionId: 'cs_1' });
  assert.equal(p.credits, 10);
  assert.equal(p.status, 'active');
  assert.equal(p.sessionId, 'cs_1');
});

test('consume decrements and reports the remainder', async () => {
  const { fn } = fakeRedis({ 'cred:VLR-7K3M-9QP2-XT4N': '10' });
  assert.equal(await consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'), 9);
});

test('consume refuses at zero and leaves the counter untouched', async () => {
  const { fn, store } = fakeRedis({ 'cred:VLR-7K3M-9QP2-XT4N': '0' });
  assert.equal(await consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'), -1);
  assert.equal(store.get('cred:VLR-7K3M-9QP2-XT4N'), '0');
});

test('two consumes at the last credit: one wins, one is refused', async () => {
  const { fn, store } = fakeRedis({ 'cred:VLR-7K3M-9QP2-XT4N': '1' });
  const results = await Promise.all([
    consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'),
    consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'),
  ]);
  assert.deepEqual(results.sort((a, b) => a - b), [-1, 0]);
  assert.equal(store.get('cred:VLR-7K3M-9QP2-XT4N'), '0');
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `npm run test:api`
Expected: FAIL — `Cannot find module './license.js'`

- [ ] **Step 3: Implement `api/_lib/license.js` and `api/_lib/redis.js`**

`newLicenseKey` draws from `crypto.randomBytes` and maps to the Crockford alphabet `0123456789ABCDEFGHJKMNPQRSTVWXYZ`, skipping `I L O U`. `consumeCredit` does `DECR`, and on a negative result does `INCR` and returns `-1`; the compensation is self-healing if a request dies between the two. `redis.js` posts `[command, ...args]` to `UPSTASH_REDIS_REST_URL` with a bearer token and returns `result` from the JSON body.

- [ ] **Step 4: Run it and watch it pass**

Run: `npm run test:api`
Expected: PASS — 5 tests

- [ ] **Step 5: Rewrite the webhook**

Replace `api/stripe-webhook.js` body handling: export `const config = { api: { bodyParser: false } }` and read the raw stream into a `Buffer` before `stripe.webhooks.constructEvent`. On `checkout.session.completed`:

1. Read `event.data.object` → `id`, `customer_email`, `metadata.package`.
2. Look up `ses:<id>`; if present, return 200 immediately (duplicate delivery — Review Focus 2).
3. Generate a key, `SET lic:<key>` to `mintPayload(...)`, `SET ses:<id>` to the key, `SET cred:<key>` to `metadata.credits`.
4. Log the key id, never the key itself.

On `checkout.session.expired` do nothing. Unknown events return 200.

- [ ] **Step 6: Verify the duplicate path by hand**

Run: `node --test api/` then send the same fixture event twice through `stripe.webhooks.constructEvent` with a test secret.
Expected: one `lic:` key, one `ses:` entry, credits set once.

- [ ] **Step 7: Commit**

```bash
git add api/_lib/ api/stripe-webhook.js package.json
git commit -m "feat(api): mint credits on payment"
```

---

### Task 5: The spend and lookup endpoints

**Files:**
- Create: `api/license.js`
- Create: `api/consume.js`
- Test: `api/_lib/license.test.js` (extend with handler-level cases)

**Interfaces:**
- Consumes: `redis`, `consumeCredit`, `LICENSE_PREFIX`, `SESSION_PREFIX`, `CREDIT_PREFIX` from Task 4.
- Produces: `GET /api/license?session_id=cs_...` → `200 {key, credits}` or `404 {error:'pending'}`; `GET /api/license?key=VLR-...` → `200 {remaining, status}`; `POST /api/consume {key}` → `200 {remaining}` / `402 {error:'no credits'}` / `404 {error:'unknown key'}`.

- [ ] **Step 1: Write the failing test**

```js
// append to api/_lib/license.test.js
import { licenseHandler, consumeHandler } from './handlers.js';

test('license lookup reports pending before the webhook lands', async () => {
  const { fn } = fakeRedis();
  const res = await licenseHandler({ query: { session_id: 'cs_1' } }, fn);
  assert.equal(res.status, 404);
  assert.equal(res.body.error, 'pending');
});

test('consume rejects an unknown key with 404', async () => {
  const { fn } = fakeRedis();
  const res = await consumeHandler({ body: { key: 'VLR-7K3M-9QP2-XT4N' } }, fn);
  assert.equal(res.status, 404);
});
```

Extract the handler bodies into `api/_lib/handlers.js` taking `(req, redisFn)` and returning `{status, body}` so both are unit-testable without a socket; `api/license.js` and `api/consume.js` become thin adapters.

- [ ] **Step 2: Run it and watch it fail**

Run: `npm run test:api`
Expected: FAIL — `Cannot find module './handlers.js'`

- [ ] **Step 3: Implement**

`licenseHandler` resolves `session_id` through `ses:` then `lic:`; a missing `ses:` is 404 `pending`, not an error. `consumeHandler` checks `lic:` exists (404 otherwise), then calls `consumeCredit`; `-1` becomes 402. Both reject non-GET/POST with 405 and never echo the key in an error body.

- [ ] **Step 4: Run it and watch it pass**

Run: `npm run test:api`
Expected: PASS — 7 tests

- [ ] **Step 5: Commit**

```bash
git add api/license.js api/consume.js api/_lib/handlers.js api/_lib/license.test.js
git commit -m "feat(api): add license endpoints"
```

---

### Task 6: Wire credits into the builder

**Files:**
- Create: `lib/src/billing/credit_store.dart`
- Create: `lib/src/billing/credits_chip.dart`
- Create: `lib/src/billing/pricing_sheet.dart`
- Modify: `lib/src/builder/builder_screen.dart`
- Modify: `pubspec.yaml` (add `shared_preferences`)
- Test: `test/billing/builder_credits_test.dart`

**Interfaces:**
- Consumes: `BillingClient`, `creditPackages`, `LicenseKey`, `CreditBalance` (Tasks 2–3).
- Produces:
  - `class CreditStore { Future<String?> read(); Future<void> write(String key); Future<void> clear(); }` — `shared_preferences` behind an interface so tests inject a fake
  - `class CreditsChip extends StatelessWidget { const CreditsChip({required CreditBalance? balance, required VoidCallback onBuy}); }`
  - `Future<bool> showPricingSheet(BuildContext, {required BillingClient client})` — returns `true` when a checkout opened

- [ ] **Step 1: Write the failing test**

```dart
// test/billing/builder_credits_test.dart
testWidgets('free mode shows the mock chip and never charges', (tester) async {
  var consumed = 0;
  await tester.pumpWidget(_builder(consumed: () => consumed++));
  await tester.tap(find.text('Generate'));
  await tester.pumpAndSettle();
  expect(find.text('Free'), findsOneWidget);
  expect(consumed, 0);
});

testWidgets('a refusal does not charge', (tester) async {
  // MockGenerator returns a PRefusal for a prompt that breaks gate 1.
  await tester.enterText(find.byType(TextField).first, 'a app with with');
  await tester.tap(find.text('Generate'));
  await tester.pumpAndSettle();
  expect(charged, 0);
});

testWidgets('a parsed app charges exactly once', (tester) async {
  await tester.tap(find.text('Generate'));
  await tester.pumpAndSettle();
  expect(charged, 1);
});

testWidgets('a 402 opens the pricing sheet', (tester) async {
  await tester.tap(find.text('Generate'));
  await tester.pumpAndSettle();
  expect(find.text('Starter'), findsOneWidget);
});

testWidgets('a stored key is restored on launch', (tester) async {
  await tester.pumpWidget(_builder(storedKey: 'VLR-7K3M-9QP2-XT4N'));
  await tester.pumpAndSettle();
  expect(find.text('10'), findsOneWidget);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/billing/builder_credits_test.dart`
Expected: FAIL — `Error: Couldn't resolve ... credits_chip.dart`

- [ ] **Step 3: Implement the gate**

In `builder_screen.dart`, after `parseApp` returns `PApp` and before the preview renders, call `client.consume(key)` only when a key is present and the generator is live. `PRefusal` skips the call (Review Focus 4). `InsufficientCredits` opens the sheet instead of showing a generic error. The mock generator never calls `consume`.

- [ ] **Step 4: Implement the chip and the sheet**

Chip: balance and a `Buy` button; when no key, the label is `Free`. Sheet: the three `creditPackages` as rows with credits and price, a `Buy` per row that awaits `createCheckout` and launches the URL, and a `Restore` text field accepting a pasted key (Review Focus 5).

- [ ] **Step 5: Run it and watch it pass**

Run: `flutter test test/billing/ && flutter test && flutter analyze`
Expected: PASS — 5 new widget tests, full suite green, 0 issues

- [ ] **Step 6: Commit**

```bash
git add lib/src/billing/ lib/src/builder/builder_screen.dart pubspec.yaml pubspec.lock test/billing/
git commit -m "feat(builder): gate live generation"
```

---

### Task 7: Success page and honest pricing

**Files:**
- Create: `web/success.html`
- Modify: `scripts/build-web.sh` (copy `success.html` into `publish/`)
- Modify: `web/landing.html:215-265` (pricing table)

**Interfaces:**
- Consumes: `GET /api/license?session_id=`.
- Produces: a static page at `/success?session_id=...` that polls and shows the key.

- [ ] **Step 1: Write the page**

`success.html` reads `session_id` from the query string, calls `/api/license?session_id=` immediately, then retries at 1s, 2s, 4s, 8s, 15s (30s ceiling). Pending shows "Confirming payment…" with a spinner; success shows the key in a monospace field with a Copy button and the line "Paste this in Valoric → Buy credits → Restore"; exhaustion shows "Payment received. Your key is being issued — refresh in a minute." It never says "failed" for a 404 (Review Focus 1).

- [ ] **Step 2: Ship it**

Add `cp web/success.html publish/success.html` to `scripts/build-web.sh` next to the landing copy.

- [ ] **Step 3: Rewrite the pricing table**

Replace the `$29/mo` Pro and `$79/seat` Business rows with the three real packs, and keep one honest free row. The claims `5 seats`, `version history`, `audit log`, `approval workflow` must go — no code backs them. Target copy:

| Plan | Price | For | Includes |
|---|---|---|---|
| Free | $0 | Trying it | Full builder · offline mock · 11 templates · export any time |
| Starter | $9 | One app | 10 live generations · export any time |
| Pro | $39 | A few apps | 50 live generations · export any time |
| Team | $149 | An agency | 200 live generations · export any time |

- [ ] **Step 4: Visual proof**

Run: `bash scripts/build-web.sh && python3 -m http.server -d publish 8080`
Then screenshot `/` and `/success.html?session_id=cs_test_fake` at 1440×900 and attach both to the commit message thread. A static page with no screenshot is unverified.

- [ ] **Step 5: Commit**

```bash
git add web/success.html web/landing.html scripts/build-web.sh
git commit -m "feat(web): price real credit packs"
```

---

### Task 8: Prove the emitted source analyzes clean

**Files:**
- Create: `test/emit/analyzer_clean_test.dart`
- Create: `dart_test.yaml` (declare the `slow` tag; the file does not exist yet)

**Interfaces:**
- Consumes: `templateGallery` (Task 1), `ProjectEmitter(app).emit()` → `Map<String, String>`.
- Produces: nothing — this is the gate behind the word "verified".

- [x] **Step 1: Write the failing test**

```dart
// test/emit/analyzer_clean_test.dart
@Tags(['slow'])
library;

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/templates.dart';
import 'package:valoric/src/emit/project_emitter.dart';

void main() {
  test('every gallery template emits a project that analyzes clean', () async {
    final root = await Directory.systemTemp.createTemp('valoric-verify-');
    addTearDown(() => root.delete(recursive: true));

    for (final t in templateGallery) {
      final dir = Directory('${root.path}/${t.id}')..createSync(recursive: true);
      final files = ProjectEmitter(t.appBuilder()).emit();
      files.forEach((path, contents) {
        File('${dir.path}/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync(contents);
      });

      final pub = await Process.run('flutter', ['pub', 'get'], workingDirectory: dir.path);
      expect(pub.exitCode, 0, reason: '${t.id}: pub get failed\n${pub.stderr}');

      final res = await Process.run(
        'flutter', ['analyze', '--no-fatal-infos', '--no-fatal-warnings'],
        workingDirectory: dir.path,
      );
      expect(res.exitCode, 0, reason: '${t.id}: analyze failed\n${res.stdout}');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
```

- [x] **Step 2: Run it and watch it fail**

Run: `flutter test --tags slow test/emit/analyzer_clean_test.dart`
Expected: FAIL on at least one template — record which and why. The first failure is the finding; do not weaken the assertion to make it pass.

**Finding (2026-11-25):** `todo` failed `pub get`, exit 255, `Duplicate mapping
key` at pubspec line 14. A single scratch pass over all 11 emitted projects also
found literal `$1_$2` model filenames, duplicate `key` fields, and an
unescaped `$189` text literal in `product-catalog`.

- [x] **Step 3: Fix the emitter until it passes**

Each fix is in `lib/src/emit/project_emitter.dart` and must keep the file under its current 512 lines. If a template's dependencies differ (Riverpod vs BLoC), emit the matching `pubspec.yaml` from `architecture.packages` rather than adding both.

**Result:** `project_emitter.dart` is 511 lines. Dead model/pattern tracking was
removed; fixes were the single `flutter` YAML key, `replaceAllMapped` for the
snake-case separator, `key` filtered from record fields, and `$` escaping in
emitted strings. No dual dependency sets were needed.

- [x] **Step 4: Run it and watch it pass**

Run: `flutter test --tags slow test/emit/analyzer_clean_test.dart`
Expected: PASS — 11 templates, each `pub get` then `analyze` at exit 0

**Result (2026-11-25):** `+1: All tests passed!` in 43s.

- [x] **Step 5: Commit**

```bash
git add test/emit/analyzer_clean_test.dart dart_test.yaml lib/src/emit/project_emitter.dart
git commit -m "test(emit): verify generated projects"
```

**Result:** `2344cb3`. Five fast unit tests were added to
`test/emit/project_emitter_test.dart` in the same commit to pin each defect.

---

### Task 9: Fix the dead deep link

**Files:**
- Modify: `lib/main.dart:44-52`
- Modify: `lib/src/builder/builder_screen.dart` (accept `initialPrompt`)
- Test: `test/builder/deep_link_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `BuilderScreen({required Generator generator, String? initialPrompt})`.

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('an initial prompt seeds the rail', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: BuilderScreen(generator: const MockGenerator(), initialPrompt: 'a todo app'),
  ));
  await tester.pumpAndSettle();
  expect(find.text('a todo app'), findsOneWidget);
});
```

- [ ] **Step 2: Run it and watch it fail**

Run: `flutter test test/builder/deep_link_test.dart`
Expected: FAIL — `No named parameter with the name 'initialPrompt'`

- [ ] **Step 3: Thread the parameter**

`main.dart` passes the already-computed `initialPrompt` into `BuilderScreen`; the screen seeds its prompt controller from it in `initState`. Delete nothing else.

- [ ] **Step 4: Run it and watch it pass**

Run: `flutter test test/builder/deep_link_test.dart && flutter analyze`
Expected: PASS — 1 test, 0 issues (the `unused_local_variable` warning at `lib/main.dart:47` disappears)

- [ ] **Step 5: Commit**

```bash
git add lib/main.dart lib/src/builder/builder_screen.dart test/builder/deep_link_test.dart
git commit -m "fix(builder): seed prompt from url"
```

---

### Task 10: Provision, deploy, and prove one real purchase

**Owner gate — money.** This task is run by the owner, or by an agent only after an explicit yes in that turn.

**Files:**
- Modify: `.env.local` (local only, never committed — already dirty in `git status`)

- [ ] **Step 1: Create the two stores**

Upstash Redis (free tier): copy `UPSTASH_REDIS_REST_URL` and `UPSTASH_REDIS_REST_TOKEN`. Stripe test mode: copy `STRIPE_SECRET_KEY`, then create the webhook endpoint pointing at `https://<domain>/api/stripe-webhook` for `checkout.session.completed` and `checkout.session.expired`, and copy `STRIPE_WEBHOOK_SECRET`.

- [ ] **Step 2: Set the Vercel env vars and deploy**

```bash
vercel env add STRIPE_SECRET_KEY production
vercel env add STRIPE_WEBHOOK_SECRET production
vercel env add UPSTASH_REDIS_REST_URL production
vercel env add UPSTASH_REDIS_REST_TOKEN production
vercel --prod
```

- [ ] **Step 3: Buy a Starter pack in test mode**

Card `4242 4242 4242 4242`, any future expiry. Expected: redirect to `/success`, "Confirming payment…" for under two seconds, then a `VLR-` key.

- [ ] **Step 4: Prove the loop end to end**

Paste the key into Restore → the chip reads `10`. Generate with a live prompt → the chip reads `9`. Export → the zip opens and `flutter run` starts. Then replay the same Stripe event from the dashboard → the chip still reads `9`, and Redis holds exactly one `lic:` entry for that session.

- [ ] **Step 5: Record the result**

Append the measured numbers to `JOURNAL.md` and `DOCS.md` under `## Tasks`: pack bought, credits before and after, zip size, `flutter run` result.

- [ ] **Step 6: Commit**

```bash
git add JOURNAL.md DOCS.md
git commit -m "docs: record first paid loop"
```

---

## Self-Review

**Spec coverage.** Every line of `design.md`'s "Billable loop shown" maps to a task: generation burns a credit (6), refusal burns none (6), export stays free (6, deliberate deviation from the mock's "export is gated" — the reason is in Context), checkout → webhook → mint (4, 5, 7). The mock's agnostic-compiler answer is honoured: one target, `exportTo` deferred.

**Step scan.** Each step names one action with one checkable result. No step says "handle edge cases" or "add validation".

**Type consistency.** `consume` returns `int` in Dart and `{remaining}` over the wire in both Tasks 3 and 5. `CreditBalance.remaining` matches `cred:<key>`. `templateGallery` / `AppTemplate.appBuilder` are used identically in Tasks 1, 6 and 8.

**Review Focus.** All five have a named test: 1 → Task 3 + 7, 2 → Task 4 step 6, 3 → Task 4 test 5, 4 → Task 6 test 2, 5 → Task 6 step 4 + Task 7.

**Known gaps, named rather than hidden.** The Lua-free `DECR`/`INCR` compensation is atomic per command but not per transaction; a process killed between the two leaves a negative counter that the next call self-heals. Upstash is verified only in Task 10, not locally. The success page's polling is verified by screenshot, not by a unit test.

**Proportion.** Ten tasks, roughly one day of work each at the outer edge, ordered so Tasks 1–3 ship a green repo and a tested client before any server exists.
