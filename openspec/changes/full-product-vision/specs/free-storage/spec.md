## ADDED Requirements

### Requirement: Free-tier project storage limit
The system SHALL enforce a per-plan project storage limit. Free-tier users MAY store
up to 1 project. Pro and higher tiers get unlimited project storage. The limit is
checked before a new project is persisted to the store.

#### Scenario: Free user within limit
- **WHEN** a free-tier user with 0 stored projects generates an app
- **THEN** the project is stored successfully and appears in the project list

#### Scenario: Free user at limit
- **WHEN** a free-tier user with 1 stored project generates a second app
- **THEN** the system blocks the save, displays a storage-limit prompt with an
      "Upgrade to Pro" action, and does NOT persist the new project

#### Scenario: Pro user unlimited storage
- **WHEN** a Pro-tier user generates apps
- **THEN** every project is stored regardless of count — no limit is enforced

#### Scenario: Storage limit prompt is dismissible
- **WHEN** the storage-limit prompt is shown
- **THEN** the user can dismiss it; the generated app remains in the live preview
      but is not persisted to the project list

#### Scenario: Storage count visible
- **WHEN** a free-tier user views the builder or project list
- **THEN** the system shows the current storage usage (e.g., "1 / 1 projects")

### Requirement: Storage enforcement in the create path
The `ProjectStore.create()` method SHALL enforce a maximum project count. When the
limit is reached, `create()` returns `null` and the caller surfaces the storage
prompt. The limit is configurable (default: 1) so the builder can pass the user's
plan limit at construction time.

#### Scenario: Create within limit
- **WHEN** `create()` is called and the store has fewer than `maxProjects` items
- **THEN** the project is added and returned

#### Scenario: Create at limit
- **WHEN** `create()` is called and the store has `maxProjects` items
- **THEN** `create()` returns `null` without adding the project

#### Scenario: Remove frees space
- **WHEN** a user deletes a project and then creates a new one
- **THEN** the new project is accepted because the count is below the limit

#### Scenario: Unlimited when maxProjects is null
- **WHEN** `maxProjects` is `null`
- **THEN** every `create()` succeeds regardless of count

### Requirement: Builder wires plan limit to ProjectStore
The builder SHALL pass the active plan's `maxProjects` limit to the `ProjectStore`
so that project creation respects the user's subscription tier.

#### Scenario: Signed-out user gets free limit
- **WHEN** a signed-out user generates
- **THEN** the builder uses the Free plan limit (1 project)

#### Scenario: Signed-in free user gets free limit
- **WHEN** a signed-in user on the Free plan generates
- **THEN** the builder uses the Free plan limit (1 project)

#### Scenario: Signed-in Pro user gets unlimited
- **WHEN** a signed-in user on the Pro plan generates
- **THEN** the builder passes `null` (unlimited) to the store

### Requirement: Upgrade prompt on storage limit
When project creation is blocked by the storage limit, the builder SHALL display
an inline upgrade prompt with the plan name, a "Upgrade to Pro" button, and a
dismiss action.

#### Scenario: Upgrade prompt shown
- **WHEN** a free user at their storage limit generates
- **THEN** the builder shows "Storage full — Upgrade to Pro for unlimited projects"
      with an upgrade button

#### Scenario: Upgrade button opens pricing
- **WHEN** the user taps "Upgrade to Pro" on the storage prompt
- **THEN** the system opens the pricing/pricing screen

#### Scenario: Dismiss returns to preview
- **WHEN** the user dismisses the storage prompt
- **THEN** the prompt closes and the live preview of the generated app remains
