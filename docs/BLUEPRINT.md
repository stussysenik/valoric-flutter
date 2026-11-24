# Blueprint — the product formula

2026-11-24. Derived from 252 repos, 231 owned, 33 ports of one idea, 7 rewrites
of one app, one live payment loop. This is the operating rule; the plan in
`docs/superpowers/plans/2026-11-24-billable-loop.md` is its first application.

## The intrinsics

1. **Specificity** — a product is for one named person or it is for nobody.
2. **Delta** — value is a measurable before/after in their day, not a feature.
3. **Repetition** — a product exists only when the same person returns unprompted.
4. **Verifiability** — trust lives in the artifact, not in the pitch.
5. **Bounded shell** — the UI can multiply a product by at most 1. It cannot create one.
6. **Cost asymmetry** — price sits between what their alternative costs them and what keeping the promise costs you.

## The formula

```
P = N × Δ × R × S
```

- `N` — named person. Binary: 0 or 1. A market is 0. A name is 1.
- `Δ` — the shrink in their day, stated with a before and an after.
- `R` — unprompted return. Binary: 0 or 1.
- `S` — shell quality, bounded `0 ≤ S ≤ 1`.

It is **multiplicative, not additive**. If `N = 0` or `R = 0`, then `P = 0`,
and no amount of `S` changes that. That is the maths of the portfolio: 252
shells with no named person and no second sale multiply to zero. Shell velocity
is a sunk cost, not a moat — it is high and it is capped at 1.

## Pricing

```
access  when marginal cost of keeping the promise ≈ 0
per unit when marginal cost > 0 for each keep
price ≤ their alternative cost − their switching cost
price > your marginal cost of the keep
```

## The blueprint — six steps, each with a kill gate

1. **Write `N`** — one name, one problem. Kill if you cannot name a person.
2. **Write `Δ` in their words** — before number, after number. Kill if there is no number.
3. **Build the smallest shell that produces `Δ` once.** Cap: one day. Stop when it works for that person.
4. **Ask for `R`** — do they come back without being asked? Kill if no. This is the gate almost every repo in the portfolio failed.
5. **Only now build the substrate** — the check, the proof, the portability. Before step 4 it is cost, not asset.
6. **Price** in the window between their alternative and your marginal cost.

## Where the strongest substrates sit

- `valoric-flutter` — closed IR, g1/g2 refusal, analyzer-clean export
- `sentence-selection-expo` — hash-checked citation, no prose fallback
- `ghost-tracks-expo-js` — geometry grader over real streets
- `breakdex-flutter` — dance rubric and conformance tests
- `reaper-mcp` — musical-intent compiler into a DAW

All five have `S` and a substrate. None has a demonstrated `N × R`. That is the
whole gap.

## The one-line rule

**Shrink a problem, not a stack.**
