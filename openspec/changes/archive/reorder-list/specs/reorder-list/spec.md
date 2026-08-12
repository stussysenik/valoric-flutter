# Reorder List — spec

## Scenario: initial order renders a,b,c,d

Given the ranked document is generated and rendered
Then the rows read in order: Write specs, Prototype, Review design, Ship it
And the pos sequence is 1, 2, 3, 4

## Scenario: moving b before a reorders to b,a,c,d

Given the ranked document is rendered
When the user taps "Move Prototype up" (move b before a)
Then the row order is Prototype, Write specs, Review design, Ship it

## Scenario: moving c before a brings c to the front

Given the ranked document is rendered
When the user taps "Move Review design to top" (move c before a)
Then the row order is Review design, Write specs, Prototype, Ship it
