## ADDED Requirements

### Requirement: Top bar shows generation status
The builder top bar SHALL display a compact, canonical status indicator reflecting the
current `GenerationStatus` (idle / generating / ready / refused / error).

#### Scenario: Generation succeeds
- **WHEN** a document passes both gates
- **THEN** the top bar status shows a "ready" indicator

#### Scenario: Generation is refused
- **WHEN** the parser returns a `PRefusal`
- **THEN** the top bar status shows a "refused" indicator

#### Scenario: Generation is in flight
- **WHEN** generation is running
- **THEN** the top bar status shows a "generating" indicator

### Requirement: Top bar has a refined wordmark
The top bar SHALL render a stronger wordmark/identity than the current plain "valoric" text.

#### Scenario: Wordmark renders
- **WHEN** the builder screen builds
- **THEN** the top bar shows the Valoric wordmark and a "builder" badge

### Requirement: Honest generation states
The builder SHALL render deliberate empty, loading, and error states rather than fake
successes or blank panels.

#### Scenario: Empty state before first generation
- **WHEN** no document has been generated yet
- **THEN** the preview and inspector show designed empty states (not broken or blank)

#### Scenario: Error during generation
- **WHEN** generation throws (e.g. network failure)
- **THEN** the builder shows an honest error state with the failure reason
