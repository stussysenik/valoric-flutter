# Kanban Board — spec

## Scenario: three live column counts render from derived cells

Given the kanban document is generated and rendered
Then the todo column badge shows "2"
And the doing column badge shows "1"
And the done column badge shows "0"

## Scenario: moving a card between columns updates both counts

Given the kanban document is rendered
When the user taps the move button for a card on the todo shelf (todo→doing)
Then the todo badge decrements by one (2 → 1)
And the doing badge increments by one (1 → 2)
And the done badge is unchanged (0)

## Scenario: a move button is a no-op when its card isn't in `from`

Given the kanban document is rendered (card d1 is in doing, not done)
When the user taps the "send d1 back" button (declared as done→doing)
Then all three counts are unchanged (move is a safe no-op: key not in `from`)

## Scenario: tapping a star flips only that row

Given the kanban document is rendered (three cards, all star=false)
Then three "false" star indicators render and no "true"
When the user taps the first star button
Then exactly one "true" indicator renders and two "false"
