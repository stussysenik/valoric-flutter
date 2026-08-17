## ADDED Requirements

### Requirement: Pro subscription
The system SHALL offer a Pro subscription tier at $29/month that unlocks custom domains,
private apps, team seats, and priority generation.

#### Scenario: Subscribe to Pro
- **WHEN** a user clicks "Upgrade to Pro" and completes the Stripe subscription checkout
- **THEN** the system sets `is_pro = true` on the user record and unlocks Pro features
  immediately

#### Scenario: Cancel Pro
- **WHEN** a user cancels their Pro subscription
- **THEN** the system retains Pro features until the end of the billing period, then
  reverts to free tier; existing deployments remain active but custom domains are
  released if not renewed

### Requirement: Private apps
Pro users SHALL be able to mark apps as private, hiding them from the gallery and
restricting access to authorized team members only.

#### Scenario: Mark app private
- **WHEN** a Pro user toggles "Private" on an app
- **THEN** the app is removed from the gallery (if published) and only accessible via
  direct link by team members

#### Scenario: Free user cannot create private apps
- **WHEN** a free user attempts to mark an app private
- **THEN** the system displays an "Upgrade to Pro" prompt

### Requirement: Team seats
Pro subscribers SHALL be able to invite team members (up to 5 seats on the base Pro plan).

#### Scenario: Invite team member
- **WHEN** a Pro user invites a teammate by email
- **THEN** the system sends an invite email; upon acceptance, the teammate gets access
  to the shared project

#### Scenario: Seat limit enforced
- **WHEN** a Pro user with 5 active seats attempts to invite a 6th
- **THEN** the system displays "Seat limit reached. Upgrade to add more."

### Requirement: Priority generation
Pro users SHALL have their generation requests processed before free users when the
generator is under load.

#### Scenario: Priority queue
- **WHEN** the generator is at capacity
- **THEN** Pro users' requests are placed ahead of free users' requests in the
  processing queue

#### Scenario: No load, no priority difference
- **WHEN** the generator has available capacity
- **THEN** all users are processed immediately regardless of tier
