## ADDED Requirements

### Requirement: Cloud project save
The system SHALL persist a user's project to Convex cloud storage when the user is signed in, using the `cloudProjects` table as the source of truth. LocalStorage remains an offline cache.

#### Scenario: Save after generation
- **WHEN** a signed-in user generates a new app
- **THEN** the system saves the project to `cloudProjects` with the IR JSON, prompt, name, and timestamps within 2 seconds of generation completing

#### Scenario: Save on manual edit
- **WHEN** a signed-in user edits a project's content and the edit completes
- **THEN** the system updates the corresponding `cloudProjects` row with the new IR JSON and an updated `updatedAt` timestamp

#### Scenario: Save when signed out
- **WHEN** a signed-out user generates or edits a project
- **THEN** the system saves only to localStorage and does NOT write to `cloudProjects`

#### Scenario: Auto-save debounce
- **WHEN** a signed-in user makes rapid successive edits
- **THEN** the system debounces cloud writes (500ms quiet period) to avoid excessive Convex mutations

### Requirement: Cloud project load
The system SHALL load a user's cloud projects from Convex when they sign in, making them available alongside any local-only projects.

#### Scenario: Load on sign-in
- **WHEN** a user signs in
- **THEN** the system fetches all `cloudProjects` for that user and merges them into the project store within 3 seconds

#### Scenario: Load on app start (already signed in)
- **WHEN** the builder starts and the user is already signed in (valid session in localStorage)
- **THEN** the system fetches cloud projects during initialization and renders them in the projects list

#### Scenario: Empty cloud projects
- **WHEN** a signed-in user has no cloud projects
- **THEN** the projects screen shows the local projects (if any) and an empty-state prompt to generate your first app

### Requirement: Offline-first sync
The system SHALL write to localStorage first, then sync to cloud when connectivity allows. Conflicts are resolved by `updatedAt` timestamp (last-write-wins).

#### Scenario: Online save
- **WHEN** the user is online and saves a project
- **THEN** the system writes to localStorage immediately and fires the cloud sync; the UI reflects the save without waiting for cloud confirmation

#### Scenario: Offline save
- **WHEN** the user is offline and saves a project
- **THEN** the system writes to localStorage only, marks the project as "pending sync," and syncs to cloud when connectivity returns

#### Scenario: Sync on reconnect
- **WHEN** a user regains connectivity after offline saves
- **THEN** the system syncs all "pending sync" projects to cloud automatically without user action

#### Scenario: Conflict resolution
- **WHEN** the same project was edited on two devices with conflicting changes
- **THEN** the version with the later `updatedAt` timestamp wins; the older version is overwritten (last-write-wins, no merge UI in v1)

#### Scenario: Sync status indicator
- **WHEN** a project's cloud sync state changes
- **THEN** the UI shows one of: "Synced" (cloud matches local), "Syncing…" (in flight), "Pending sync" (offline), or "Sync failed" (error, with retry)

### Requirement: Free-tier storage quota
The system SHALL enforce a limit of 10 cloud projects for free-tier users. Pro users get unlimited cloud projects.

#### Scenario: Under quota
- **WHEN** a free-tier user with 5 cloud projects saves a new one
- **THEN** the save succeeds and the project count becomes 6

#### Scenario: At quota
- **WHEN** a free-tier user with exactly 10 cloud projects attempts to save a new one
- **THEN** the server rejects the save with a quota-exceeded error and the client displays "Storage full — upgrade to Pro for unlimited projects" with an "Upgrade" button

#### Scenario: Quota check on save
- **WHEN** a free-tier user attempts to save a project
- **THEN** the system checks the current count server-side before inserting; the client-side check is optimistic and the server is authoritative

#### Scenario: Pro unlimited
- **WHEN** a Pro-tier user saves a project
- **THEN** no quota check is performed; the save always succeeds

#### Scenario: Quota display
- **WHEN** a free-tier user views the projects screen
- **THEN** the system shows "X / 10 projects used" with a progress indicator

### Requirement: Cloud project delete
The system SHALL allow users to delete cloud projects, freeing up quota immediately.

#### Scenario: Delete cloud project
- **WHEN** a signed-in user deletes a cloud project
- **THEN** the system removes the row from `cloudProjects`, frees one quota slot, and removes it from the local store if no local-only copy exists

#### Scenario: Delete keeps local copy
- **WHEN** a signed-in user deletes a cloud project that also exists locally
- **THEN** the cloud copy is removed but the local copy is retained (now a local-only project)

### Requirement: Cloud project storage data model
The `cloudProjects` table SHALL store: `userId`, `projectId` (client-generated ID), `name`, `prompt`, `irJson`, `createdAt`, `updatedAt`, and `designSystem`.

#### Scenario: Schema matches on insert
- **WHEN** the client creates a `cloudProject`
- **THEN** the insert includes all required fields; `createdAt` and `updatedAt` are server timestamps

#### Scenario: Update preserves createdAt
- **WHEN** a `cloudProject` is updated
- **THEN** `createdAt` is preserved from the original insert; only `updatedAt`, `name`, `prompt`, `irJson`, and `designSystem` change
