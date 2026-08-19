# Spec: dynamic-drag-builder

## ADDED Requirements

### Requirement: Drag a component onto the canvas

The builder SHALL allow the user to drag a component from a palette and drop
it onto the canvas, where it is appended to the live app as valid IR and
rendered within one second.

#### Scenario: Dropping a Text component appends an NText node

- GIVEN the canvas shows the empty stage
- WHEN the user drags "Text" from the palette and drops it on the canvas
- THEN a text node appears in the live preview
- AND the node is valid IR (re-evaluates without refusal)
- AND it animates in (motion, not a hard cut)

#### Scenario: Dropping a Button creates an interactive node

- GIVEN the canvas has content
- WHEN the user drags "Button" and drops it
- THEN a button appears bound to a fresh counter cell
- AND tapping it in the live preview increments the counter

#### Scenario: Repeated drops do not collide

- GIVEN three components have been dropped
- WHEN the user drops a fourth
- THEN it appends with a unique node id and unique cell ids
- AND no existing node is duplicated or lost

---

### Requirement: Honest empty state

The canvas SHALL show a designed empty stage when no content exists.

#### Scenario: Empty canvas shows guidance, not a fake success

- GIVEN nothing has been generated or dropped
- WHEN the canvas renders
- THEN it shows a single short headline and a gesture hint
- AND it does NOT show a broken list or a success banner

---

### Requirement: Real copy on every surface

Every sentence the user reads on the builder surface SHALL be written copy,
not placeholder or lorem ipsum.

#### Scenario: Empty state copy is real

- GIVEN the empty stage
- THEN the headline and hint are specific, human sentences
- AND no "lorem ipsum" or "TODO" appears

#### Scenario: Palette labels are meaningful

- GIVEN the component palette
- THEN each label names what the component is ("Text", "Button", "Image", …)
- AND the hint text describes the drag gesture

---

### Requirement: Drag mode is the default

The builder SHALL open in drag mode; the three-panel IDE is reachable via an
"Advanced" toggle.

#### Scenario: Default view is the drag canvas

- GIVEN a signed-out user opens the builder
- THEN the drag canvas is shown by default
- AND the three-panel IDE is not shown until toggled

#### Scenario: Toggle persists within the session

- GIVEN the user switches to Advanced
- THEN the IDE is shown
- AND switching back to Focus restores the drag canvas

---

### Requirement: No regression

All existing tests SHALL stay green after the change.

#### Scenario: Full suite passes

- WHEN `flutter test` runs
- THEN all 177 tests pass (the 1 network test skips as before)
