## ADDED Requirements

### Requirement: Transaction history view
The system SHALL display a chronological list of all credit transactions to the user,
fetched from the `credits:getTransactions` query.

#### Scenario: View transactions
- **WHEN** the user opens "Billing" → "Transaction history"
- **THEN** the system shows each transaction: date, type (purchase/burn/referral/trial),
      amount (+/-), and resulting balance

#### Scenario: Transaction list ordered
- **WHEN** the transaction history loads
- **THEN** transactions are sorted reverse-chronological (newest first) and the running
      balance is computed and displayed alongside each row

#### Scenario: Empty transaction history
- **WHEN** a user has no transactions
- **THEN** the system shows an empty state: "No transactions yet. Your credit
      activity will appear here."

#### Scenario: Transaction type icons
- **WHEN** the transaction list renders
- **THEN** each transaction type has a distinct visual: purchase (arrow down / green),
      burn (arrow up / amber), trial (gift / blue), refund (rotate / purple)

#### Scenario: Transaction detail
- **WHEN** the user taps a transaction row
- **THEN** the system expands the row to show metadata: the operation that caused
      the burn, the package name for purchases, or the Stripe session ID (linked to
      Stripe dashboard for Pro users)

### Requirement: Transaction history filters
The user SHALL be able to filter the transaction list by type.

#### Scenario: Filter by purchase
- **WHEN** the user selects the "Purchases" filter
- **THEN** only transactions with positive amounts (purchase, trial, refund) are shown

#### Scenario: Filter by usage
- **WHEN** the user selects the "Usage" filter
- **THEN** only transactions with negative amounts (burn) are shown

#### Scenario: Clear filter
- **WHEN** the user selects "All" or clears the active filter
- **THEN** all transactions are shown

### Requirement: Free trial credits display
The transaction history SHALL clearly distinguish the initial 3 trial credits.

#### Scenario: Trial transaction visible
- **WHEN** a new user views their transaction history after signing in
- **THEN** the first transaction reads "Welcome trial: +3 credits" with a gift icon
      and the timestamp of account creation

#### Scenario: Trial balance shown
- **WHEN** the user views transaction history before any purchase
- **THEN** the running balance column shows 3 after the trial transaction, then
      decreases by 10 for each generation burn
