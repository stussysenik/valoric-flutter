/// Entitlement algebra — pure, IO-free, and testable on the VM.
///
/// A license key is the identity. There are no accounts and no user table; the
/// key is what the buyer receives at checkout and pastes back into the builder.
/// All money decisions derive from [CreditBalance.canGenerate], so a refusal
/// cannot be bypassed by a caller that forgets to check a separate flag.
library;

/// Crockford base32 excludes I, L, O and U so a key read aloud cannot be
/// mistaken for another key. The prefix makes the token recognizable in a
/// text field and in a support email.
const String _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
const String _prefix = 'VLR';

/// States of a license. `unknown` covers a missing or malformed key — it is a
/// real state, not an error, so the UI can render a helpful "Free" chip.
enum LicenseStatus { active, revoked, unknown }

/// The unit the buyer spends. Immutable by construction.
class CreditBalance {
  const CreditBalance({required this.remaining, required this.status});

  final int remaining;
  final LicenseStatus status;

  bool get canGenerate => remaining > 0 && status == LicenseStatus.active;

  @override
  bool operator ==(Object other) =>
      other is CreditBalance &&
      other.remaining == remaining &&
      other.status == status;

  @override
  int get hashCode => Object.hash(remaining, status);
}

/// A license and the balance it currently holds.
class License {
  const License({required this.key, required this.balance});

  final String key;
  final CreditBalance balance;
}

/// Validation and normalization of license keys. No network, no clock.
class LicenseKey {
  const LicenseKey._();

  /// Drops whitespace, upper-cases, and returns a canonical key string.
  /// Returns the input unchanged when it cannot be normalized — callers use
  /// [isValid] to decide, never the shape of this result.
  static String normalize(String raw) => raw.trim().toUpperCase().replaceAll(RegExp(r'\s'), '');

  /// True only for `VLR-XXXX-XXXX-XXXX` over the Crockford alphabet.
  static bool isValid(String raw) {
    final key = normalize(raw);
    if (key.length != 18) return false;
    if (!key.startsWith('$_prefix-')) return false;
    for (var i = 4; i < key.length; i++) {
      if (i == 8 || i == 13) {
        if (key[i] != '-') return false;
        continue;
      }
      if (!_alphabet.contains(key[i])) return false;
    }
    return true;
  }
}
