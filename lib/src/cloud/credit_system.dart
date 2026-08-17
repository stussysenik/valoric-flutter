// The credit system — usage-based billing for Valoric Cloud.
//
// A deep module: one interface ([CreditTracker]) sits behind an immutable ledger
// of transactions. Credits are minted (purchased), burned (used for generation),
// or refunded. Every generation costs credits; every API call costs credits.
// The tracker is local-first (in-memory + localStorage) so it works offline and
// syncs to a backend later.
//
// Credit pricing (generations cost credits based on output quality):
//   - Generate one-pager: 10 credits
//   - Export HTML: 2 credits
//   - Export Dart: 3 credits
//   - Run evals: 1 credit
//   - MCP API call: 1 credit per tool invocation
//
// Credit packages (purchased via Stripe):
//   - Starter: 100 credits for $9
//   - Pro: 500 credits for $39
//   - Team: 2000 credits for $149

import 'dart:convert';
import 'dart:io';

/// A credit transaction — the only unit of change in the ledger.
/// Immutable: every credit event creates a new transaction.
class Transaction {
  final String id;
  final DateTime at;
  final int amount; // positive = mint, negative = burn
  final String reason;
  final Map<String, Object?> meta;

  const Transaction({
    required this.id,
    required this.at,
    required this.amount,
    required this.reason,
    this.meta = const {},
  });

  bool get isMint => amount > 0;
  bool get isBurn => amount < 0;

  Map<String, Object?> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'amount': amount,
        'reason': reason,
        'meta': meta,
      };

  factory Transaction.fromJson(Map<String, Object?> json) => Transaction(
        id: json['id'] as String,
        at: DateTime.parse(json['at'] as String),
        amount: json['amount'] as int,
        reason: json['reason'] as String,
        meta: (json['meta'] as Map<String, Object?>) ?? const {},
      );
}

/// Credit packages available for purchase.
class CreditPackage {
  final String id;
  final String name;
  final int credits;
  final int priceCents;
  final String? description;

  const CreditPackage({
    required this.id,
    required this.name,
    required this.credits,
    required this.priceCents,
    this.description,
  });

  double get priceDollars => priceCents / 100;

  /// Stripe price ID (set after creating the product in Stripe dashboard).
  String? get stripePriceId => switch (id) {
        'starter' => Platform.environment['STRIPE_PRICE_STARTER'],
        'pro' => Platform.environment['STRIPE_PRICE_PRO'],
        'team' => Platform.environment['STRIPE_PRICE_TEAM'],
        _ => null,
      };

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'credits': credits,
        'priceCents': priceCents,
        'description': description,
      };
}

/// The three credit packages. Centralized so pricing lives in one place.
// Source of truth for credit packages — must match convex/stripe.ts PACKAGES.
// $9 = 100 credits (10 generations), $39 = 500 credits (50 generations),
// $149 = 2000 credits (200 generations). CreditCost.generate = 10.
class CreditPackages {
  static const starter = CreditPackage(
    id: 'starter',
    name: 'Starter',
    credits: 100,
    priceCents: 900,
    description: '100 credits — 10 generations, perfect for trying Valoric',
  );

  static const pro = CreditPackage(
    id: 'pro',
    name: 'Pro',
    credits: 500,
    priceCents: 3900,
    description: '500 credits — 50 generations, for regular use',
  );

  static const team = CreditPackage(
    id: 'team',
    name: 'Team',
    credits: 2000,
    priceCents: 14900,
    description: '2000 credits — 200 generations, for teams and agencies',
  );

  static const all = [starter, pro, team];

  static CreditPackage? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Cost of each operation, in credits.
class CreditCost {
  static const generate = 10;
  static const exportHtml = 2;
  static const exportDart = 3;
  static const eval = 1;
  static const mcpCall = 1;

  /// Cost for a given operation name.
  static int forOp(String op) => switch (op) {
        'generate' => generate,
        'export_html' => exportHtml,
        'export_dart' => exportDart,
        'eval' => eval,
        'mcp_call' => mcpCall,
        _ => 1,
      };
}

/// The credit tracker — owns the ledger and enforces balance.
class CreditTracker {
  final List<Transaction> _transactions;
  final String Function() _idGen;

  CreditTracker({List<Transaction>? transactions, String Function()? idGen})
      : _transactions = transactions ?? [],
        _idGen = idGen ?? _defaultIdGen;

  static String _defaultIdGen() =>
      '${DateTime.now().microsecondsSinceEpoch}_${DateTime.now().millisecondsSinceEpoch}';

  /// Current balance (sum of all transaction amounts).
  int get balance => _transactions.fold(0, (sum, t) => sum + t.amount);

  /// Total credits ever minted.
  int get totalMinted =>
      _transactions.where((t) => t.isMint).fold(0, (sum, t) => sum + t.amount);

  /// Total credits ever burned.
  int get totalBurned =>
      _transactions.where((t) => t.isBurn).fold(0, (sum, t) => sum + t.amount);

  /// All transactions in chronological order.
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// Mint credits (add to balance). Returns the transaction.
  Transaction mint(int amount, String reason, {Map<String, Object?>? meta}) {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    final tx = Transaction(
      id: _idGen(),
      at: DateTime.now(),
      amount: amount,
      reason: reason,
      meta: meta ?? {},
    );
    _transactions.add(tx);
    return tx;
  }

  /// Burn credits (subtract from balance). Returns the transaction.
  /// Throws [InsufficientCredits] if balance is too low.
  Transaction burn(int amount, String reason, {Map<String, Object?>? meta}) {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    if (balance < amount) {
      throw InsufficientCredits(balance, amount);
    }
    final tx = Transaction(
      id: _idGen(),
      at: DateTime.now(),
      amount: -amount,
      reason: reason,
      meta: meta ?? {},
    );
    _transactions.add(tx);
    return tx;
  }

  /// Attempt to burn credits. Returns true if successful, false if insufficient.
  bool tryBurn(int amount, String reason, {Map<String, Object?>? meta}) {
    if (balance < amount) return false;
    burn(amount, reason, meta: meta);
    return true;
  }

  /// Check if balance is sufficient for an operation.
  bool canAfford(String operation) => balance >= CreditCost.forOp(operation);

  /// Get usage stats for the last N days.
  Map<String, int> usageSince(DateTime since) {
    final stats = <String, int>{};
    for (final t in _transactions) {
      if (t.isBurn && t.at.isAfter(since)) {
        stats[t.reason] = (stats[t.reason] ?? 0) + t.amount.abs();
      }
    }
    return stats;
  }

  /// Serialize to JSON for persistence.
  Map<String, Object?> toJson() => {
        'transactions': [for (final t in _transactions) t.toJson()],
        'balance': balance,
      };

  /// Deserialize from JSON.
  factory CreditTracker.fromJson(Map<String, Object?> json) {
    final txs = (json['transactions'] as List)
        .map((t) => Transaction.fromJson(t as Map<String, Object?>))
        .toList();
    return CreditTracker(transactions: txs);
  }
}

/// Thrown when a burn exceeds the available balance.
class InsufficientCredits implements Exception {
  final int balance;
  final int required;
  const InsufficientCredits(this.balance, this.required);

  @override
  String toString() =>
      'InsufficientCredits: need $required credits, have $balance';
}
