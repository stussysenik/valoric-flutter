# Capability: generated-app-polish

## ADDED Requirements

### Requirement: The landing page feature cards render their content

The default generated app's feature cards SHALL render each feature's title and body.
The `features` list cell carries `title`/`body` fields; the cards' text nodes SHALL be
fed by `{src:'.title'/'body', dst:'feat-t'/'feat-b', fn:'id-str', slot:'text'}` edges,
exactly as the todos app feeds per-row text.

#### Scenario: the headline app shows its feature titles and bodies

- **WHEN** the landing page (the default app) is generated and rendered,
- **THEN** the feature titles "Fast", "Honest", "Yours" and their bodies are present.

### Requirement: a poll live-updates its vote counts

The generated-app library SHALL include a poll document whose vote counts are int cells
incremented by `AIncr`, with the count rendered through a `show-int` edge so it updates
on the next frame after a press.

#### Scenario: tapping Vote increments the shown count

- **WHEN** a user taps a `Vote` button for an option,
- **THEN** that option's displayed count increases by exactly one and the other counts
  are unchanged.

`AIncr` acts on one whole int cell, so a poll uses one fixed cell per option — a
single `Vote` press increments exactly its own option.
