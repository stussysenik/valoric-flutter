## ADDED Requirements

### Requirement: One-click deploy
The system SHALL deploy a generated app to a publicly accessible URL with a single action
from the user.

#### Scenario: Deploy to Valoric subdomain
- **WHEN** the user clicks "Deploy" on a generated app
- **THEN** the system exports the app as static HTML/CSS/JS, uploads to CDN, and returns
  a URL in the format `<app-id>.valoric.app` within 30 seconds

#### Scenario: Deploy succeeds
- **WHEN** the deploy pipeline completes
- **THEN** the user sees a success confirmation with the URL, a "Copy link" button,
  and an "Open in new tab" action

#### Scenario: Deploy fails
- **WHEN** the export or upload fails
- **THEN** the system displays an error message and does NOT charge credits; the user
  can retry without penalty

#### Scenario: Deploy in progress
- **WHEN** the user initiates a deploy
- **THEN** the system shows a progress indicator with the current step
      ("Exporting…", "Uploading…", "Finalizing…") and disables the Deploy button
      until the deploy completes or fails

#### Scenario: Deploy cancelled
- **WHEN** the user cancels an in-progress deploy
- **THEN** the system halts the pipeline, discards any partial upload, and returns
      the builder to its prior state with no side effects

### Requirement: Deployment URL stability
The system SHALL maintain a stable URL for each deployed version. Re-deploying the same
app version SHALL return the same URL.

#### Scenario: Re-deploy same version
- **WHEN** the user deploys, makes no changes, and deploys again
- **THEN** the system returns the same URL (content-addressed by IR hash)

#### Scenario: Deploy after edit
- **WHEN** the user edits the app and deploys again
- **THEN** the system creates a new URL (new content hash) and marks the previous
      deployment as "previous version"

#### Scenario: URL format
- **WHEN** a deploy completes
- **THEN** the URL follows the format `<sanitized-app-name>-<short-hash>.valoric.app`
      where `short-hash` is the first 8 characters of the IR content hash

### Requirement: Deployment metadata
Each deployment SHALL record: app ID, IR hash, deployed timestamp, design system used,
and the user who deployed.

#### Scenario: View deployment details
- **WHEN** the user opens "My Deployments"
- **THEN** the system shows a list of all deployments with URL, date, design system,
      and a "Visit" action

#### Scenario: Deployment history ordered
- **WHEN** the user views "My Deployments"
- **THEN** deployments are sorted reverse-chronological (newest first) and grouped
      by app name

#### Scenario: Delete deployment
- **WHEN** the user deletes a deployment from "My Deployments"
- **THEN** the system removes the deployment record and invalidates the URL; the
      app is no longer accessible at that address

### Requirement: Deploy uses static export
The deploy pipeline SHALL use the static HTML/CSS/JS export path (the existing
`WebEmit.render` function), not server-side rendering.

#### Scenario: Static export
- **WHEN** a deploy is initiated
- **THEN** the system calls `WebEmit.render(app)` to produce a self-contained HTML
      document and uploads it to the CDN as an `index.html`

#### Scenario: Self-contained artifact
- **WHEN** the deployed HTML is served
- **THEN** it contains all CSS, JavaScript, and inline assets — no external
      dependencies beyond the Valoric CDN domain

#### Scenario: Interactive elements work after deploy
- **WHEN** a user visits a deployed app and taps a button that triggers a `NScreen`
      teleport
- **THEN** the app navigates to the target screen using the embedded JavaScript
      runtime (the same `Eval.press` logic, compiled to JS)

### Requirement: Deploy design system
The system SHALL deploy the app using the currently selected design system and record
it in the deployment metadata.

#### Scenario: Deploy respects active design system
- **WHEN** the user has "carbon" selected and clicks Deploy
- **THEN** the deployed app renders in the carbon design system

#### Scenario: Re-deploy preserves design system
- **WHEN** the user re-deploys without changing the design system
- **THEN** the deployment metadata records the same design system as the previous
      deploy

### Requirement: Custom domain (Pro)
Pro subscribers SHALL be able to configure a custom domain for their deployed app.

#### Scenario: Add custom domain
- **WHEN** a Pro user enters a domain in the deployment settings
- **THEN** the system provides a CNAME record to configure; once DNS resolves, the app
      is served at the custom domain with HTTPS

#### Scenario: Custom domain not available
- **WHEN** the domain is already claimed by another user
- **THEN** the system rejects the domain with a clear "already taken" message

#### Scenario: Custom domain DNS not yet resolved
- **WHEN** a Pro user enters a domain but the CNAME does not yet resolve
- **THEN** the system shows a "Waiting for DNS" state with the required CNAME target
      and a "Check again" action

#### Scenario: Remove custom domain
- **WHEN** a Pro user removes a custom domain from a deployment
- **THEN** the domain is released back to the pool and HTTPS provisioning for it
      is revoked; the app remains accessible at its `valoric.app` subdomain

### Requirement: Deploy credit gating
Deploying an app SHALL cost credits (5 credits per deploy). The mock generator path
remains free.

#### Scenario: Deploy burns credits
- **WHEN** a signed-in user with sufficient credits deploys with the live generator
- **THEN** exactly 5 credits are deducted on successful deploy

#### Scenario: Deploy free for mock
- **WHEN** a user deploys with the mock generator active
- **THEN** no credits are deducted

#### Scenario: Insufficient credits block deploy
- **WHEN** a user with fewer than 5 credits attempts to deploy
- **THEN** the system displays "Not enough credits" with a "Buy credits" button and
      does NOT initiate the deploy pipeline

### Requirement: Deploy observability
Every deploy attempt SHALL be logged with its outcome for debugging.

#### Scenario: Deploy logged
- **WHEN** a deploy completes or fails
- **THEN** the system records: timestamp, userId, irHash, designSystem, durationMs,
      success/failure, error message (if any)
