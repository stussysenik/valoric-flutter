# references/

Read-only competitive reference for the Valoric build. This folder is the
**product + data-paradigm library** — the source material for a Haxe-kernel +
Flutter-UI product competing at the paper.design tier, sold B2B (freemium +
managed-hosting SaaS).

## Contents

### Cloned repos (open-source — actual code)

| Path | Source | Size | Why it's here |
|------|--------|------|---------------|
| `onlook/` | [`onlook-dev/onlook`](https://github.com/onlook-dev/onlook) | 48M / 1290 TS/TSX | Visual code editor. The live analog of Valoric's generator/repair seam. Read its data model (`apps/`, `packages/`), not its UI. |
| `ervell/` | [`aredotna/ervell`](https://github.com/aredotna/ervell) | 38M / 2119 files | **are.na's actual front-end client.** The single most Valoric-relevant repo here — its channel/block data model is structurally identical to Valoric's IR. |
| `arena-js/` | [`ivangreene/arena-js`](https://github.com/ivangreene/arena-js) | 1.4M | are.na API wrapper — documents the channel/block/connect API schema in runnable code. |
| `mac.are.na/` | [`broskoski/mac.are.na`](https://github.com/broskoski/mac.are.na) | 1.6M | are.na channel→playlist — shows how blocks map to a concrete player view. |
| `GodSVG/` | [`MewPurPur/GodSVG`](https://github.com/MewPurPur/GodSVG) | 9.7M / 822 files | Open-source SVG editor (2694★). The reference for a full in-memory SVG DOM model — Valoric's vector import/export interchange layer. |
| `penpot/` | [`penpot/penpot`](https://github.com/penpot/penpot) | 483M / 6069 files | **Open-source Figma alternative** (MPL-2.0, Digital Public Good). The direct competitor analog — a collaborative design tool with boards, shapes, and design-system tokens. Read its data model for the "design surface" Valoric competes with. |
| `zed/` | [`zed-industries/zed`](https://github.com/zed-industries/zed) | 111M / Rust | **Multiplayer code editor** (Atom/Tree-sitter creators, GPUI/Rust). Reference for real-time collaborative editing, CRDT-based sync, and a high-performance canvas editor — the collaboration layer Valoric's ledger (`RtHistory`) needs to become multiplayer. |

### Analysis (closed-source products — data models captured, code not available)

| Path | Covers |
|------|--------|
| `paradigms.md` | **The load-bearing doc.** Captures each competitor's *data model* (the thing that gets ported to Haxe), the B2B angle, and the "steal this" insight. |

## The full reference set, clustered

| Cluster | References | Paradigm | Source status |
|---------|-----------|----------|---------------|
| Visual code editors | **onlook** | code-as-data, bidirectional edit, AI chat→action | **open** ✓ |
| Visual code editors | **zed** | multiplayer CRDT editor, GPUI/Rust, real-time collab | **open** ✓ |
| Visual curation / graph | **are.na** | channel/block graph — *the backbone, closest to Valoric's IR* | **open** ✓ (ervell + arena-js + mac.are.na) |
| Collaborative design | **penpot** | open-source Figma alt — boards, shapes, design tokens | **open** ✓ |
| Vector editing | **GodSVG** | SVG DOM tree = import/export interchange | **open** ✓ |
| Vector editing | **Boxy SVG** | SVG DOM tree | closed — captured in `paradigms.md` |
| Vector editing | **SVG Viewer** | view/convert/optimize SVG | closed — captured in `paradigms.md` |
| Asset/library mgmt | **Eagle** | asset + metadata + smart folders (saved queries) | closed — captured in `paradigms.md` |
| Asset/library mgmt | **SVGRepo** | vector library + CDN + licensing | closed — captured in `paradigms.md` |
| Visual curation | **Cosmos** | visual discovery boards | closed — captured in `paradigms.md` |
| Structured content + social | **Letterboxd** | canonical entity × user containers × action edges | closed — captured in `paradigms.md` |
| Structured content + social | **Goodreads** | canonical entity × shelves × reading progress | closed — captured in `paradigms.md` |

> 7 repos are open-source and cloned above: **onlook, ervell** (are.na's client),
> **arena-js, mac.are.na, GodSVG, penpot, zed**. The remaining products (Eagle,
> SVGRepo, Cosmos, Letterboxd, Goodreads, Boxy SVG, SVG Viewer) are closed-source
> commercial products with no public repo — their **data models** are captured in
> `paradigms.md`, and for `state = fold(ledger)` the data model *is* the spec.
> But be clear-eyed: that's reconstruction from behavior, not reading the source.
> Treat those as behavioral specs, not code forks.

## How to use this folder

1. Read `paradigms.md` first — it tells you *what matters* about each competitor.
2. For the data model closest to Valoric's IR, study **are.na's** channel/block
   graph (it's structurally identical to an ordered list of `NodeKind` nodes + `EdgeData`).
3. For the generator/repair-loop analog, read `onlook/`'s editor + AI pipeline.
4. When designing a new Valoric feature, ask: *which reference's data model does
   this map to?* Then port that model into the IR algebra (`lib/src/ir/ir.dart`).

---

## The north star (not in this folder, but the benchmark)

**paper.design** — the company we're competing with for funding. Collaborative
design/whiteboard tool. Valoric differentiates on *data*: an immutable,
time-traveled ledger (`RtHistory`) where every state is reproducible, every
action auditable — a B2B selling point paper.design can't match without a
rewrite. The references here give us the *features*; the Haxe kernel gives us
the *moat*.
