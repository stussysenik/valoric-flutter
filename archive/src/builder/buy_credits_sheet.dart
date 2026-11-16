// Buy-credits sheet — modal package selector. Shows Starter/Pro/Team with
// credit count and price. Checkout calls ConvexClient.createCheckoutSession
// then redirects the browser to Stripe Checkout.

import 'package:flutter/material.dart';

import '../cloud/convex_client.dart';
import '../cloud/credit_system.dart';
import 'convex_redirect.dart';

/// Shows the buy-credits bottom sheet. Returns when dismissed.
Future<void> showBuyCreditsSheet(
  BuildContext context, {
  required ConvexClient client,
  required String userId,
  required String email,
  required String baseUrl,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _BuyCreditsSheet(
      client: client,
      userId: userId,
      email: email,
      baseUrl: baseUrl,
    ),
  );
}

class _BuyCreditsSheet extends StatefulWidget {
  final ConvexClient client;
  final String userId;
  final String email;
  final String baseUrl;

  const _BuyCreditsSheet({
    required this.client,
    required this.userId,
    required this.email,
    required this.baseUrl,
  });

  @override
  State<_BuyCreditsSheet> createState() => _BuyCreditsSheetState();
}

class _BuyCreditsSheetState extends State<_BuyCreditsSheet> {
  String? _selectedPackage;
  bool _checkingOut = false;
  String? _error;

  Future<void> _checkout() async {
    if (_selectedPackage == null || _checkingOut) return;

    setState(() {
      _checkingOut = true;
      _error = null;
    });

    try {
      final result = await widget.client.createCheckoutSession(
        packageId: _selectedPackage!,
        userId: widget.userId,
        customerEmail: widget.email,
        baseUrl: widget.baseUrl,
      );
      final url = result['url'] as String?;
      if (url == null || url.isEmpty) {
        setState(() => _error = 'No checkout URL returned');
        return;
      }
      if (mounted) Navigator.of(context).pop();
      redirectToUrl(url);
    } catch (e) {
      setState(() => _error = 'Checkout failed: $e');
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: media.viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Buy credits',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Pick a package to top up. Credits never expire.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          for (final pkg in CreditPackages.all)
            _PackageTile(
              pkg: pkg,
              selected: _selectedPackage == pkg.id,
              onTap: () => setState(() => _selectedPackage = pkg.id),
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _selectedPackage != null && !_checkingOut
                ? _checkout
                : null,
            child: _checkingOut
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Checkout'),
          ),
        ],
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  final CreditPackage pkg;
  final bool selected;
  final VoidCallback onTap;

  const _PackageTile({
    required this.pkg,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final perCredit = pkg.priceCents / pkg.credits;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                // ignore: deprecated_member_use
                groupValue: selected ? true : null,
                // ignore: deprecated_member_use
                onChanged: (_) => onTap(),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pkg.name, style: theme.textTheme.titleMedium),
                    Text(
                      pkg.description ?? '',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${pkg.priceDollars.toStringAsFixed(0)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${pkg.credits} credits'
                    ' · ${perCredit.toStringAsFixed(2)}¢/cr',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
