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

#### Scenario: Pro subscription renews
- **WHEN** the Stripe billing period ends and payment succeeds
- **THEN** the subscription continues, `currentPeriodEnd` is advanced 30 days, and
      Pro features remain active

#### Scenario: Pro payment fails (dunning)
- **WHEN** Stripe reports `invoice.payment_failed` for a Pro subscriber
- **THEN** the system retries per Stripe's retry schedule; after final failure, the
      subscription is marked `past_due` and the user receives an email to update their
      payment method; Pro features are retained for 14 days grace period before revert

#### Scenario: Re-subscribe after cancel
- **WHEN** a previously-canceled user re-subscribes
- **THEN** a new Stripe subscription is created, `is_pro` becomes true again, and the
      user regains access to Pro features; previous deployments and custom domains are
      NOT automatically restored (user must reconfigure)

### Requirement: Subscription lifecycle via Stripe webhook
The system SHALL process Stripe subscription events to keep the `subscriptions`
table in sync.

#### Scenario: Subscription created
- **WHEN** Stripe fires `customer.subscription.created`
- **THEN** the system inserts a `subscriptions` row with `status: 'active'`,
      `currentPeriodEnd`, and `stripeSubscriptionId`

#### Scenario: Subscription updated
- **WHEN** Stripe fires `customer.subscription.updated`
- **THEN** the system updates the `subscriptions` row with the new `status` and
      `currentPeriodEnd`

#### Scenario: Subscription deleted
- **WHEN** Stripe fires `customer.subscription.deleted`
- **THEN** the system marks the subscription `status: 'canceled'` and sets
      `is_pro = false` on the user record

#### Scenario: Subscription past due
- **WHEN** Stripe fires `customer.subscription.updated` with `status: 'past_due'`
- **THEN** the system marks the subscription `status: 'past_due'` and schedules a
      grace-period check for 14 days later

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

#### Scenario: Private app access control
- **WHEN** a non-team member attempts to access a private app via direct link
- **THEN** the system returns an "Access denied" response; the app's IR is not
      exposed to unauthorized users

#### Scenario: Make private app public
- **WHEN** a Pro user toggles "Public" on a private app
- **THEN** the app reappears in the gallery (if it was previously published) and
      is accessible to anyone

### Requirement: Team seats
Pro subscribers SHALL be able to invite team members (up to 5 seats on the base Pro plan).

#### Scenario: Invite team member
- **WHEN** a Pro user invites a teammate by email
- **THEN** the system sends an invite email; upon acceptance, the teammate gets access
      to the shared project

#### Scenario: Seat limit enforced
- **WHEN** a Pro user with 5 active seats attempts to invite a 6th
- **THEN** the system displays "Seat limit reached. Upgrade to add more."

#### Scenario: Remove team member
- **WHEN** a Pro user removes a teammate from the project
- **THEN** the teammate loses access to the project and the seat is freed; the
      removed member retains any clones they previously made

#### Scenario: Invite already-member
- **WHEN** a Pro user invites someone already on the team
- **THEN** the system displays "Already a team member" and does not create a duplicate

#### Scenario: Invite non-registered email
- **WHEN** a Pro user invites an email not yet registered with Valoric
- **THEN** the system sends an invite with a sign-up link; the seat is reserved as
      `pending` until the invitee registers, then becomes `active`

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

#### Scenario: Priority indicator
- **WHEN** a Pro user submits a generation request while the queue is congested
- **THEN** the system displays "Priority queue position: N" where N reflects only
      the users ahead who are also Pro or higher

### Requirement: Subscription management UI
Pro subscribers SHALL be able to view and manage their subscription from a
"Billing" section.

#### Scenario: View subscription status
- **WHEN** a Pro user opens "Billing"
- **THEN** the system shows: current plan ($29/mo Pro), status (active/past_due),
      next billing date, and number of team seats used

#### Scenario: Update payment method
- **WHEN** a Pro user clicks "Update payment method"
- **THEN** the system opens a Stripe-hosted portal or Stripe Elements form to collect
      the new card; on success, the subscription continues uninterrupted

#### Scenario: View invoices
- **WHEN** a Pro user clicks "Billing history"
- **THEN** the system shows a list of past invoices with date, amount, status, and
      a link to the Stripe-hosted invoice PDF

#### Scenario: Cancel subscription from Billing
- **WHEN** a Pro user clicks "Cancel subscription" and confirms
- **THEN** the system calls Stripe to cancel at period end, displays a confirmation
      with the last day of service, and retains Pro features until that date
