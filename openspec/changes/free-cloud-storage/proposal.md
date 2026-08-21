# Proposal: free-cloud-storage

## Why

The product already gives every new user **3 free generation credits** — but the projects they generate live in `localStorage` only, locked to one browser, gone on clear. That makes the free trial hollow: you can generate an app but can't access it from another device, and a single browser wipe loses everything. Every competitor in this space (Lovable, Replit, Bolt) ships cloud project storage as table stakes. This change adds free cloud storage as the persistence complement to free credits: credits are for *generation*, storage is for *keeping*.

**Why now:** The `projects` table already exists in Convex (org-linked), the `ProjectStore` already manages local persistence, and `saveIrJson` already writes IR to the cloud. The infrastructure is half-built; this change completes it for the free tier.

## What Changes

- **Cloud project save for all signed-in users.** When signed in, projects sync to Convex as the source of truth; `localStorage` becomes an offline cache. Signed-out users keep existing local-only behavior.
- **Free-tier storage quota.** Free users get 10 cloud projects — enough to be useful, not enough to replace upgrading. Pro gets unlimited.
- **Cross-device project access.** Sign in on any device, see your projects. No export/import dance.
- **Offline-first sync.** `ProjectStore` writes locally first, syncs to cloud when connectivity allows. Conflicts resolved by `updatedAt` (last-write-wins).
- **Projects screen shows cloud projects.** The existing `projects_screen.dart` renders cloud projects when signed in, local projects when signed out, with a clear indicator of which is which.
- **Quota enforcement on save.** The server rejects cloud saves beyond the free tier limit and returns a clear error the client surfaces as an "Upgrade to Pro" prompt.

## Capabilities

### New Capabilities
- `cloud-project-storage`: Save/load/sync projects to Convex cloud as source of truth when signed in; offline-first with last-write-wins conflict resolution; free-tier quota enforcement.
- `cross-device-access`: Projects available on any device when signed in; automatic sync on sign-in.

### Modified Capabilities
None — additive only. The existing `credit-gating`, `pro-tier`, and `builder-surface` specs don't change; free storage is a new capability layered alongside them.

## Impact

- **Affected code:**
  - `lib/src/builder/project_store.dart` — add cloud sync layer; local remains offline cache
  - `lib/src/builder/projects_screen.dart` — render cloud projects with sync status indicator
  - `lib/src/builder/builder_screen.dart` — auto-save to cloud after generation when signed in
  - `lib/src/cloud/convex_client.dart` — add `listCloudProjects`, `saveCloudProject`, `deleteCloudProject`
  - `convex/schema.ts` — add `cloudProjects` table (user-linked, not org-linked) with `updatedAt` for sync
  - `convex/cloud_projects.ts` — new module: CRUD + quota enforcement (free = 10 projects)
  - `convex/orgs.ts` — extend `saveIrJson` to respect quota
- **New dependencies:** None. Convex already deployed; no new packages.
- **Data migration:** None. New `cloudProjects` table; existing `projects` table (org-linked) is untouched.
- **Revenue impact:** Free storage makes the free tier sticky (projects accumulate → switching cost). Quota → Pro conversion path. Complements credit revenue; doesn't replace it.
- **Breaking changes:** None. Signed-out behavior is unchanged.
