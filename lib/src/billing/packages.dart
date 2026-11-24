/// Credit packs. The prices and amounts are mirrored exactly in
/// `api/create-checkout-session.js`; a drift between the two would show a buyer
/// one price and charge another. Keep both files in the same change.
library;

/// One purchasable pack.
class CreditPackage {
  const CreditPackage({
    required this.id,
    required this.label,
    required this.credits,
    required this.priceCents,
  });

  final String id;
  final String label;
  final int credits;
  final int priceCents;

  String get displayPrice => '\$${priceCents ~/ 100}';
}

/// The three packs sold at checkout.
const List<CreditPackage> creditPackages = [
  CreditPackage(id: 'starter', label: 'Starter', credits: 10, priceCents: 900),
  CreditPackage(id: 'pro', label: 'Pro', credits: 50, priceCents: 3900),
  CreditPackage(id: 'team', label: 'Team', credits: 200, priceCents: 14900),
];
