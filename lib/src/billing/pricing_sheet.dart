/// Buy credits and restore a key. One sheet, three packs, one restore field.
/// A pack opens hosted checkout; a restored key is read back from the server so
/// the chip always shows the authoritative balance.
library;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'billing_client.dart';
import 'license.dart';
import 'packages.dart';

/// Returns true when a checkout URL was opened or a key was restored.
Future<bool> showPricingSheet(
  BuildContext context, {
  required BillingClient client,
  required Future<void> Function(String key) onRestored,
}) async {
  final restored = TextEditingController();
  var changed = false;

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Buy credits', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 4),
          const Text('One live generation costs one credit. Export is free.'),
          const SizedBox(height: 16),
          for (final pack in creditPackages)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: () async {
                  final url = await client.createCheckout(pack.id);
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                  if (context.mounted) Navigator.pop(context, true);
                },
                child: ListTile(
                  title: Text('${pack.label} · ${pack.credits}'),
                  trailing: Text(pack.displayPrice),
                ),
              ),
            ),
          const Divider(),
          TextField(
            controller: restored,
            decoration: const InputDecoration(
              labelText: 'Restore key',
              hintText: 'VLR-XXXX-XXXX-XXXX',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              final key = LicenseKey.normalize(restored.text);
              if (!LicenseKey.isValid(key)) return;
              onRestored(key);
              changed = true;
              Navigator.pop(context, true);
            },
            child: const Text('Restore'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  restored.dispose();
  return result ?? changed;
}
