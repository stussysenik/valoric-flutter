// The agent infrastructure — hosted MCP servers with per-user API keys.
//
// This is the seam that turns Valoric into a service: users get an API key,
// connect their AI agent (Claude, Cursor, VS Code) to Valoric's hosted MCP
// server, and pay per tool invocation via the credit system. Every call is
// metered, every call costs credits.
//
// The infrastructure has three layers:
//   1. [ApiKeyRegistry] — issues, validates, and revokes API keys
//   2. [MeteredMcpHandler] — wraps the MCP server, metering every tool call
//   3. [AgentGateway] — the HTTP/SSE endpoint that hosts the MCP protocol

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../mcp/mcp_protocol.dart';
import '../mcp/valoric_mcp_server.dart';
import '../ai/enhanced_mock_generator.dart';
import '../ai/generator.dart';
import 'credit_system.dart';

/// An API key — the credential that grants access to Valoric's agent infra.
class ApiKey {
  final String key;
  final String userId;
  final String name;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool revoked;

  const ApiKey({
    required this.key,
    required this.userId,
    required this.name,
    required this.createdAt,
    this.expiresAt,
    this.revoked = false,
  });

  bool get isValid =>
      !revoked && (expiresAt == null || DateTime.now().isBefore(expiresAt!));

  Map<String, Object?> toJson() => {
        'key': key,
        'userId': userId,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt?.toIso8601String(),
        'revoked': revoked,
      };

  factory ApiKey.fromJson(Map<String, Object?> json) => ApiKey(
        key: json['key'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        expiresAt: json['expiresAt'] != null
            ? DateTime.parse(json['expiresAt'] as String)
            : null,
        revoked: json['revoked'] as bool? ?? false,
      );
}

/// Manages API keys — issue, validate, revoke.
class ApiKeyRegistry {
  final Map<String, ApiKey> _keys = {}; // key -> ApiKey
  final Random _rng = Random.secure();

  /// Generate a new API key for a user.
  ApiKey issue({
    required String userId,
    required String name,
    Duration? expiresIn,
  }) {
    final key = _generateKey();
    final now = DateTime.now();
    final apiKey = ApiKey(
      key: key,
      userId: userId,
      name: name,
      createdAt: now,
      expiresAt: expiresIn != null ? now.add(expiresIn) : null,
    );
    _keys[key] = apiKey;
    return apiKey;
  }

  /// Validate an API key. Returns the key info if valid, null otherwise.
  ApiKey? validate(String key) {
    final apiKey = _keys[key];
    if (apiKey == null || !apiKey.isValid) return null;
    return apiKey;
  }

  /// Revoke an API key.
  bool revoke(String key) {
    final existing = _keys[key];
    if (existing == null) return false;
    _keys[key] = ApiKey(
      key: existing.key,
      userId: existing.userId,
      name: existing.name,
      createdAt: existing.createdAt,
      expiresAt: existing.expiresAt,
      revoked: true,
    );
    return true;
  }

  /// List all keys for a user.
  List<ApiKeys> listForUser(String userId) =>
      _keys.values.where((k) => k.userId == userId).toList();

  String _generateKey() {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final randomBytes = List<int>.generate(32, (_) => _rng.nextInt(256));
    final encoded = base64Url.encode(randomBytes).replaceAll('=', '');
    return 'vlc_$encoded';
  }

  /// Serialize for persistence.
  Map<String, Object?> toJson() => {
        'keys': [for (final k in _keys.values) k.toJson()],
      };

  /// Deserialize.
  factory ApiKeyRegistry.fromJson(Map<String, Object?> json) {
    final registry = ApiKeyRegistry();
    final keys = (json['keys'] as List? ?? [])
        .map((k) => ApiKey.fromJson(k as Map<String, Object?>))
        .toList();
    for (final k in keys) {
      registry._keys[k.key] = k;
    }
    return registry;
  }
}

/// A metered MCP handler — wraps the MCP server and charges credits per call.
///
/// Every tool invocation is intercepted: the handler checks the user's credit
/// balance, burns the appropriate amount, then delegates to the underlying MCP
/// server. If the user has insufficient credits, the call is refused.
class MeteredMcpHandler {
  final ValoricMcpServer _server;
  final CreditTracker _credits;
  final ApiKeyRegistry _apiKeys;

  MeteredMcpHandler({
    required ValoricMcpServer server,
    required CreditTracker credits,
    required ApiKeyRegistry apiKeys,
  })  : _server = server,
        _credits = credits,
        _apiKeys = apiKeys;

  /// Handle a JSON-RPC request with metering.
  /// Returns the response, or null for notifications.
  Future<Map<String, Object?>?> handle(
      String? apiKey, String line) async {
    // Decode the request.
    final msg = rpcDecode(line);
    if (msg == null) return null;

    if (msg is RpcRequest) {
      // Validate API key for tool calls.
      if (msg.method == 'tools/call') {
        if (apiKey == null) {
          return _errorResponse(msg.id, -32600,
              'API key required. Connect with: dart run bin/valoric_mcp.dart --key <key>');
        }
        final keyInfo = _apiKeys.validate(apiKey);
        if (keyInfo == null) {
          return _errorResponse(msg.id, -32600, 'Invalid or expired API key');
        }

        // Extract tool name for metering.
        final args = msg.params?['arguments'] as Map<String, Object?>? ?? {};
        final toolName = args['name'] as String? ?? 'unknown';
        final cost = CreditCost.forOp(_toolToOp(toolName));

        // Check credits.
        if (!_credits.canAfford(_toolToOp(toolName))) {
          return _errorResponse(msg.id, -32602,
              'Insufficient credits. Balance: ${_credits.balance}. Need: $cost. Purchase more at valoric.dev/pricing');
        }

        // Burn credits.
        _credits.burn(cost, 'mcp_$toolName', meta: {'userId': keyInfo.userId});
      }

      // Delegate to the underlying server.
      return await _server.handleLine(line);
    }

    // Notifications — no metering.
    return null;
  }

  String _toolToOp(String toolName) => switch (toolName) {
        'create_app' => 'generate',
        'export_html' => 'export_html',
        'export_dart' => 'export_dart',
        'validate_app' => 'eval',
        'get_ir_schema' => 'mcp_call',
        _ => 'mcp_call',
      };

  Map<String, Object?> _errorResponse(Object? id, int code, String message) {
    return RpcResponse(id, error: RpcError(code, message)).toJson();
  }
}

/// The agent gateway — HTTP/SSE endpoint that hosts the MCP protocol.
///
/// In production, this runs as a persistent server. For local development,
/// it can run on localhost. The gateway authenticates via API key (header
/// or query param) and meters every tool call.
class AgentGateway {
  final MeteredMcpHandler _handler;
  final int port;

  AgentGateway({
    required MeteredMcpHandler handler,
    this.port = 3080,
  }) : _handler = handler;

  /// Start the gateway. Blocks until the server is stopped.
  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    print('Valoric Agent Gateway listening on http://localhost:$port');

    await for (final request in server) {
      _handleRequest(request);
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final corsHeaders = {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    };

    // CORS preflight.
    if (request.method == 'OPTIONS') {
      corsHeaders.forEach((k, v) => request.response.headers.set(k, v));
      request.response.statusCode = 204;
      await request.response.close();
      return;
    }

    // Only accept POST.
    if (request.method != 'POST') {
      request.response.statusCode = 405;
      request.response.write('Method not allowed');
      await request.response.close();
      return;
    }

    // Extract API key from header or query.
    final apiKey = request.headers.value('Authorization')?.replaceFirst('Bearer ', '') ??
        request.uri.queryParameters['key'];

    // Read body.
    final body = await request.transform(utf8.decoder).join();

    // Handle via metered handler.
    final response = await _handler.handle(apiKey, body);

    corsHeaders.forEach((k, v) => request.response.headers.set(k, v));
    request.response.headers.set('Content-Type', 'application/json');

    if (response != null) {
      request.response.write(jsonEncode(response));
    }

    await request.response.close();
  }
}
