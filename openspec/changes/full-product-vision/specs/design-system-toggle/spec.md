## ADDED Requirements

### Requirement: Design system toggle
The system SHALL allow the user to switch a generated app between four design systems
(native, minimal, token, carbon) without re-generating the IR.

#### Scenario: Toggle design system
- **WHEN** the user selects a different design system from the toggle
- **THEN** the preview canvas re-renders the same app with the new design system's
      typography, color, spacing, and component styles within 1 second

#### Scenario: Toggle preserves state
- **WHEN** the user toggles the design system while the app has interactive state
      (e.g., a toggled checkbox, filled input)
- **THEN** the state is preserved across the design system switch

#### Scenario: Default design system
- **WHEN** a new user generates their first app
- **THEN** the system uses the "minimal" design system as default

#### Scenario: Design system selector UI
- **WHEN** the builder toolbar is visible
- **THEN** a segmented control or dropdown shows the four options: Native, Minimal,
      Token, Carbon — with the active system highlighted

#### Scenario: Keyboard shortcut
- **WHEN** the user presses Ctrl/Cmd + D
- **THEN** the design system cycles to the next option in the list (native → minimal
      → token → carbon → native)

### Requirement: Design system resolution
Each design system SHALL resolve the same `DesignTokens` struct (from the `design_system.dart`
abstraction) but with different concrete values for typography, color, spacing, and shape.

#### Scenario: All systems resolve same contract
- **WHEN** any design system is active
- **THEN** the emit layer receives a complete `DesignTokens` struct; no field is null
      (each system provides defaults for all fields)

#### Scenario: Accent color consistent
- **WHEN** the user switches design systems
- **THEN** the brand accent (#5C7CFF) remains constant; only the surrounding palette
      and typography change

#### Scenario: Typography differs per system
- **WHEN** the user switches between design systems
- **THEN** the font family, scale, and weight tokens differ measurably (e.g., carbon
      uses IBM Plex Sans, token uses a geometric sans, native uses system fonts)

#### Scenario: Spacing differs per system
- **WHEN** the user switches between design systems
- **THEN** the base spacing unit and scale differ (e.g., carbon uses 8px grid with
      16px base padding, minimal uses 4px grid with 12px base padding)

### Requirement: Design system verification
The system SHALL verify that all four design systems produce valid, complete output
before shipping.

#### Scenario: Contrast check
- **WHEN** a design system is selected
- **THEN** the system verifies that all text/color combinations meet WCAG AA
      contrast ratios (4.5:1 for body text); if a combination fails, it falls back
      to the nearest passing color in the same palette

#### Scenario: Token completeness gate
- **WHEN** the app builds or tests run
- **THEN** a test asserts that each design system resolves every field of the
      `DesignTokens` struct to a non-null value; a missing field fails the test

#### Scenario: Visual regression gate
- **WHEN** a design system is rendered for a reference app (e.g., the todos corpus)
- **THEN** the output HTML matches an expected snapshot within tolerance; a material
      change to a design system's tokens requires updating the snapshot

### Requirement: Design system in deploy
The system SHALL deploy the app using the currently selected design system.

#### Scenario: Deploy respects toggle
- **WHEN** the user has "carbon" selected and clicks Deploy
- **THEN** the deployed app renders in the carbon design system

#### Scenario: Per-deployment design record
- **WHEN** an app is deployed
- **THEN** the deployment record stores which design system was active, so future
      re-deploys use the same system unless changed
