## Context

The product currently gives users **3 free generation credits** but no cloud persistence. Projects live in `localStorage` only (`ProjectStore` + `persistence_web.dart`), locked to one browser. The Convex `projects` table exists but is org-linked (B2B SaaS track) — individual signed-in users have no cloud storage. This leaves a gap: you can generate an app for free, but you can't access it from another device, and a browser wipe loses everything.

Every competitor (Lovable, Replit, Bolt) ships cloud project storage as baseline. The `ConvexClient` already wraps the Convex REST API, `saveIrJson` already writes IR to the cloud, and the `Project` model already serializes to JSON. This change adds a **user-linked** cloud storage layer with a free-tier quota, offline-first sync, and cross-device access.

**Stakeholders:** Free-tier users (need persistence), Pro users (unlimited storage as a perk), the product team (storage quota → Pro conversion path).

**Current data flow:**
```
builder_screen ──▶ ProjectStore ──▶ persistence_web (localStorage)
                              ──▶ persistence_stub (memory, non-web)
```

**Target data flow:**
```
builder_screen ──▶ ProjectStore ──▶ localStorage (offline cache, always first)
       │                              │
       │                              ▼ (debounced sync)
       │                         Convex cloudProjects (source of truth)
       ▼
  ConvexClient ──▶ cloudProjects.ts (CRUD + quota)
```

## Goals / Non-Goals

**Goals:**
- Cloud project save/load for all signed-in users (free + Pro)
- Free-tier quota: 10 cloud projects; Pro: unlimited
- Offline-first: localStorage write is immediate; cloud sync is async and debounced
- Cross-device access: sign in anywhere, see your projects
- Sync-on-sign-in: local-only projects upload when user signs in
- Last-write-wins conflict resolution (simple, no merge UI)

**Non-Goals:**
- Real-time collaborative editing (multi-user same project simultaneously)
- Version history / branching for stored projects (that's the `time-travel-versions` spec, scoped per-session)
- Migration of existing org-linked `projects` table (separate concern; `cloudProjects` is additive)
- File attachments, binary assets, or storage beyond IR JSON (projects are small — IR + metadata)
- Complex CRDT or operational-transform merge (last-write-wins only)

## Decisions

### D1 — Separate `cloudProjects` table (not reuse org-linked `projects`)

**Decision:** Create a new `cloudProjects` table keyed by `userId` + client-generated `projectId`. Do not reuse the existing org-linked `projects` table.

**Rationale:** The org-linked `projects` table is part of the B2B SaaS track (`organizations` → `members` → `projects`). Mixing individual-user cloud projects into it would couple two different lifecycles (org provisioning vs. individual sign-in) and complicate quota enforcement. A separate table keeps the free/premium individual track cleanly separated from the B2B track.

**Alternatives considered:**
- Reuse `projects` table, add nullable `userId` → rejected: mixes org and individual lifecycles; org ID is required in current schema
- Add `cloudProjects` as a flag on `projects` → rejected: same table, same coupling problem

### D2 — Offline-first with debounced cloud sync

**Decision:** `ProjectStore` writes to localStorage immediately on every mutation, then debounces cloud writes (500ms quiet period). The UI never waits for cloud confirmation. If offline, the project is marked "pending sync" and synced on reconnect.

**Rationale:** The builder must feel instant. Cloud writes have 50-200ms latency; blocking the UI on every keystroke would make editing feel sluggish. Offline-first means the app works on a plane, then syncs when you land. The 500ms debounce prevents mutation storms during rapid editing.

**Alternatives considered:**
- Write-through (local + cloud in same call) → rejected: latency on every save; offline breaks entirely
- Periodic sync (every 30s) → rejected: risk of data loss if tab closes; debounce is simpler and more responsive
- Optimistic UI with rollback on failure → rejected: adds complexity; last-write-wins means conflicts are rare

### D3 — Last-write-wins conflict resolution

**Decision:** Conflicts between devices are resolved by `updatedAt` timestamp. The later write wins; the earlier is silently overwritten.

**Rationale:** This is the simplest correct-enough strategy for v1. Most users edit from one device at a time. When they switch devices, the cloud version is typically newer. The cost of a complex merge UI (CRDT, diff display) exceeds the benefit for IR documents that are cheap to regenerate (credits are the scarce resource, not the IR).

**Alternatives considered:**
- CRDT / operational transform → rejected: massive complexity for a builder where regeneration is cheap
- Manual conflict resolution UI → rejected: v1 scope; revisit if data shows frequent multi-device edits
- First-write-wins with conflict marker → rejected: worse UX (newer edits silently dropped)

### D4 — Server-authoritative quota enforcement

**Decision:** Quota (10 projects for free tier) is checked server-side in a Convex mutation before insert. The client does an optimistic check for UX responsiveness, but the server is authoritative.

**Rationale:** Client-only quota can be bypassed (dev tools, stale cache). Server-authoritative enforcement is the only correct approach. The optimistic client check prevents most over-quota attempts from even being sent; the server catches the edge cases.

**Alternatives considered:**
- Client-only quota → rejected: trivially bypassed
- Database trigger / check constraint → rejected: Convex doesn't support check constraints; mutation logic is the right place

### D5 — Sync-on-sign-in uploads local-only projects

**Decision:** When a user signs in, any local-only projects (created while signed out) are uploaded to `cloudProjects` as part of the sign-in flow, up to the free-tier quota. If quota is exceeded, the most recent projects (by `updatedAt`) are uploaded first.

**Rationale:** Users often try the product before signing in. Without sync-on-sign-in, those pre-sign-in projects would remain local-only forever, defeating the purpose of cloud storage. Uploading on sign-in is the moment the user explicitly opts into cloud persistence.

**Alternatives considered:**
- Never upload pre-sign-in projects → rejected: those projects are "trapped" locally; bad UX
- Upload silently in background → rejected: sign-in is the natural consent point; uploading during anonymous use is unexpected

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| Sync conflict causes data loss (older edit overwrites newer) | `updatedAt` is set client-side at edit time; clock skew is rare for same-user multi-device; regenerate is cheap |
| Convex free tier limits (storage, bandwidth) at scale | Monitor usage; `cloudProjects` stores small JSON (IR + metadata); migrate to dedicated deployment before hitting limits |
| Sign-in upload storms (user has 50+ local projects) | Upload in batches of 5 with delay; respect quota; inform user of partial upload |
| localStorage cleared before sign-in | Data loss is unavoidable without sign-in; UI warns "Sign in to back up your projects" |
| Debounced sync loses data if tab closes within 500ms | Acceptable risk: 500ms window is tiny; generation (the expensive operation) triggers an immediate sync, not debounced |
| Two free features (credits + storage) dilute the "pay for Pro" message | Positioning: credits = "generate more", storage = "keep what you build". Both create switching costs that drive Pro conversion |

## Migration Plan

1. **New table, no migration.** `cloudProjects` is additive. Existing org-linked `projects` table is untouched. No data migration required.
2. **Feature flag.** Cloud sync is gated behind the user being signed in. Signed-out users see zero behavior change. The sync layer is transparent to existing local-only flow.
3. **Gradual rollout.** Existing signed-in users (with no cloud projects) start with an empty cloud list. Next save populates it. No bulk migration of localStorage → cloud (that happens lazily on next edit, or explicitly on next sign-in).
4. **Rollback.** Remove cloud sync calls from `ProjectStore`; the app reverts to local-only. Cloud data is retained but unused until re-enabled.

## Open Questions

- **Q1:** Should the 500ms debounce be configurable or hardcoded? → Hardcoded for v1; revisit if user feedback indicates issues.
- **Q2:** What happens to cloud projects when a user deletes their account? → Cascade delete `cloudProjects` by `userId`. Implementation detail for the account-deletion task (not this change).
- **Q3:** Should we show a "storage full" warning before the user hits 100% quota? → Show at 80% (8 projects): "8/10 projects used — upgrade to Pro for unlimited."
