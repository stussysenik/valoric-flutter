# Spec: backend-pocketbase

## ADDED Requirements

### Requirement: User can sign in with email and password

#### Scenario: Successful sign in
- **WHEN** a user enters a valid email and password
- **THEN** the app stores the PocketBase JWT and routes to the builder
- **AND** the user's ID is available via `AuthRepository.currentUserId`

#### Scenario: Failed sign in
- **WHEN** a user enters an invalid email or password
- **THEN** the app shows an error message and stays on the sign-in screen

#### Scenario: Sign out
- **WHEN** a signed-in user taps "Sign out"
- **THEN** the JWT is cleared and the app returns to the signed-out state

---

### Requirement: User can save a generated project

#### Scenario: Save a new project
- **WHEN** a signed-in user generates an app and taps "Save"
- **THEN** the IR JSON is stored in PocketBase under the user's account
- **AND** the project appears in the user's project list

#### Scenario: Save requires sign-in
- **WHEN** a signed-out user taps "Save"
- **THEN** the app prompts for sign-in before saving

---

### Requirement: User can list and load saved projects

#### Scenario: List projects
- **WHEN** a signed-in user opens "My Projects"
- **THEN** all projects owned by the user are listed, sorted by `updated_at`
  descending

#### Scenario: Load a project
- **WHEN** a user taps a project in the list
- **THEN** the IR JSON is loaded into the builder and rendered in the preview

#### Scenario: Delete a project
- **WHEN** a user deletes a project
- **THEN** it is removed from PocketBase and no longer appears in the list

---

### Requirement: User can subscribe to Pro via Stripe

#### Scenario: Create checkout session
- **WHEN** a signed-in user clicks "Go Pro"
- **THEN** a Stripe Checkout Session is created with the user's ID in metadata
- **AND** the user is redirected to Stripe's hosted checkout page

#### Scenario: Webhook grants Pro
- **WHEN** Stripe fires `checkout.session.completed`
- **THEN** the webhook verifies the signature
- **AND** PATCHes the PocketBase user record with `is_pro=true`

#### Scenario: Pro status persists
- **WHEN** a Pro user signs in on a different device
- **THEN** `is_pro=true` is read from PocketBase and the Pro features are
  available

---

### Requirement: Backend runs locally via Docker Compose

#### Scenario: Local dev startup
- **WHEN** a developer runs `docker compose up` in `backend/`
- **THEN** PocketBase is available at `http://localhost:8090`
- **AND** the admin UI is available at `http://localhost:8090/_/`

#### Scenario: Flutter connects to local backend
- **WHEN** Flutter is run with `--dart-define=POCKETBASE_URL=http://localhost:8090`
- **THEN** all repository calls target the local PocketBase instance
