# Proposal: Dynamic Drag-and-Drop Builder

## The grilling (premortem)

The builder UI is static, dummy, nothing generates — the user said it
themselves. The mock generator *does* produce IR (11 templates), but the
surface feels dead: click a component and it only inserts a prompt snippet
that an LLM might act on later. The user never sees their action land in the
app. That is the gap between a demo and a product.

Three conflicts resolved going in:

1. **Spec D1 (prompt-first) vs. user directive (drag-first).** Drag-and-drop
   wins. The prompt box becomes "describe to refine," the secondary input.
   Reason: the user explicitly demoted prompt-first and the sellable surface
   for B2B is "I dragged this and it appeared" — not "I typed and waited."
2. **Revenue (Stripe) is empty.** `convex/stripe.ts` is a blank file. No UI
   earns a dollar until that closes. But a dead UI can't validate *anything*,
   so the surface must move first. Revenue is the next modular slice.
3. **"10k/mo" is a wish without a closed loop.** Honest scope for this change:
   make the builder *dynamic and generating-by-dragging*. That is the thing a
   paying user judges. Revenue, deploy, gallery are sequenced after.

## What we build

A single minimalist essentialist builder surface where **drag is the primary
build act**:

- Drag a component from the palette → it lands in the live app instantly,
  re-evals through the real IR → eval → emit pipeline, renders with motion.
- The canvas is honest: empty state is designed (not a fake success), the
  generated app is the hero, every action is visible.
- Real copy — the sentences the user reads are written, not lorem ipsum.
  The reading experience *is* the product.
- B2B framing: the default surface reads like a tool a team buys.
- Dropped buttons bind a real counter cell, so the app is interactive the
  moment it's built — the "dynamic" proof.

## What we don't build (this slice)

- Stripe / checkout / credits (next slice — revenue path).
- Deploy pipeline / CDN (next slice).
- App gallery (next slice).
- Prompt-first generation flow (demoted; the existing `_generate()` stays
  as a "refine" affordance, not the default).

## Hypothesis

If dragging a component makes it appear live in under a second, with motion
and real copy, the builder stops feeling like a demo and starts feeling like
a product a B2B team would pay to use. That perception shift is the
precondition for every revenue slice after it.
