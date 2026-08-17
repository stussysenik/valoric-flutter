## ADDED Requirements

### Requirement: Publish to gallery
The system SHALL allow a user to publish a generated app to the public gallery with a title,
description, category, and tags.

#### Scenario: Publish flow
- **WHEN** the user clicks "Publish" on a generated app and fills in title, description,
  category, and tags
- **THEN** the system creates a `galleryItem` record with status `published` and displays
  a success message with the gallery URL

#### Scenario: Required fields
- **WHEN** the user attempts to publish without a title or category
- **THEN** the system highlights the missing fields and prevents submission

#### Scenario: Unpublish
- **WHEN** the user opens their published app and clicks "Unpublish"
- **THEN** the gallery item is removed from public view but retained in the user's
  project list

### Requirement: Gallery browsing
The system SHALL display a browsable catalog of published apps with filtering by category
and sorting by newest/popular.

#### Scenario: Browse gallery
- **WHEN** a user visits the gallery page
- **THEN** the system shows a grid of published apps with thumbnail, title, author,
  star count, and category badge

#### Scenario: Filter by category
- **WHEN** the user selects a category filter (e.g., "Dashboard", "Form", "Landing")
- **THEN** the gallery shows only apps in that category

#### Scenario: Sort by popular
- **WHEN** the user selects "Popular" sort
- **THEN** the gallery orders apps by star count descending

### Requirement: Clone from gallery
The system SHALL allow any signed-in user to clone a gallery app into their own project,
creating an editable copy.

#### Scenario: Clone action
- **WHEN** a user clicks "Clone" on a gallery app
- **THEN** the system copies the IR into the user's project list as a new project
  (cloned from the original) and opens it in the builder

#### Scenario: Clone attribution
- **WHEN** a cloned app is viewed
- **THEN** the system displays "Cloned from <original author>" with a link back to
  the original gallery item

### Requirement: Star / like
The system SHALL allow signed-in users to star gallery apps. Each user can star an app once.

#### Scenario: Star an app
- **WHEN** a user clicks the star button on a gallery app
- **THEN** the star count increments and the star is filled; clicking again unstars it

#### Scenario: Star requires sign-in
- **WHEN** a signed-out user clicks star
- **THEN** the system prompts sign-in before recording the star

### Requirement: Gallery moderation
The system SHALL provide a moderation mechanism to remove inappropriate content.

#### Scenario: Report item
- **WHEN** a user reports a gallery item
- **THEN** the system records the review and hides the item if it exceeds a report threshold

#### Scenario: Seeded content at launch
- **WHEN** the gallery launches
- **THEN** it SHALL contain at least 20 seeded apps across categories, marked as
  "Staff Pick" to ensure quality baseline
