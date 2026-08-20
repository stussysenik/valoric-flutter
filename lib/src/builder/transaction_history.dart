// Transaction history — a chronological ledger of credit events.
//
// Shows every credit transaction for the user: mints (purchases, trial
// credits) and burns (generation, export). Each row shows the type icon,
// reason, amount (color-coded +/-), and timestamp. Reads from
// ConvexClient.getTransactions.

import 'package:flutter/material.dart';

import '../cloud/convex_client.dart';
import 'app_theme.dart';
import 'convex_session.dart';

/// A single credit transaction — immutable record of a credit event.
class CreditTransaction {
  final String id;
  final int amount; // positive = mint, negative = burn
  final String reason;
  final DateTime createdAt;
  final Map<String, dynamic> meta;

  const CreditTransaction({
    required this.id,
    required this.amount,
    required this.reason,
    required this.createdAt,
    this.meta = const {},
  });

  bool get isMint => amount > 0;
  bool get isBurn => amount < 0;

  factory CreditTransaction.fromConvex(Map<String, dynamic> json) {
    return CreditTransaction(
      id: json['_id'] as String? ?? '',
      amount: (json['amount'] as num).toInt(),
      reason: json['reason'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        json['createdAt'] as int,
      ),
      meta: (json['meta'] as Map<String, dynamic>?) ?? const {},
    );
  }
}

/// Transaction type — drives icon, color, and filter bucket.
enum TransactionType { purchase, burn, trial, refund }

/// Which filter is active for the transaction list.
enum TransactionFilter { all, purchases, usage }

/// Transaction history panel — shows the full credit ledger with filters,
/// type-specific icons, running balance, and expandable detail rows.
class TransactionHistory extends StatefulWidget {
  final ConvexClient client;
  final ConvexSession session;

  const TransactionHistory({
    super.key,
    required this.client,
    required this.session,
  });

  @override
  State<TransactionHistory> createState() => _TransactionHistoryState();
}

class _TransactionHistoryState extends State<TransactionHistory> {
  List<CreditTransaction>? _transactions;
  bool _loading = true;
  String? _error;
  TransactionFilter _filter = TransactionFilter.all;
  String? _expandedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = widget.session.userId;
    if (userId == null) {
      setState(() {
        _loading = false;
        _error = 'Not signed in';
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final raw = await widget.client.getTransactions(userId: userId);
      if (!mounted) return;
      setState(() {
        _transactions = raw
            .map(CreditTransaction.fromConvex)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to load transactions';
      });
    }
  }

  /// Apply the active filter. Purchases = positive amounts (purchase, trial,
  /// refund). Usage = negative amounts (burn). All = everything.
  List<CreditTransaction> get _filtered {
    final txs = _transactions ?? [];
    switch (_filter) {
      case TransactionFilter.all:
        return txs;
      case TransactionFilter.purchases:
        return txs.where((t) => t.amount > 0).toList();
      case TransactionFilter.usage:
        return txs.where((t) => t.amount < 0).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fgMuted = BuilderTheme.fgMutedOf(context);

    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            style: TextStyle(color: fgMuted, fontSize: 12),
          ),
        ),
      );
    }

    final allTxs = _transactions ?? [];
    if (allTxs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_outlined,
                  size: 28, color: fgMuted.withValues(alpha: 0.5)),
              const SizedBox(height: 8),
              Text(
                'No transactions yet.\nYour credit activity will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: fgMuted, fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _filtered;
    // Compute running balance from the FULL list (newest→oldest), then
    // index into it so each filtered row still shows the correct balance.
    final balances = _runningBalance(allTxs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header + filter pills ────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Text(
                'TRANSACTIONS',
                style: TextStyle(
                  color: fgMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: _load,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.refresh,
                    size: 14,
                    color: fgMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        _buildFilterPills(fgMuted),
        const Divider(height: 1),
        if (filtered.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No ${_filter == TransactionFilter.purchases ? "purchases" : "usage"} yet.',
                  style: TextStyle(color: fgMuted, fontSize: 12),
                ),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final tx = filtered[i];
                final idx = allTxs.indexOf(tx);
                return _TransactionRow(
                  tx: tx,
                  runningBalance: balances[idx],
                  expanded: _expandedId == tx.id,
                  onTap: () => setState(() {
                    _expandedId = _expandedId == tx.id ? null : tx.id;
                  }),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildFilterPills(Color fgMuted) {
    final pills = [
      (TransactionFilter.all, 'All'),
      (TransactionFilter.purchases, 'Purchases'),
      (TransactionFilter.usage, 'Usage'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Row(
        children: [
          for (final (filter, label) in pills) ...[
            _FilterPill(
              label: label,
              active: _filter == filter,
              onTap: () => setState(() {
                _filter = filter;
                _expandedId = null;
              }),
            ),
            if (filter != TransactionFilter.usage) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  /// Compute the running balance at each row (newest→oldest order). The
  /// balance at index i is the sum of all amounts from the START down to
  /// and including i — ie. the balance the user had AFTER that transaction.
  List<int> _runningBalance(List<CreditTransaction> txs) {
    final result = <int>[];
    var sum = 0;
    // Walk oldest→newest to accumulate, then reverse.
    for (var i = txs.length - 1; i >= 0; i--) {
      sum += txs[i].amount;
      result.insert(0, sum);
    }
    return result;
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accentOf(context);
    final border = BuilderTheme.borderOf(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? accent.withValues(alpha: 0.5) : border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? accent : fgMuted,
            fontSize: 10.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final CreditTransaction tx;
  final int runningBalance;
  final bool expanded;
  final VoidCallback onTap;

  const _TransactionRow({
    required this.tx,
    required this.runningBalance,
    required this.expanded,
    required this.onTap,
  });

  TransactionType get _type {
    final r = tx.reason;
    if (r.contains('trial') || r.contains('welcome')) return TransactionType.trial;
    if (r.contains('refund')) return TransactionType.refund;
    if (tx.isBurn) return TransactionType.burn;
    return TransactionType.purchase;
  }

  ({IconData icon, Color color, String label}) _style(TransactionType type) {
    return switch (type) {
      TransactionType.purchase => (
          icon: Icons.arrow_downward_rounded,
          color: Colors.green.shade600,
          label: 'Purchase'
        ),
      TransactionType.burn => (
          icon: Icons.arrow_upward_rounded,
          color: Colors.amber.shade700,
          label: 'Usage'
        ),
      TransactionType.trial => (
          icon: Icons.card_giftcard_outlined,
          color: Colors.blue.shade500,
          label: 'Trial'
        ),
      TransactionType.refund => (
          icon: Icons.restart_alt_rounded,
          color: Colors.purple.shade500,
          label: 'Refund'
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final style = _style(_type);
    final sign = tx.isMint ? '+' : '';

    return InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                // Type icon
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(style.icon, size: 14, color: style.color),
                ),
                const SizedBox(width: 10),
                // Reason + date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _formatReason(tx.reason),
                            style: TextStyle(color: fg, fontSize: 12),
                          ),
                          if (_type == TransactionType.trial) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade500.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'TRIAL',
                                style: TextStyle(
                                  color: Colors.blue.shade500,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(tx.createdAt),
                        style: TextStyle(color: fgMuted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                // Amount + running balance
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$sign${tx.amount}',
                      style: TextStyle(
                        color: style.color,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      '$runningBalance cr',
                      style: TextStyle(color: fgMuted, fontSize: 9),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: fgMuted,
                ),
              ],
            ),
          ),
          // Expandable detail
          if (expanded)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailLine('Type', style.label, fg, fgMuted),
                  _detailLine('Reason', tx.reason, fg, fgMuted),
                  _detailLine('Balance after', '$runningBalance credits', fg, fgMuted),
                  if (tx.meta.isNotEmpty)
                    for (final entry in tx.meta.entries)
                      _detailLine(
                        _camelToLabel(entry.key),
                        '${entry.value}',
                        fg,
                        fgMuted,
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _detailLine(String k, String v, Color fg, Color fgMuted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(k, style: TextStyle(color: fgMuted, fontSize: 10)),
          ),
          Expanded(
            child: Text(v, style: TextStyle(color: fg, fontSize: 10)),
          ),
        ],
      ),
    );
  }

  String _camelToLabel(String s) => s
      .replaceAllMapped(RegExp(r'[A-Z]'), (m) => ' ${m.group(0)}')
      .replaceFirstMapped(RegExp(r'^\w'), (m) => m.group(0)!.toUpperCase());

  String _formatReason(String reason) {
    if (reason.startsWith('purchase_')) {
      final pkg = reason.substring(9);
      return 'Purchase (${pkg[0].toUpperCase()}${pkg.substring(1)})';
    }
    if (reason.startsWith('export_')) {
      return 'Export (${reason.substring(7)})';
    }
    if (reason.contains('trial') || reason.contains('welcome')) {
      return 'Welcome trial: +${reason.contains('3') ? '3' : ''} credits';
    }
    return reason.replaceAll('_', ' ').replaceAllMapped(
        RegExp(r'^\w'), (m) => m.group(0)!.toUpperCase());
  }

  String _formatDate(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${t.month}/${t.day}/${t.year % 100}';
  }
}
