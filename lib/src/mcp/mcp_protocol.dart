// The MCP protocol — a minimal JSON-RPC 2.0 envelope for tool servers.
//
// This is the seam: the Model Context Protocol defines a wire format (requests,
// responses, notifications) and a discovery handshake. The Valoric server speaks
// this protocol over stdio so any MCP host (Claude Desktop, Cursor, VS Code, …)
// can drive the kernel. The protocol types here are a closed algebra — every
// message variant is exhaustive, so a host that sends something unexpected is
// refused at the type level rather than silently dropped.

import 'dart:convert';

/// A JSON-RPC 2.0 request id — a string or int per the spec.
typedef RpcId = Object?;

/// A JSON-RPC 2.0 message envelope. Every inbound line is one of these; the
/// server pattern-matches and routes.
sealed class RpcMessage {
  const RpcMessage();
}

/// A request that expects a response.
class RpcRequest extends RpcMessage {
  final RpcId id;
  final String method;
  final Map<String, Object?>? params;
  const RpcRequest(this.id, this.method, {this.params});
}

/// A response to a request.
class RpcResponse extends RpcMessage {
  final RpcId id;
  final Object? result;
  final RpcError? error;
  const RpcResponse(this.id, {this.result, this.error});

  Map<String, Object?> toJson() {
    final m = <String, Object?>{'jsonrpc': '2.0', 'id': id};
    if (error != null) {
      m['error'] = {'code': error!.code, 'message': error!.message};
    } else {
      m['result'] = result;
    }
    return m;
  }
}

/// A notification — no response expected.
class RpcNotification extends RpcMessage {
  final String method;
  final Map<String, Object?>? params;
  const RpcNotification(this.method, {this.params});
}

/// A JSON-RPC error. [code] is the standard code; [message] is human-readable.
class RpcError {
  final int code;
  final String message;
  const RpcError(this.code, this.message);
}

/// Standard JSON-RPC error codes.
class RpcErrors {
  static const parseError = -32700;
  static const invalidRequest = -32600;
  static const methodNotFound = -32601;
  static const invalidParams = -32602;
  static const internalError = -32603;
}

/// An MCP tool definition — what `tools/list` returns.
class McpTool {
  final String name;
  final String description;
  final Map<String, Object?> inputSchema;
  const McpTool({
    required this.name,
    required this.description,
    required this.inputSchema,
  });

  Map<String, Object?> toJson() => {
        'name': name,
        'description': description,
        'inputSchema': inputSchema,
  };
}

/// The result of a tool call — a list of content blocks.
class McpToolResult {
  final List<Map<String, Object?>> content;
  final bool isError;
  const McpToolResult(this.content, {this.isError = false});

  Map<String, Object?> toJson() => {
        'content': content,
        'isError': isError,
      };

  /// A text-only success result.
  factory McpToolResult.text(String text) =>
      McpToolResult([{'type': 'text', 'text': text}]);

  /// A text-only error result.
  factory McpToolResult.error(String text) =>
      McpToolResult([{'type': 'text', 'text': text}], isError: true);
}

/// Serialize an object to a single JSON-RPC line (newline-delimited, per spec).
String rpcEncode(Object? obj) => '${jsonEncode(obj)}\n';

/// Parse one JSON-RPC message. Returns null for blank lines.
RpcMessage? rpcDecode(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;

  final Object? raw;
  try {
    raw = jsonDecode(trimmed);
  } on FormatException {
    throw const RpcError(RpcErrors.parseError, 'invalid JSON');
  }

  if (raw is! Map<String, Object?>) {
    throw const RpcError(RpcErrors.invalidRequest, 'message must be an object');
  }

  // A response has "result" or "error", no "method".
  if (raw.containsKey('method')) {
    final id = raw['id'];
    final method = raw['method'];
    if (method is! String) {
      throw const RpcError(
          RpcErrors.invalidRequest, '"method" must be a string');
    }
    final params = raw['params'] as Map<String, Object?>?;
    if (id != null) {
      return RpcRequest(id, method, params: params);
    }
    return RpcNotification(method, params: params);
  }

  // Response (from host — rare for a server, but handle gracefully).
  return RpcResponse(raw['id'],
      result: raw['result'],
      error: raw['error'] is Map<String, Object?>
          ? RpcError((raw['error'] as Map)['code'] as int? ?? -32603,
              (raw['error'] as Map)['message'] as String? ?? 'error')
          : null);
}

/// Build a JSON Schema (draft-07) object for a string property.
Map<String, Object?> _stringSchema(String description) => {
      'type': 'string',
      'description': description,
    };

/// Build a JSON Schema object property map from ordered entries.
Map<String, Object?> _objectSchema(
  List<MapEntry<String, Map<String, Object?>>> properties,
  List<String> required,
) {
  final ordered = <String, Object?>{};
  ordered['type'] = 'object';
  ordered['properties'] = {
    for (final p in properties) p.key: p.value,
  };
  ordered['required'] = required;
  return ordered;
}

/// The five tools the Valoric server exposes. Centralized so `tools/list` and
/// `tools/call` agree.
final List<McpTool> kValoricTools = [
  McpTool(
    name: 'create_app',
    description:
        'Generate a Valoric IR document from a natural-language prompt. '
        'Returns the raw JSON IR on success, or a refusal reason if the document '
        'fails the kernel\'s validation gates. The IR is pure data — state, '
        'derived views, and a UI tree — ready to render as a Flutter app.',
    inputSchema: _objectSchema(
      [
        MapEntry('prompt', _stringSchema(
          'A natural-language description of the app to build. '
          'Be specific: "a project dashboard with a KPI grid (3 metrics), '
          'an activity feed with 5 rows, and a New Project button".',
        )),
      ],
      ['prompt'],
    ),
  ),
  McpTool(
    name: 'validate_app',
    description:
        'Validate an IR document against the kernel\'s two parser gates. '
        'Returns "ok" with the parsed summary, or "refusal" with the gate, '
        'path, and message of the first failure found.',
    inputSchema: _objectSchema(
      [
        MapEntry('ir', _stringSchema(
          'The raw Valoric IR JSON document to validate.',
        )),
      ],
      ['ir'],
    ),
  ),
  McpTool(
    name: 'export_html',
    description:
        'Render an IR document to a self-contained HTML page. '
        'The HTML includes all styles, scripts, and the full app — '
        'ready to open in a browser or deploy.',
    inputSchema: _objectSchema(
      [
        MapEntry('ir', _stringSchema(
          'The raw Valoric IR JSON document to render.',
        )),
      ],
      ['ir'],
    ),
  ),
  McpTool(
    name: 'export_dart',
    description:
        'Generate a complete Flutter/Dart source file from an IR document. '
        'The output is a single lib/main.dart you can paste into a Flutter project '
        'and run with `flutter run`.',
    inputSchema: _objectSchema(
      [
        MapEntry('ir', _stringSchema(
          'The raw Valoric IR JSON document to transpile.',
        )),
      ],
      ['ir'],
    ),
  ),
  McpTool(
    name: 'get_ir_schema',
    description:
        'Return the complete IR grammar contract — the document shape, '
        'cell types, node kinds, actions, style tokens, and rules. '
        'Use this to understand exactly what a valid IR document looks like '
        'before generating one.',
    inputSchema: _objectSchema(
      [
        MapEntry('topic', _stringSchema(
          'Optional: narrow the response to one of '
          '"shape" | "cells" | "nodes" | "actions" | "styles" | "rules" | "all". '
          'Defaults to "all".',
        )),
      ],
      [],
    ),
  ),
];
