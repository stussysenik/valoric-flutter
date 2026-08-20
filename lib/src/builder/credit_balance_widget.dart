// Credit balance indicator — shows the current balance in the builder top bar
// with a "Buy credits" button. Reads balance from ConvexClient.getBalance on
// demand (passed in by parent).

import 'package:flutter/material.dart';

import '../cloud/convex_client.dart';
import '../cloud/credit_system.dart';
import 'convex_session.dart';
import 'transaction_history.dart';

class CreditBalanceWidget extends StatelessWidget {
  final int? balance;
  final bool loading;
  final VoidCallback? onBuyCredits;
  final VoidCallback? onShowHistory;
  final VoidCallback? onRefresh;

  const CreditBalanceWidget({
    super.key,
    required this.balance,
    this.loading = false,
    this.onBuyCredits,
    this.onShowHistory,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balanceText = balance == null ? '—' : '$balance';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: 'Credits remaining',
          child: InkWell(
            onTap: onRefresh,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bolt,
                    size: 14,
                    color: balance != null && balance! > 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                  const SizedBox(width: 4),
                  if (loading)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 1.5),
                    )
                  else
                    Text(
                      balanceText,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontFeatures: [const FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          height: 24,
          child: OutlinedButton(
            onPressed: onBuyCredits,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              textStyle: theme.textTheme.labelSmall,
            ),
            child: const Text('Buy'),
          ),
        ),
        if (onShowHistory != null) ...[
          const SizedBox(width: 4),
          SizedBox(
            height: 24,
            child: OutlinedButton(
              onPressed: onShowHistory,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                textStyle: theme.textTheme.labelSmall,
              ),
              child: const Text('History'),
            ),
          ),
        ],
      ],
    );
  }
}
