/// HTTP boundary to the five billing endpoints. Every failure is typed so the
/// builder can decide whether to show a buy sheet, a retry, or a support hint.
/// The [http.Client] is injected; tests use `MockClient` and never touch a
/// socket, matching the Cerebras generator seam.
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'license.dart';

/// A billing failure the UI can act on. Sealed so the handler is exhaustive.
sealed class BillingFailure implements Exception {
  const BillingFailure(this.message);

  final String message;

  @override
  String toString() => 'BillingFailure($message)';
}

class NetworkFailure extends BillingFailure {
  const NetworkFailure(super.message);
}

class ServerFailure extends BillingFailure {
  const ServerFailure(super.message);
}

class InsufficientCredits extends BillingFailure {
  const InsufficientCredits(super.message);
}

/// Same origin on web, an explicit dart-define on native, a public fallback.
Uri defaultBillingBaseUrl() {
  const override = String.fromEnvironment('VALORIC_API_URL');
  if (override.isNotEmpty) return Uri.parse(override);
  final base = Uri.base;
  if (base.scheme == 'http' || base.scheme == 'https') return base;
  return Uri.parse('https://valoric.dev');
}

/// Talks to the Vercel functions. Stateless and re-entrant.
class BillingClient {
  const BillingClient({required this.baseUrl, required this.client});

  final Uri baseUrl;
  final http.Client client;

  Uri _endpoint(String path) => baseUrl.resolve(path);

  Future<http.Response> _send(
    String path, {
    String method = 'GET',
    Map<String, String>? body,
  }) async {
    try {
      final request = http.Request(method, _endpoint(path))
        ..headers['Content-Type'] = 'application/json';
      if (body != null) request.body = jsonEncode(body);
      return await client.send(request).then(http.Response.fromStream);
    } on SocketException {
      throw const NetworkFailure('No connection to the billing service');
    } on http.ClientException {
      throw const NetworkFailure('Billing request did not complete');
    }
  }

  /// Returns the hosted Stripe Checkout URL.
  Future<Uri> createCheckout(String packageId) async {
    final response = await _send(
      '/api/create-checkout-session',
      method: 'POST',
      body: {'packageId': packageId},
    );
    if (response.statusCode != 200) _fail(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Uri.parse(decoded['url'] as String);
  }

  /// Null while the webhook has not landed yet — the success page polls.
  Future<String?> licenseForSession(String sessionId) async {
    final encoded = Uri.encodeComponent(sessionId);
    final response = await _send('/api/license?session_id=$encoded');
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) _fail(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['key'] as String?;
  }

  /// Current allowance for a key.
  Future<CreditBalance> balance(String key) async {
    final encoded = Uri.encodeComponent(key);
    final response = await _send('/api/license?key=$encoded');
    if (response.statusCode != 200) _fail(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final status = switch (decoded['status']) {
      'active' => LicenseStatus.active,
      'revoked' => LicenseStatus.revoked,
      _ => LicenseStatus.unknown,
    };
    return CreditBalance(
      remaining: decoded['remaining'] as int,
      status: status,
    );
  }

  /// Spends one credit and returns what is left.
  Future<int> consume(String key) async {
    final response = await _send(
      '/api/consume',
      method: 'POST',
      body: {'key': key},
    );
    if (response.statusCode != 200) _fail(response);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['remaining'] as int;
  }

  Never _fail(http.Response response) {
    if (response.statusCode == 402) {
      throw InsufficientCredits('No credits remaining');
    }
    throw ServerFailure('Billing service returned ${response.statusCode}');
  }
}
