## 1. Backend — Convex schema + cloud projects module

- [ ] 1.1 Add `cloudProjects` table to `convex/schema.ts` with fields: `userId`, `projectId` (string, client-generated), `name`, `prompt`, `irJson`, `designSystem`, `createdAt`, `updatedAt`. Add indexes: `by_user` on `userId`, `by_user_project` on `userId` + `projectId`.
- [ ] 1.2 Create `convex/cloud_projects.ts` with: `list` (query, by userId), `save` (mutation, with quota enforcement for free tier — count existing, reject if >= 10), `remove` (mutation, by userId + projectId), `getQuota` (query, returns `{ used: number, limit: number, isPro: boolean }`).
- [ ] 1.3 Add `save` mutation logic: check user's plan (free vs Pro). Free tier: count user's cloudProjects; if >= 10 throw `"Storage full"`. Pro: no limit. Insert or update (upsert by userId + projectId).
- [ ] 1.4 Deploy Convex schema + functions to dev deployment. Verify table creation and index builds.

## 2. Client — ConvexClient extensions

- [ ] 2.1 Add `listCloudProjects(userId)` to `ConvexClient` — calls `cloud_projects:list`, returns `List<Map<String, dynamic>>`.
- [ ] 2.2 Add `saveCloudProject({ userId, projectId, name, prompt, irJson, designSystem })` to `ConvexClient` — calls `cloud_projects:save`. Throws `CloudStorageFullException` (custom) on quota exceeded.
- [ ] 2.3 Add `deleteCloudProject({ userId, projectId })` to `ConvexClient` — calls `cloud_projects:remove`.
- [ ] 2.4 Add `getStorageQuota(userId)` to `ConvexClient` — calls `cloud_projects:getQuota`.

## 3. ProjectStore sync layer

- [ ] 3.1 Add `CloudSyncStatus` enum to `project_store.dart`: `synced`, `syncing`, `pending`, `failed`.
- [ ] 3.2 Extend `Project` model with optional `syncStatus` field (defaults to `synced`). Add to `toJson`/`fromJson` and `copyWith`.
- [ ] 3.3 Add `ProjectStore.cloudSyncEnabled` flag (true when signed in). Add `setSignedIn(userId)` / `setSignedOut()` methods to toggle it.
- [ ] 3.4 Implement `ProjectStore._syncToCloud(project)`: if cloud sync enabled, mark project as `syncing`, call `ConvexClient.saveCloudProject`, on success mark `synced`, on failure mark `failed`.
- [ ] 3.5 Implement debounced sync: after local save, schedule cloud sync with 500ms debounce. Generation and explicit saves skip debounce (immediate). Wire into existing `create`, `update`, `remove` methods.
- [ ] 3.6 Implement `ProjectStore.syncLocalProjectsOnSignIn(userId)`: get all local-only projects (syncStatus == null or `pending`), upload each via `saveCloudProject` in batches of 5. Handle quota exceeded by uploading most recent first, stop when quota reached, return count uploaded and count skipped.
- [ ] 3.7 Implement `ProjectStore.loadCloudProjects(userId)`: fetch from Convex, merge into local store (cloud `updatedAt` wins on conflict). Handle offline: skip cloud load, keep local.

## 4. Builder screen integration

- [ ] 4.1 In `builder_screen.dart`, after successful generation: if signed in, trigger immediate cloud save (not debounced). Wire into existing `_addOutputToProject` or equivalent save path.
- [ ] 4.2 On sign-in (existing `sign_in_gate` flow): call `ProjectStore.syncLocalProjectsOnSignIn` and `ProjectStore.loadCloudProjects`. Show toast: "X projects backed up to cloud" or "Sign in to back up your projects" if first time.
- [ ] 4.3 On sign-out: call `ProjectStore.setSignedOut()`. Cloud sync stops. Existing local projects remain.
- [ ] 4.4 Add quota-exceeded handling: catch `CloudStorageFullException`, show inline prompt "Storage full — upgrade to Pro for unlimited projects" with "Upgrade" button (reuse existing buy-credits sheet navigation or Pro upsell).

## 5. Projects screen UI

- [ ] 5.1 Update `projects_screen.dart` to show cloud sync status indicator on each project card: synced (cloud icon), syncing (spinner), pending (cloud-off icon), failed (warning icon with retry).
- [ ] 5.2 Add storage quota bar at top of projects screen for free tier: "X / 10 projects used" with progress bar. At 80%+ show upgrade prompt. Hide for Pro users.
- [ ] 5.3 Add empty state for signed-in users with no projects: "Your cloud projects will appear here. Generate your first app!" with CTA to builder.
- [ ] 5.4 Add "Sync now" button in projects screen app bar for manual sync trigger (calls `ProjectStore.loadCloudProjects`).

## 6. Tests

- [ ] 6.1 Unit tests for `cloud_projects.ts` Convex module: quota enforcement (reject at 10, allow under), upsert behavior, cascade logic. Use Convex test harness.
- [ ] 6.2 Widget tests for `ProjectStore` sync logic: save triggers cloud sync when signed in, debounce behavior, syncLocalProjectsOnSignIn batching, conflict resolution (last-write-wins). Mock `ConvexClient`.
- [ ] 6.3 Widget test for quota-exceeded UI: mock `saveCloudProject` to throw, verify "Storage full" prompt and Upgrade button appear.
- [ ] 6.4 Widget test for projects screen: quota bar renders at correct percentage, sync status indicators show correct icon per state.
- [ ] 6.5 Integration test: sign in → generate → verify cloud project exists → sign out → sign in on "new device" (fresh store) → verify project loads from cloud.
