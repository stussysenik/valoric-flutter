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

### Requirement: Deployment metadata
Each deployment SHALL record: app ID, IR hash, deployed timestamp, design system used,
and the user who deployed.

#### Scenario: View deployment details
- **WHEN** the user opens "My Deployments"
- **THEN** the system shows a list of all deployments with URL, date, design system,
  and a "Visit" action

### Requirement: Custom domain (Pro)
Pro subscribers SHALL be able to configure a custom domain for their deployed app.

#### Scenario: Add custom domain
- **WHEN** a Pro user enters a domain in the deployment settings
- **THEN** the system provides a CNAME record to configure; once DNS resolves, the app
  is served at the custom domain with HTTPS

#### Scenario: Custom domain not available
- **WHEN** the domain is already claimed by another user
- **THEN** the system rejects the domain with a clear "already taken" message
