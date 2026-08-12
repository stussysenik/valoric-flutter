# Capability: refined-controls

## ADDED Requirements

### Requirement: Inputs honor node border and radius style

An `input` node's `border` (hair/thin/thick) and `radius` style SHALL drive the
`InputDecoration` of its `TextField`, so a styled input looks like it belongs to the
generated app rather than a default Material field.

#### Scenario: a hairline + medium-radius input

- **WHEN** an input node has `border: {w:"hair"}` and `radius:"m"`,
- **THEN** its `TextField` uses an `OutlineInputBorder` with hairline width/color and a
  medium border radius.

#### Scenario: a borderless input

- **WHEN** an input node has no `border`,
- **THEN** its `TextField` uses a subtle default border (not a bare `OutlineInputBorder`).

### Requirement: Buttons render as filled or ghost from style

A `button` node SHALL render as a *filled* variant when it has a `bg` paint (bg fill +
white text) and as a *ghost* variant otherwise (transparent + declared border + fg text).
Both variants retain `InkWell` tap feedback.

#### Scenario: a filled CTA

- **WHEN** a button node has `bg:"blue-mid"`,
- **THEN** it renders a blue-mid filled surface with white text.

#### Scenario: a ghost button

- **WHEN** a button node has no `bg` but `border:{w:"hair"}`,
- **THEN** it renders a transparent surface with a hairline border and its `fg` text.
