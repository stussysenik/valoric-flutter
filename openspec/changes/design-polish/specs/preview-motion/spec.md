## ADDED Requirements

### Requirement: Preview crossfades between generated apps
When a new document replaces a previously-rendered one, the preview SHALL animate the
transition with a fade and a slight scale over a short duration, rather than swapping
instantly.

#### Scenario: Regenerate produces a new document
- **WHEN** the user triggers generation and a new `PApp` replaces the prior one
- **THEN** the previous app fades out while the new app fades in (with a slight scale),
  over ~250ms

#### Scenario: First generation has no prior document
- **WHEN** the first document is generated (no prior `PApp`)
- **THEN** the preview shows the new app without a crossfade (nothing to transition from)

### Requirement: Preview shows a loading state while generating
While generation is in flight and no new document has arrived, the preview SHALL show a
purposeful loading state (not a frozen prior app, not an empty stage).

#### Scenario: Generation in flight
- **WHEN** `status == generating` and the document has not yet changed
- **THEN** the preview shows a dedicated loading stage (e.g. a pulsing accent indicator)

#### Scenario: Generation completes
- **WHEN** the new `PApp` arrives
- **THEN** the loading stage is replaced by the rendered app via the crossfade

### Requirement: Crossfade keys on the document, not status
The animation SHALL be keyed on the rendered document so it only fires when the document
actually changes, not on every `setState`.

#### Scenario: Status changes but document does not
- **WHEN** `setState` fires for a reason other than a new document (e.g. device-frame toggle)
- **THEN** no crossfade animation plays
