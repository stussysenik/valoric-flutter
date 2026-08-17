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

### Requirement: Compare versions
The system SHALL allow the user to compare two versions side by side, showing the IR diff.

#### Scenario: Select versions to compare
- **WHEN** the user selects two versions and clicks "Compare"
- **THEN** the system displays both versions in a split view with the IR diff
  highlighted: added nodes (green), removed nodes (red), changed values (yellow)

#### Scenario: No difference
- **WHEN** the user compares a version with itself
- **THEN** the system displays "No differences"

### Requirement: Revert to version
The system SHALL allow the user to revert the current working state to any historical version.

#### Scenario: Revert action
- **WHEN** the user selects a version and clicks "Revert"
- **THEN** the system creates a NEW version (does not destroy history) that copies the
  state of the selected version; the working canvas updates to that state

#### Scenario: Revert is non-destructive
- **WHEN** the user reverts to an older version
- **THEN** all versions after the revert point remain accessible in history (no data loss)
