// Convex HTTP client for Flutter.
//
// Talks to the Convex backend via its REST API. Every server interaction
// (auth, credits, orgs, Stripe) goes through here so the Flutter app never
// touches localStorage for persistent state — Convex is the single source of
// truth. LocalStorage is used only for the ephemeral session (which user is
// signed in, which org is active).
//
// Convex HTTP API:
//   POST {siteUrl}/api/query    { path, args }
//   POST {siteUrl}/api/mutation { path, args }
//   POST {siteUrl}/api/action   { path, args }

import 'dart:convert';
import 'package:http/http.dart' as http;

class ConvexClient {
  final String siteUrl;
  final http.Client _http;

  ConvexClient({required this.siteUrl, http.Client? client})
      : _http = client ?? http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
      };

  Future<dynamic> _post(String kind, String path, Map<String, dynamic> args) async {
    final uri = Uri.parse('${_stripSlash(siteUrl)}/api/$kind');
    final resp = await _http.post(
      uri,
      headers: _headers,
      body: jsonEncode({'path': path, 'args': args}),
    );
    if (resp.statusCode != 200) {
      throw Exception(
        'Convex $kind $path failed (${resp.statusCode}): ${resp.body}',
      );
    }
    return jsonDecode(resp.body);
  }

  String _stripSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  // ── Queries ───────────────────────────────────────────────────────────────

  Future<dynamic> query(String path, Map<String, dynamic> args) =>
      _post('query', path, args);

  // ── Mutations ─────────────────────────────────────────────────────────────

  Future<dynamic> mutation(String path, Map<String, dynamic> args) =>
      _post('mutation', path, args);

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<dynamic> action(String path, Map<String, dynamic> args) =>
      _post('action', path, args);

  // ── Convenience wrappers ──────────────────────────────────────────────────

  Future<String> signIn({required String email, required String name}) async {
    final result = await mutation('users:signIn', {'email': email, 'name': name});
    return result['id'] as String;
  }

  Future<Map<String, dynamic>?> getUser({required String userId}) async {
    final result = await query('users:me', {'userId': userId});
    if (result == null) return null;
    return Map<String, dynamic>.from(result as Map);
  }

  Future<int> getBalance({required String userId}) async {
    final result = await query('credits:getBalance', {'userId': userId});
    return (result as num).toInt();
  }

  Future<bool> canAfford({required String userId, required String operation}) async {
    final result = await query('credits:canAfford', {
      'userId': userId,
      'operation': operation,
    });
    return result as bool;
  }

  Future<Map<String, dynamic>> burnCredits({
    required String userId,
    required String operation,
    Map<String, dynamic>? meta,
  }) async {
    final result = await mutation('credits:burn', {
      'userId': userId,
      'operation': operation,
      if (meta != null) 'meta': meta,
    });
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>> createCheckoutSession({
    required String packageId,
    required String userId,
    required String customerEmail,
    required String baseUrl,
  }) async {
    final result = await action('stripe:createCheckoutSession', {
      'packageId': packageId,
      'userId': userId,
      'customerEmail': customerEmail,
      'baseUrl': baseUrl,
    });
    return Map<String, dynamic>.from(result as Map);
  }

  Future<Map<String, dynamic>?> verifySession({required String stripeSessionId}) async {
    final result = await query('stripe:verifySession', {
      'stripeSessionId': stripeSessionId,
    });
    if (result == null) return null;
    return Map<String, dynamic>.from(result as Map);
  }

  /// Get transaction history for a user (newest first).
  Future<List<Map<String, dynamic>>> getTransactions({
    required String userId,
  }) async {
    final result = await query('credits:getTransactions', {'userId': userId});
    return (result as List)
        .map((t) => Map<String, dynamic>.from(t as Map))
        .toList();
  }

  Future<String> createOrganization({
    required String userId,
    required String name,
    String? slug,
  }) async {
    final result = await mutation('orgs:create', {
      'userId': userId,
      'name': name,
      if (slug != null) 'slug': slug,
    });
    return result as String;
  }

  Future<Map<String, dynamic>?> getOrganization({required String orgId}) async {
    final result = await query('orgs:getFull', {'orgId': orgId});
    if (result == null) return null;
    return Map<String, dynamic>.from(result as Map);
  }

  Future<List<Map<String, dynamic>>> listOrganizations({required String userId}) async {
    final result = await query('orgs:listForUser', {'userId': userId});
    return (result as List)
        .map((o) => Map<String, dynamic>.from(o as Map))
        .toList();
  }

  Future<String> createProject({
    required String orgId,
    required String name,
  }) async {
    final result = await mutation('orgs:createProject', {
      'orgId': orgId,
      'name': name,
    });
    return result as String;
  }

  Future<void> saveIrJson({
    required String projectId,
    required String irJson,
  }) async {
    await mutation('orgs:saveIrJson', {
      'projectId': projectId,
      'irJson': irJson,
    });
  }
}
