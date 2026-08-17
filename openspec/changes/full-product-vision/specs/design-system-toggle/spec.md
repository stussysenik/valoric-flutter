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

### Requirement: Design system in deploy
The system SHALL deploy the app using the currently selected design system.

#### Scenario: Deploy respects toggle
- **WHEN** the user has "carbon" selected and clicks Deploy
- **THEN** the deployed app renders in the carbon design system

#### Scenario: Per-deployment design record
- **WHEN** an app is deployed
- **THEN** the deployment record stores which design system was active, so future
  re-deploys use the same system unless changed
