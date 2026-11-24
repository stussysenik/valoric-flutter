import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/billing/license.dart';

void main() {
  test('accepts a canonical key', () {
    expect(LicenseKey.isValid('VLR-7K3M-9QP2-XT4N'), isTrue);
  });

  test('rejects a wrong prefix, wrong length and ambiguous letters', () {
    expect(LicenseKey.isValid('ABC-7K3M-9QP2-XT4N'), isFalse);
    expect(LicenseKey.isValid('VLR-7K3M-9QP2'), isFalse);
    // Crockford base32 excludes I, L, O, U.
    expect(LicenseKey.isValid('VLR-IIII-OOOO-LLLL'), isFalse);
  });

  test('normalize trims, upper-cases and drops spaces', () {
    expect(
      LicenseKey.normalize('  vlr-7k3m-9qp2-xt4n '),
      'VLR-7K3M-9QP2-XT4N',
    );
  });

  test('zero credits cannot generate', () {
    const balance = CreditBalance(remaining: 0, status: LicenseStatus.active);
    expect(balance.canGenerate, isFalse);
  });

  test('a revoked license cannot generate even with credits', () {
    const balance = CreditBalance(remaining: 50, status: LicenseStatus.revoked);
    expect(balance.canGenerate, isFalse);
  });

  test('an active license with credits can generate', () {
    const balance = CreditBalance(remaining: 1, status: LicenseStatus.active);
    expect(balance.canGenerate, isTrue);
  });
}
