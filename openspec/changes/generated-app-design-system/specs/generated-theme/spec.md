# Capability: generated-theme

## ADDED Requirements

### Requirement: Generated app renders inside a seeded light theme

Every generated app SHALL render inside a `Theme` whose `ColorScheme` is seeded from the
existing blue paint palette (light brightness), so all Material surfaces (ripples, focus
rings, input borders, button states) inherit one cohesive palette instead of the default
Material blue.

#### Scenario: the generated app's theme primary matches the blue paint

- **WHEN** a generated app (e.g. the mock landing page) is mounted,
- **THEN** the resolved `Theme.of(context).colorScheme.primary` equals the seed color
  derived from the paint palette (`blue-deep`, 0xFF2563EB).

#### Scenario: theme wraps the scaffold

- **WHEN** `ValoricApp` builds,
- **THEN** its `Scaffold` is wrapped in a `Theme` using a light `ColorScheme.fromSeed`.

### Requirement: Image placeholder is intentional

An `img` node with no loadable source SHALL render a soft paper-tone placeholder with its
alt text, reading as intentional rather than a broken image.

#### Scenario: unloaded image placeholder

- **WHEN** an `img` node renders offline,
- **THEN** it shows a paper-tone box with the alt text centered.
