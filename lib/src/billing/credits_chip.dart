/// The header chip. A control shows the value it holds: the remaining credits,
/// or the word "Free" when there is no license. The buy command is always
/// reachable from the same place.
library;

import 'package:flutter/material.dart';

import 'license.dart';

class CreditsChip extends StatelessWidget {
  const CreditsChip({
    super.key,
    required this.balance,
    required this.onBuy,
  });

  final CreditBalance? balance;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final label = balance?.canGenerate == true ? '${balance!.remaining}' : 'Free';
    return TextButton.icon(
      onPressed: onBuy,
      icon: const Icon(Icons.bolt_outlined, size: 14),
      label: Text('$label credits'),
    );
  }
}
