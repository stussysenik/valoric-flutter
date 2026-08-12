# Capability: cerebras-repair-loop

## ADDED Requirements

### Requirement: The Cerebras generator self-corrects a refused document

When the model returns a document that `parseApp` refuses, the generator SHALL
feed the structured refusal `(gate, path, msg)` back to the model as a
correction turn and retry, so a recoverable first attempt produces a valid
document rather than failing.

#### Scenario: a refused first document is corrected on the second turn

- **WHEN** the first model response is a document that fails a parser gate,
- **THEN** the generator retries and returns the corrected document with
  `attempts == 2`.

### Requirement: A valid first document needs no retry

When the model returns a document that parses to a `PApp` on the first turn,
the generator SHALL return it immediately with `attempts == 1`.

#### Scenario: valid on the first try

- **WHEN** the first model response parses to a `PApp`,
- **THEN** the generator returns it on attempt 1 with no correction turn.

### Requirement: The retry bound holds

The generator SHALL bound its self-correction by `maxRetries`; when every
attempt is refused, it SHALL throw `GenerationException` rather than loop
forever.

#### Scenario: exhausting every retry

- **WHEN** all `maxRetries` attempts are refused documents,
- **THEN** the generator throws `GenerationException` after exactly
  `maxRetries` turns.
