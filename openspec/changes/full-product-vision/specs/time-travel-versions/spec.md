## ADDED Requirements

### Requirement: Version history
The system SHALL maintain an immutable, append-only version history for each app, derived
from the `RtHistory` ledger. Each generation or significant edit creates a new version.

#### Scenario: Version created on generation
- **WHEN** a user generates a new app (not an edit of existing)
- **THEN** the system creates a new version with label "Generated", timestamp, and
      the prompt that produced it

#### Scenario: Version created on edit
- **WHEN** the user edits content and saves
- **THEN** the system creates a new version with label "Edited: <description of change>"

#### Scenario: View version list
- **WHEN** the user opens the "Versions" panel
- **THEN** the system shows versions in reverse chronological order: label, timestamp,
      thumbnail preview, and actions (preview, branch, revert)

#### Scenario: Version metadata
- **WHEN** a version is recorded
- **THEN** it stores: label, timestamp, the full `App` IR snapshot, the `DevEvent`
      that produced it, the parent version index, and a user-facing type
      ("Generated", "Edited", "Branched", "Reverted", "Teleported")

#### Scenario: Version list for new app
- **WHEN** an app has only been generated once (no edits)
- **THEN** the Versions panel shows a single version labeled "Generated" with the
      timestamp of that generation

#### Scenario: Version limit
- **WHEN** an app exceeds 100 versions
- **THEN** the system retains all versions but renders the list with virtualized
      scrolling to avoid performance degradation; no versions are auto-deleted

### Requirement: Version type labels
The system SHALL map internal `DevEvent` types to user-facing version labels.

#### Scenario: DevGenerated maps to "Generated"
- **WHEN** a version was produced by a generation event
- **THEN** the label reads "Generated: <truncated prompt>"

#### Scenario: DevEdited maps to "Edited"
- **WHEN** a version was produced by a content edit
- **THEN** the label reads "Edited: <description>"

#### Scenario: DevPressed maps to "Interacted"
- **WHEN** a version was produced by a button press (not a full regen)
- **THEN** the label reads "Interacted: <button label>"

#### Scenario: DevTeleported maps to "Navigated"
- **WHEN** a version was produced by a screen teleport
- **THEN** the label reads "Navigated: <screen name>"

#### Scenario: Branch event maps to "Branched"
- **WHEN** a version was created by branching from a historical version
- **THEN** the label reads "Branched from v<N>"

#### Scenario: Revert event maps to "Reverted"
- **WHEN** a version was created by reverting to a historical version
- **THEN** the label reads "Reverted to v<N>"

### Requirement: Branch from version
The system SHALL allow the user to branch from any historical version, creating a new
timeline without discarding the current one.

#### Scenario: Branch created
- **WHEN** the user selects a historical version and clicks "Branch"
- **THEN** the system creates a new branch rooted at that version; the user can now
      generate from that point, creating a divergent timeline

#### Scenario: Branch visual indicator
- **WHEN** a branched version exists
- **THEN** the version history displays a branch indicator showing the fork point

#### Scenario: Branch inherits state
- **WHEN** the user branches from version N
- **THEN** the working canvas updates to the IR snapshot of version N, and the
      next generation produces a child of that branch (not the original timeline)

#### Scenario: Multiple branches
- **WHEN** the user creates two branches from the same version
- **THEN** both branches coexist in the history with distinct fork indicators; the
      user can switch between them via the branch selector

### Requirement: Compare versions
The system SHALL allow the user to compare two versions side by side, showing the IR diff.

#### Scenario: Select versions to compare
- **WHEN** the user selects two versions and clicks "Compare"
- **THEN** the system displays both versions in a split view with the IR diff
      highlighted: added nodes (green), removed nodes (red), changed values (yellow)

#### Scenario: No difference
- **WHEN** the user compares a version with itself
- **THEN** the system displays "No differences"

#### Scenario: Diff granularity
- **WHEN** the IR diff is computed between two versions
- **THEN** the comparison walks the node tree structurally (by position/id) and
      reports: added nodes (present in B not A), removed nodes (present in A not B),
      changed values (same id, different content/label/style), and structural moves
      (same id, different parent position)

#### Scenario: Diff for cells
- **WHEN** two versions differ in their cells array
- **THEN** the diff also reports added/removed/changed cells with their types
      (TStr, TInt, TBool, TList) and a summary of the change

### Requirement: Revert to version
The system SHALL allow the user to revert the current working state to any historical version.

#### Scenario: Revert action
- **WHEN** the user selects a version and clicks "Revert"
- **THEN** the system creates a NEW version (does not destroy history) that copies the
      state of the selected version; the working canvas updates to that state

#### Scenario: Revert is non-destructive
- **WHEN** the user reverts to an older version
- **THEN** all versions after the revert point remain accessible in history (no data loss)

#### Scenario: Revert label
- **WHEN** a revert creates a new version
- **THEN** the new version's label reads "Reverted to v<N>" where N is the index of
      the version the user reverted to

#### Scenario: Revert then continue
- **WHEN** the user reverts to version 3, then generates a new prompt
- **THEN** the new generation is a child of the revert version (version "Reverted
      to v3"), not a child of the original version 3

### Requirement: Preview historical version
The system SHALL allow the user to preview any historical version without modifying
the current working state.

#### Scenario: Preview action
- **WHEN** the user clicks "Preview" on a historical version
- **THEN** the canvas renders the IR snapshot of that version in read-only mode,
      with a banner showing "Previewing v<N> — <label>" and a "Return to current"
      action

#### Scenario: Preview does not create a version
- **WHEN** the user previews a historical version and returns to current
- **THEN** no new version is created; the working state is unchanged

#### Scenario: Preview interactions
- **WHEN** the user previews a version and taps a button in the canvas
- **THEN** the interaction is processed through `Eval.press` on the preview snapshot,
      allowing the user to explore the app's behavior at that point in history
