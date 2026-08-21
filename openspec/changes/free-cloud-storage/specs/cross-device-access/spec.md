## ADDED Requirements

### Requirement: Cross-device project availability
The system SHALL make a user's cloud projects available on any device when they sign in with the same account.

#### Scenario: Sign in on second device
- **WHEN** a user signs in on a second device (or after clearing browser data on the same device)
- **THEN** the system fetches all cloud projects and renders them in the projects list within 3 seconds, with no manual import required

#### Scenario: Project opened on new device
- **WHEN** a user opens a cloud project on a device that has never seen it before
- **THEN** the system loads the full IR JSON from cloud and renders it in the builder canvas

#### Scenario: Consistent project list
- **WHEN** a user has cloud projects and views the projects screen on two different devices
- **THEN** both devices show the same set of projects (modulo sync latency under 5 seconds)

### Requirement: Sync on sign-in
The system SHALL automatically sync local-only projects to cloud when a user signs in, so nothing created before sign-in is lost.

#### Scenario: Local projects uploaded on sign-in
- **WHEN** a user who has local-only projects (created while signed out) signs in
- **THEN** the system uploads all local-only projects to `cloudProjects` as part of the sign-in flow, under the free-tier quota

#### Scenario: Quota blocks partial upload
- **WHEN** a user has 12 local-only projects and a free-tier quota of 10
- **THEN** the system uploads the 10 most recent projects by `updatedAt`, and notifies the user: "2 projects couldn't be uploaded — storage full. Upgrade to Pro to save all."

#### Scenario: Sign-out preserves cloud projects
- **WHEN** a user signs out
- **THEN** cloud projects remain in Convex (not deleted); they reappear on next sign-in. Local cache is cleared.

### Requirement: Device-aware conflict handling
The system SHALL handle the case where a project was edited on one device and not yet synced when opened on another.

#### Scenario: Stale local cache on second device
- **WHEN** a user edits a project on Device A (synced to cloud), then opens the same project on Device B which has a stale local copy
- **THEN** the system fetches the latest version from cloud and overwrites the stale local copy; no data loss (last-write-wins)

#### Scenario: No connectivity on open
- **WHEN** a user opens a cloud project on a device with no connectivity
- **THEN** the system falls back to the cached local version if available, otherwise shows "Project unavailable offline" with a retry button
