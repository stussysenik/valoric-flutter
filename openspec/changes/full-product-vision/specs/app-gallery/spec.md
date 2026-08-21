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

#### Scenario: Publish generates thumbnail
- **WHEN** the user publishes an app
- **THEN** the system renders the IR to a static HTML preview and stores a thumbnail
      snapshot (base64 PNG or SVG) alongside the gallery item for grid display

#### Scenario: Republish after edit
- **WHEN** the user edits a published app and clicks "Update in gallery"
- **THEN** the existing `galleryItem` record is updated with the new IR snapshot and
      thumbnail; the gallery URL remains the same

### Requirement: Gallery categories
The gallery SHALL support a fixed set of categories for published apps.

#### Scenario: Available categories
- **WHEN** the user opens the publish form or gallery filter
- **THEN** the categories are: Dashboard, Form, Landing, Chat, E-commerce, Portfolio,
      Blog, Utility, Game, Other

#### Scenario: Default category
- **WHEN** the user does not select a category
- **THEN** the publish form prevents submission (category is required)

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

#### Scenario: Sort by newest
- **WHEN** the user selects "Newest" sort
- **THEN** the gallery orders apps by publishedAt descending

#### Scenario: Search gallery
- **WHEN** the user types in the gallery search bar
- **THEN** the system filters apps by title, description, and tags (case-insensitive
      substring match) and updates the grid in real time

#### Scenario: Gallery pagination
- **WHEN** the gallery contains more than 24 apps
- **THEN** the system shows 24 per page with a "Load more" button at the bottom;
      previously-loaded pages remain rendered (infinite scroll pattern)

#### Scenario: Empty gallery
- **WHEN** no apps match the current filter/search
- **THEN** the system shows "No apps found" with a suggestion to clear filters or
      be the first to publish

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

#### Scenario: Clone requires sign-in
- **WHEN** a signed-out user clicks Clone
- **THEN** the system prompts sign-in before creating the clone

#### Scenario: Clone produces independent copy
- **WHEN** a user clones an app and modifies it
- **THEN** the changes affect only the clone; the original gallery app is unchanged

### Requirement: Star / like
The system SHALL allow signed-in users to star gallery apps. Each user can star an app once.

#### Scenario: Star an app
- **WHEN** a user clicks the star button on a gallery app
- **THEN** the star count increments and the star is filled; clicking again unstars it

#### Scenario: Star requires sign-in
- **WHEN** a signed-out user clicks star
- **THEN** the system prompts sign-in before recording the star

#### Scenario: Star count display
- **WHEN** a gallery app card renders
- **THEN** the star count is shown next to the star icon, formatted compactly
      (e.g., "1.2k" for 1200+)

#### Scenario: Starred filter
- **WHEN** a signed-in user selects "Starred" in the gallery
- **THEN** only apps the user has starred are shown

### Requirement: Gallery moderation
The system SHALL provide a moderation mechanism to remove inappropriate content.

#### Scenario: Report item
- **WHEN** a user reports a gallery item
- **THEN** the system records the report and hides the item if it exceeds a report
      threshold (3 reports from distinct users)

#### Scenario: Seeded content at launch
- **WHEN** the gallery launches
- **THEN** it SHALL contain at least 20 seeded apps across categories, marked as
      "Staff Pick" to ensure quality baseline

#### Scenario: Staff Pick badge
- **WHEN** a gallery item has the `staffPick` flag
- **THEN** a "Staff Pick" badge appears on the card and the item is pinned to the
      top of the "Newest" sort for 7 days after publishing

#### Scenario: Report requires sign-in
- **WHEN** a signed-out user attempts to report an item
- **THEN** the system prompts sign-in before recording the report

#### Scenario: Cannot report own item
- **WHEN** the author of a gallery item clicks "Report"
- **THEN** the system displays "You cannot report your own app" and does not record
      a report
