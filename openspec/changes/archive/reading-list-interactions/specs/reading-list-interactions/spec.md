# Capability: reading-list-interactions

## ADDED Requirements

### Requirement: a reading list with live per-shelf counters

The generated-app library SHALL include a reading list document with two shelves
(`unread`/`read`), each a list of `{key,title,fav}` records with fixed keys. Each shelf's
count badge SHALL be driven by a `count()` derived int cell (`from:{fn:'count',
of:{cell:'<shelf>'}}`) rendered through a `show-int` edge, so the badge re-evaluates in
`pulse` when the shelf's list changes.

#### Scenario: moving a book updates both shelves' live counts

- **WHEN** a user moves a book from the unread shelf to the read shelf,
- **THEN** the unread badge decrements and the read badge increments, without a manual
  refresh.

`count()` on a `VList` yields `VInt(items.length)` (`ir.dart:~593`); `readFn('count')` is
the only collection λ reachable in parsed JSON (`ir.dart:~1121`).

### Requirement: per-row favorites via row-scoped toggle

Each book row SHALL render a favorite button that toggles that row's `fav` field and an
indicator reflecting it. The toggle SHALL be row-scoped via `toggle` on a path
(`{root:'<shelf>', steps:[{k:'row',v:''},{k:'field',v:'fav'}]}`), so `bindRow` lands the
flip on exactly the pressed item.

#### Scenario: tapping favorite flips exactly that row's indicator

- **WHEN** a user taps a row's favorite button,
- **THEN** exactly that row's indicator flips (true↔false) and the other rows are unchanged.

### Requirement: moving books between shelves via literal-key move

The document SHALL move books between shelves using `AMove`. Because `move`'s `key` is a
literal string (`parse.dart:~336`), a per-row move button inside `each` is not expressible;
the move buttons SHALL therefore be authored outside the `each`, one per fixed-key book.

#### Scenario: a move button shuttles its book to the read shelf

- **WHEN** a user taps a book's move button,
- **THEN** that book is removed from the unread list and appended to the read list, and
  both shelves' live counters reflect the move.
