## Proposal: Generated-app design system

The builder chrome is now polished (prior increment). But the thing the user actually
came for — the *generated app* — still renders as flat, default-Material widgets. The
emit target (`emit.dart`) explicitly defers "the full cssOf/token-table algebra," and the
result is a generated landing page that reads as a wireframe, not a designed product.

This increment gives the generated app its own cohesive visual identity:

1. A light theme seeded from the existing paint palette, wrapped around every generated
   app, so ripples, focus rings, input borders and button states inherit one palette
   instead of the default Material blue.
2. Inputs that honor the node's own `border` + `radius` style instead of a hardcoded
   `OutlineInputBorder`.
3. Buttons that render as intentional filled / ghost variants driven by the style
   algebra, with feedback, rather than a bare `InkWell`.

The kernel and IR grammar are untouched. The mock documents are untouched. Only the
emit target's *read surface* changes — how styled nodes paint.

### Non-goals

- No new IR features, node kinds, or grammar changes.
- No new dependencies.
- Not a full design-system token refactor of the paint tables (those already work); this is
  the theme + control layer on top of them.
