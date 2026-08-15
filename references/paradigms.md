# Competitive Reference — Product & Data Paradigms

> Read-only reference for the Valoric build. Goal: a Haxe-kernel + Flutter-UI
> product that competes at the paper.design tier — visual, collaborative,
> data-first — sold B2B (freemium + managed-hosting SaaS).
>
> **Why data paradigms, not feature lists.** Valoric's axiom is
> `state = fold(ledger)`. The kernel is a closed algebra of immutable data; the
> UI is a pure projection. So what matters about each competitor is *how it
> models its world as data* — that's what gets ported to Haxe. Features are a
> symptom of the data model; copy the model, the features follow.

---

## The reference set, clustered

### 1. Visual code editors (the canvas + generator seam)
| Ref | Stack | Core loop |
|-----|-------|-----------|
| **onlook** (`onlook-dev/onlook`, cloned) | Next.js + Electron + AI | Edit React apps visually; edits sync both ways with source code; AI chat mutates the tree. |

**Data paradigm — code-as-data, bidirectional.**
A project is a tree of *frames* (pages), each frame a tree of *elements*. Every
visual element maps 1:1 to a code location (file + range). The editor maintains
a live binding: drag a box → code updates; edit code → canvas updates. AI
operates on the same tree via a chat→action pipeline (insert, move, style,
delete). State is a CRDT-ish document synced to a local sandbox.

**Steal this for Valoric:** the *generator/repair loop*. onlook proves a visual
editor can be a code editor. Valoric already has the IR↔generator seam
(`system_prompt.dart` + Cerebras repair loop). The gap onlook exposes is the
*live visual binding* — drag-on-canvas → IR diff → re-emit. That's the B2B
"design tool" surface.

**B2B angle:** dev-tool seat licensing, design→code handoff for product teams.

---

### 2. Asset/library management (the organization layer)
| Ref | Stack | Core loop |
|-----|-------|-----------|
| **Eagle** (eagle.cool) | C++/Qt, local-first | Tag, folder, annotate, color-palette design assets; smart folders = saved filters. |
| **SVGRepo** (svgrepo.com) | Web marketplace | Search → filter by tag/license/format → download SVG/PNG → edit in-app. |

**Data paradigm — asset + metadata + smart containers.**
An *asset* is a file plus a flat metadata record (tags, colors, notes, rating,
dimensions, source URL). *Folders* are explicit trees; *smart folders* are
**saved queries** over metadata (tag:x AND color:y) — i.e. views, not copies.
This is the classic "library" model: canonical entities + user-defined
organization + query-driven views. SVGRepo adds a *license/format* dimension
and a CDN delivery layer (the SaaS bit).

**Steal this for Valoric:** smart folders = **derived cells**. In Valoric's IR,
a smart folder is just a `cell` whose `from` expression filters a list cell —
`state = fold(ledger)` makes query-views free. Eagle's annotation record maps to
a `TStruct`/metadata cell. This is the "design system asset library" surface.

**B2B angle:** team asset libraries, brand-asset management, shared design-system
tokens. Managed hosting = shared asset cloud.

---

### 3. Visual curation & knowledge graphs (the graph layer)
| Ref | Stack | Core loop |
|-----|-------|-----------|
| **are.na** (are.na) | Rails + React, "anti-social" | *Channels* are ordered lists of *blocks*; blocks are polymorphic (image, text, link, file). Connect ideas across channels. |

**Data paradigm — channel/block graph. The closest analog to Valoric's IR.**
A **channel** is an ordered list (a document). A **block** is a polymorphic
value: `Image | Text | Link | File | Attachment`. Channels connect to other
channels via shared blocks, forming a graph. There are no likes, no feeds, no
algorithm — just *connections*. Users collaborate by co-editing channels.

> This is the single most Valoric-relevant data model in the set. An are.na
> channel is structurally identical to a Valoric `NStack`/`NEach` document: an
> ordered list of polymorphic nodes, connected by edges, collaboratively edited.

**Steal this for Valoric:** the polymorphic block = Valoric's `NodeKind` sealed
sum. The channel = a `Cell` holding a `TList`. The cross-channel graph =
`EdgeData`. are.na *is* `state = fold(ledger)` with a React skin. Porting this
shape to Haxe is nearly mechanical — and it gives you a collaborative
"research & moodboard" product for free.

**B2B angle:** brand-strategy research, moodboards, competitive-intel boards,
creative briefs. are.na itself charges teams \$7/mo (the freemium proof).

---

### 4. Structured content + social curation (the entity + user-containers layer)
| Ref | Stack | Core loop |
|-----|-------|-----------|
| **Letterboxd** (letterboxd.com) | Rails + React | Films (canonical) + your actions (watch/rate/review/list) + friends' activity. |
| **Goodreads** (goodreads.com) | Rails | Books (canonical) + *shelves* (user-defined categories) + reading progress + reviews. |

**Data paradigm — canonical entity × user-generated containers × actions.**
Two distinct layers: (a) a **canonical entity graph** (film/book) with
structured metadata (cast, crew, year, genres) — shared, read-mostly; (b)
**user-owned containers** (Letterboxd *lists*, Goodreads *shelves*) that
reference entities by ID — writeable, user-scoped. Actions (watched, rated,
reviewed, shelved) are *edges* between a user and an entity, carrying payload
(rating, text, date). A list/shelf is a **manual query** (user picks members)
vs. a smart folder's **auto query**.

**Steal this for Valoric:** the entity + edge + container split. In IR terms:
entities = one `TStruct` cell per type; actions = edges (`src=user, fn=rate,
dst=film, slot=rating`); lists/shelves = list cells built from `push` actions.
This is the model for *any* structured-content B2B app — product catalogs,
content libraries, CRM-lite, learning paths. The "social feed" is just a
fold over friends' action edges.

**B2B angle:** content libraries, training catalogs, product-showcase sites.
Goodreads/Amazon proves the entity-graph + recommendation lock-in.

---

### 5. Vector editing (the render/interchange layer)
| Ref | Stack | Core loop |
|-----|-------|-----------|
| **Boxy SVG** (boxy-svg.com) | JS, browser-native SVG DOM | Full SVG editor: shapes, path ops, gradients, filters, layers, export. |
| **GodSVG** (godsvg.com) | Open-ish, lightweight | Simpler SVG edit/optimize UI. |
| **SVG Viewer** (svgviewer.dev) | Web tool | View → convert → optimize → export SVG. |

**Data paradigm — SVG document = element tree + presentation attributes.**
An SVG doc is a tree of *elements* (`rect`, `path`, `g`, `text`, …), each
carrying geometry + a flat map of *presentation attributes* (fill, stroke,
opacity, transform). Layers = `g` groups. Path ops (boolean, simplify) are
pure transforms on path-data strings. Export = serialize the tree (optionally
optimized: round numbers, collapse groups, remove editors).

**Steal this for Valoric:** SVG is the *interchange format* between the Haxe
kernel and the outside world. Valoric's IR already emits Flutter widgets; an
SVG emit path makes every generated app export to a portable, editable vector
format — and import from Figma/Sketch/icon libraries. Boxy SVG is the
reference for what a *full* SVG DOM model looks like in memory. For B2B, SVG
export = "your design system, as vectors, versioned."

**B2B angle:** design-system delivery (tokens + icons + components as SVG),
brand-asset pipelines.

---

## Synthesis — the Valoric product shape

The references converge on one architecture. A Valoric document is:

```
Document (channel/screen)
  └── ordered list of polymorphic blocks (NodeKind sealed sum)
        ├── each block is a typed cell (TStruct / TList / TStr / TInt)
        ├── blocks connect via edges (EdgeData) → the are.na graph
        └── blocks organize into user containers (lists/shelves = manual queries)
              and smart folders (derived cells = auto queries)
```

Read that against the references and it's the **union of their data models**:
- from **onlook**: the visual↔code generator seam + AI repair loop.
- from **Eagle/SVGRepo**: asset library + smart-folder derived cells + CDN delivery.
- from **are.na**: the channel/block graph — the backbone. `state = fold(ledger)` already *is* this.
- from **Letterboxd/Goodreads**: canonical entities + action edges + user containers.
- from **Boxy SVG**: SVG as import/export interchange.

### The B2B product, stated as data
A team **workspace** holds **documents** (channels). Documents are collaborative
CRDT-ish ledgers (`state = fold(ledger)`). A **library** holds canonical
**entities** (assets, tokens, components) with metadata. **Views** (smart
folders / derived cells) are live queries over libraries + documents.
**Actions** (edges) capture who did what, when. **Export** serializes any
document to Flutter, SVG, or IR JSON.

### Go-to-market (the freemium + managed-hosting SaaS)
- **Free tier:** individual, public documents, local+cloud sync. (are.na model.)
- **Team seat (\$12–25/seat/mo):** private workspaces, shared libraries,
  role-based access, version history. (Figma/Notion model.)
- **Managed hosting (the SaaS margin):** single-tenant deployment, SSO/SAML,
  audit log, SLA, bring-your-own-cloud. This is where B2B pays — and where
  Valoric's *immutable ledger* is a selling point (complete audit trail by
  construction, time-travel already built in via `RtHistory`).

---

## What to read first (in the cloned `onlook/`)
Focus on the data model, not the UI:
1. `app/src/Models/` — the document/element/frame tree (the analog of `ir.dart`).
2. `app/src/Editor/` — how a visual edit becomes a tree mutation (the analog of the generator seam).
3. `app/src/Editor/AI/` — the chat→action pipeline (closest live analog of Valoric's repair loop).
4. `packages/` for the sync/CRDT layer (the analog of what `RtHistory` + a sync engine would be).
