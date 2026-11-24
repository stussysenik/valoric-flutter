# Billable loop mock — 2026-11-24

Target: desktop web, light base. The depicted product renders on its own dark
surface; that is a variant, not a second theme. Controls are pointer-driven;
no gestures, no mobile breakpoints in this mock.

Ratio: **60/30/10** — 60 preview (the work), 30 controls (prompt, emit target,
packages), 10 state. State is a right rail so all six stages stay visible at
once while the work keeps the centre.

Tokens come from `web/landing.css:7-38` — monochrome alpha ladder, one green
state colour (`--live: #1a7f37`), Inter + JetBrains Mono, 6/8/10px radii.
Chrome type 9–13px, 8px gutters, 1px hairlines. Colour marks state only.

Zones are clickable breakdowns. Toggle **Wireframe** to name each region's role
and invariant on the live surface.

## Billable loop shown

1. Generate burns one credit and walks prompt → IR JSON → g1/g2 → fold → emit
2. Gate refusal burns no credit and emits no widget — honest error state
3. Export is the credit-gated step; the document is unchanged by billing
4. Hosted checkout → `checkout.session.completed` → Convex credit mint → allowance

The break this mock exposes is `api/stripe-webhook.js:45`: payment succeeds and
the `TODO` never mints credits. No webhook mint, no billable loop.

## Design answer — agnostic compiler

Make the compiler agnostic in **shape**, not in **first sale**.

- `lib/src/emit/emit.dart` is already a seam; the IR is target-neutral by
  construction (`lib/src/ir/ir.dart`). Four targets are a boundary growth, not
  a rewrite — scale lives in the design, not the diff.
- Sell one target (Flutter) with the verified-IR story. Add React / SwiftUI /
  Compose when a paying customer names one. A compatibility matrix with no
  second buyer is cost before revenue.
- Charge per target, not per language. The unit of value is a verified emit,
  not a parser for every source language. "Plug in any language" is a plugin
  story for later; the first product is "any frontend from one verified IR".

Rejected: building four emitters before a second buyer, and selling prompt
packs (the 145k-star system-prompts repo proves prompts are free).
