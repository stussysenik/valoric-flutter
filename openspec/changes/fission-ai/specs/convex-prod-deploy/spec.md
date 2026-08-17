## ADDED Requirements

### Requirement: Production Convex deployment
The Convex backend SHALL be deployed to production with the required environment variables set.

#### Scenario: Required env vars configured
- **WHEN** the Convex production deployment is live
- **THEN** `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, and `CONVEX_URL` are set in the Convex dashboard

#### Scenario: Stripe webhook endpoint configured
- **WHEN** the deployment is complete
- **THEN** the Stripe dashboard webhook endpoint points to `https://<deployment>.convex.site/stripe-webhook`

### Requirement: Production Flutter web build
The Flutter web build SHALL be compiled with production Convex URL and live generator enabled.

#### Scenario: Build with production config
- **WHEN** building for production
- **THEN** the build uses `--dart-define=CONVEX_URL=<prod> --dart-define=VALORIC_GENERATOR=cerebras --dart-define=STRIPE_PUBLISHABLE_KEY=<pk_live>`

#### Scenario: Static build deployable
- **WHEN** `flutter build web --release` completes
- **THEN** the output in `build/web/` is a static site deployable to Vercel

### Requirement: Environment parity
The same feature flags and Convex URL mechanism SHALL work in both development (`npx convex dev`) and production.

#### Scenario: Local dev
- **WHEN** running locally
- **THEN** the builder points at the local Convex deployment URL

#### Scenario: Production
- **WHEN** deployed
- **THEN** the builder points at the production Convex deployment URL
