## ADDED Requirements

### Requirement: Email sign-in
The system SHALL allow a user to sign in with an email address (and optional name). The system SHALL call the `users:signIn` Convex mutation.

#### Scenario: New user signs in
- **WHEN** a user enters an email that does not exist in the `users` table and submits
- **THEN** the system creates a user record, mints 3 trial credits, and stores the userId in localStorage

#### Scenario: Returning user signs in
- **WHEN** a user enters an email that already exists in the `users` table and submits
- **THEN** the system returns the existing userId and does not mint additional trial credits

#### Scenario: Empty email rejected
- **WHEN** the user submits with an empty email field
- **THEN** the system displays a validation error and does not call the mutation

### Requirement: Session persistence
The system SHALL persist the signed-in userId in localStorage and restore it on page reload.

#### Scenario: Session restored on reload
- **WHEN** a signed-in user reloads the page
- **THEN** the system reads userId from localStorage and skips the sign-in gate

#### Scenario: Session cleared on sign-out
- **WHEN** the user signs out
- **THEN** the system clears localStorage and displays the sign-in gate

### Requirement: Trial credits on first sign-in
The system SHALL grant 3 trial credits to a user on their first sign-in (handled by the `users:signIn` mutation server-side).

#### Scenario: Trial credits visible
- **WHEN** a new user signs in
- **THEN** the balance indicator shows 3 credits
