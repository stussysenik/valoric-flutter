## ADDED Requirements

### Requirement: Mock documents use an opinionated type scale
The mock generator's canned documents SHALL apply a consistent type-scale + weight + track
convention so a generated landing page reads as one designed thing.

#### Scenario: Hero text
- **WHEN** the mock generator emits a landing-page hero heading
- **THEN** it uses a large step (6 or 7), weight `bold`, and a tight/loose track as appropriate

#### Scenario: Section heading
- **WHEN** the mock generator emits a section heading
- **THEN** it uses a mid step (3 or 4), weight `medium`, track `tight`

#### Scenario: Body text
- **WHEN** the mock generator emits body copy
- **THEN** it uses step 1 and weight `regular`

#### Scenario: Label / caption
- **WHEN** the mock generator emits a label or caption
- **THEN** it uses step 0 and weight `medium`

### Requirement: Mock documents use consistent vertical rhythm
The mock generator SHALL apply a deliberate `gap` convention (e.g. `between-sections` between
major blocks, `between-groups` within a block, `within` between a heading and its body).

#### Scenario: Landing page sections
- **WHEN** the mock generator emits a landing page with multiple sections
- **THEN** sections are separated by `between-sections` and internal groups by
  `between-groups`

### Requirement: Convention is demonstrable in tests
The type-hierarchy convention SHALL be asserted by a test so drift is caught.

#### Scenario: Hero uses a large step
- **WHEN** the mock landing page is parsed and walked
- **THEN** a test asserts the hero text node uses step >= 6
