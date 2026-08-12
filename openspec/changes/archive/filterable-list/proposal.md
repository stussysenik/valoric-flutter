# Filterable List — proposal

The `filter` λ is fully wired in eval (ir.dart:675) and gate-2 check (ir.dart:563): it
produces a `VList` via `keepItems`, its predicate can read a cell reactively (`XCell`,
ir.dart:569), and that `VList` is a valid `each` source (`_listOf`, eval.dart:656). But the
parser's `_readExpr` (parse.dart:395) routes *every* `fn` operand through `Ir.readFn`, and
`readFn` (ir.dart:1115) only knows the payload-less λs — so no parsed document can hold a
`filter`. It is the richest seam in the IR that is still unreachable from a generated app.

## Problem

There is no generated-app document whose `each` source is a *computed* list. Every existing
`each` reads an authored list cell directly; reactive filtering — the pattern behind
inbox search, product catalogs, Linear/Notion/Spotify-style facet lists — is absent. The
only thing missing is the parser: `filter` (and `sort`/`project`) carry a payload, so they
have no single-word wire form, and `_readExpr` has no payload path.

## Proposal

Two parts, one increment:

1. **Parser.** Extend `_readExpr`'s `fn` case with a payload-carrying branch that builds
   `XFn(FFilter(Pred(field, to)), of)` from a `{fn, of, field, to}` wire form — reusing the
   existing `_predOperand` gate-2 check rather than duplicating it. `sort`/`project` stay
   wire-form-less for now (no document needs them); `filter` is the seam worth opening.

2. **Document.** A `_filterList` mock: one authored list of records with a `category` field,
   one `filter`-derived cell whose predicate reads a `str` cell reactively, one `each` over
   that derived cell, and category buttons OUTSIDE the `each` (using `set`) that drive the
   predicate. A live `count()` badge re-evaluates on every selection — the feedback loop.

This is the first document whose `each` source is derived, the first that uses `filter`, and
the first reactive filter. It extends the proven reading-list/kanban `each`+count pattern to
a computed source.
