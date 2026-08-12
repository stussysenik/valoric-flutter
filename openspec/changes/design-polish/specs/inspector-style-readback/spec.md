## ADDED Requirements

### Requirement: Inspector reads back the style tokens in the current document
The inspector SHALL display the distinct style tokens used by the current document, grouped
by category (paint, radius, weight, track, step, family, shadow, border stroke).

#### Scenario: A document is present
- **WHEN** a `PApp` is rendered in the preview
- **THEN** the inspector lists, for each category, the non-default tokens present in that
  document's node tree

#### Scenario: No document yet
- **WHEN** no document has been generated
- **THEN** the inspector shows no token readback (its existing "No document yet" / empty state)

### Requirement: Token readback derives from the parsed tree
The token list SHALL be computed by walking the parsed `App` node tree, not by re-parsing the
raw JSON.

#### Scenario: Document uses a subset of tokens
- **WHEN** a document uses only `ink-bold`, `blue-mid`, radius `l`, weight `bold`
- **THEN** the readback shows only those tokens, grouped by their categories

#### Scenario: Document uses no explicit style tokens
- **WHEN** a document's nodes all rely on defaults
- **THEN** the readback shows an empty/neutral state (no categories rendered)

### Requirement: Token walk stays in sync with the Style algebra
The set of tokens the readback can report SHALL match the fields emit reads from `Style`.

#### Scenario: A new style field is added to the algebra
- **WHEN** the `Style` algebra gains a new field that emit renders
- **THEN** the token walk and its unit test are updated so the readback can report it
