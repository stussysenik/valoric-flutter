## ADDED Requirements

### Requirement: Green test baseline
The system SHALL pass all tests in the suite before any feature work lands. The 11
currently-failing tests are the prerequisite for the live loop.

#### Scenario: Full suite green
- **WHEN** `flutter test` is run after this change
- **THEN** all tests pass (0 failures), including the previously-failing `root_scaffold`,
  `enhanced_mock_generator`, `emit`, and `parse` tests

#### Scenario: SaaS navigation works
- **WHEN** a user navigates between landing, builder, and dashboard surfaces
- **THEN** each surface renders its expected content (sidebar + header visible, marketing
  scaffold reachable, sign-in/sign-out preserves workspace)

### Requirement: Credit burn on successful generation
The system SHALL burn credits server-side only after a generation produces valid IR
(`PApp`). A refused or failed generation costs nothing.

#### Scenario: Successful generation burns credits
- **WHEN** a signed-in user with sufficient credits generates a prompt that parses to `PApp`
- **THEN** the system calls `credits:burn` (10 credits) and the balance decreases by exactly 10

#### Scenario: Refused generation burns nothing
- **WHEN** a generation produces `PRefusal` (gate 1 or gate 2 failure, or all 5 repair
  attempts exhausted)
- **THEN** the system displays the refusal and does NOT call `credits:burn`; balance is
  unchanged

#### Scenario: Generation throws (network/API failure)
- **WHEN** the generator throws before a document is produced
- **THEN** the system surfaces the error and does NOT burn credits

#### Scenario: Insufficient credits blocks generation
- **WHEN** a signed-in user has fewer than 10 credits and the live generator is active
- **THEN** the system blocks generation, shows the current balance, and surfaces the
  buy-credits flow

### Requirement: Cerebras as live default
The system SHALL use the Cerebras live generator when `VALORIC_GENERATOR=cerebras` and a
`CEREBRAS_API_KEY` is present; otherwise the mock generator runs (offline demo / free trial).

#### Scenario: Live generation path
- **WHEN** the app is launched with `--dart-define=VALORIC_GENERATOR=cerebras
  --dart-define=CEREBRAS_API_KEY=...`
- **THEN** `resolveGenerator` returns a `CerebrasGenerator` and generation calls the live API

#### Scenario: Offline fallback
- **WHEN** the app is launched without the generator define
- **THEN** `resolveGenerator` returns the `EnhancedMockGenerator` and no network is required

### Requirement: Connected landing → demo → builder flow
The system SHALL present one minimal, coherent flow: marketing landing with a live hero
MiniBuilder, and a "Start building" handoff to the builder that preserves context.

#### Scenario: Hero MiniBuilder generates
- **WHEN** a visitor types a prompt in the landing hero and clicks Generate
- **THEN** a working app renders inline within 60 seconds (the product is the demo)

#### Scenario: Start building hands off
- **WHEN** a visitor clicks "Start building" from the landing
- **THEN** the builder opens with the prompt context preserved

#### Scenario: Root scaffold nav is stable
- **WHEN** a user toggles between landing and builder surfaces
- **THEN** the correct surface renders with sidebar + header intact

### Requirement: Project export
The system SHALL export a generated app as a complete, runnable Flutter project
(multi-file, architecture-aware, with a `pubspec.yaml` resolving the correct dependencies).

#### Scenario: Export produces a project
- **WHEN** a user clicks "Export project" on a generated app
- **THEN** the system emits a `lib/` tree (main, core, data, features) + `pubspec.yaml` and
  offers it as a download

#### Scenario: Exported project is architecture-aware
- **WHEN** the generated app has an `architecture` annotation
- **THEN** the emitter selects Riverpod or BLoC per feature and emits the matching providers
  / blocs + the correct pubspec dependencies

#### Scenario: Export without annotation defaults to Riverpod
- **WHEN** the generated app has no `architecture` annotation
- **THEN** the emitter defaults every feature to Riverpod (the composition algorithm default)

### Requirement: Stripe test-mode verification
The system SHALL verify the payment loop (checkout → webhook → mint) against Stripe test
keys before any production deploy.

#### Scenario: Test checkout mints credits
- **WHEN** a test checkout session completes and Stripe fires `checkout.session.completed` to
  the Convex webhook (via Stripe CLI forwarding)
- **THEN** the webhook verifies the signature, marks the session completed, and mints the
  correct credit amount to the user

#### Scenario: Idempotent webhook
- **WHEN** the same `checkout.session.completed` event is delivered twice
- **THEN** the second delivery finds `status == "completed"` and mints nothing (no double-spend)
