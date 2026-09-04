// The Valoric MCP server — the deep module that wraps the entire kernel behind
// the MCP protocol seam.
//
// Five tools (create_app, validate_app, export_html, export_dart, get_ir_schema)
// sit behind one interface: the MCP JSON-RPC handler. The implementation is the
// whole Valoric stack — Generator → parseApp → Eval → Emit. The MCP host never
// sees the kernel; it sees tools. This is depth: a lot of behaviour behind a
// small interface.
//
// The server is stateless across calls (re-entrant, like the Generator seam) —
// each tool call is independent, and the kernel's immutability guarantees no
// call can corrupt another.

import 'dart:convert';
import 'dart:io';

import '../ai/enhanced_mock_generator.dart';
import '../ai/generator.dart';
import '../ai/system_prompt.dart';
import '../emit/dart_code_gen.dart';
import '../emit/web_emit.dart';
import '../eval/eval.dart';
import '../ir/ir.dart' hide Path;
import '../ir/parse.dart';
import 'mcp_protocol.dart';

/// The Valoric MCP server. Owns the generator and the protocol handler; the host
/// communicates over stdin/stdout.
class ValoricMcpServer {
  final Generator generator;

  ValoricMcpServer({required this.generator});

  /// Run the server: read JSON-RPC lines from stdin, write responses to stdout.
  /// Blocks until stdin closes.
  Future<void> run() async {
    final lines = stdin
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in lines) {
      final response = await _handleLine(line);
      if (response != null) {
        stdout.write(rpcEncode(response.toJson()));
      }
    }
  }

  /// Public test seam: handle one JSON-RPC line, return the response (or null
  /// for notifications/blank lines). Mirrors the read loop in [run] so tests
  /// can drive the server without stdio.
  Future<Map<String, Object?>?> handleLine(String line) async {
    final msg = rpcDecode(line);
    if (msg == null) return null;
    if (msg is RpcRequest) {
      final resp = await _dispatch(msg);
      return resp.toJson();
    }
    return null;
  }

  Future<RpcResponse?> _handleLine(String line) async {
    final msg = rpcDecode(line);
    if (msg == null) return null;
    if (msg is RpcRequest) {
      return _dispatch(msg);
    }
    // Notifications (e.g. initialized) need no response.
    return null;
  }

  Future<RpcResponse> _dispatch(RpcRequest req) async {
    try {
      return switch (req.method) {
        'initialize' => _handleInitialize(req.id),
        'tools/list' => _handleToolsList(req.id),
        'tools/call' => await _handleToolCall(req.id, req.params),
        _ => RpcResponse(
            req.id,
            error: RpcError(
                RpcErrors.methodNotFound, 'unknown method "${req.method}"')),
      };
    } on RpcError catch (e) {
      return RpcResponse(req.id, error: e);
    } catch (e) {
      return RpcResponse(
          req.id,
          error: RpcError(RpcErrors.internalError, e.toString()));
    }
  }

  RpcResponse _handleInitialize(RpcId id) {
    return RpcResponse(id, result: {
      'protocolVersion': '2024-11-05',
      'capabilities': {
        'tools': {},
      },
      'serverInfo': {
        'name': 'valoric-mcp',
        'version': '0.1.0',
      },
    });
  }

  RpcResponse _handleToolsList(RpcId id) {
    return RpcResponse(id, result: {
      'tools': [for (final t in kValoricTools) t.toJson()],
    });
  }

  Future<RpcResponse> _handleToolCall(RpcId id, Map<String, Object?>? params) async {
    final name = params?['name'];
    if (name is! String) {
      return RpcResponse(
          id,
          error: const RpcError(
              RpcErrors.invalidParams, '"name" must be a string'));
    }
    final args = (params?['arguments'] as Map<String, Object?>?) ?? {};

    final McpToolResult result;
    switch (name) {
      case 'create_app':
        result = await _toolCreateApp(args);
      case 'validate_app':
        result = _toolValidateApp(args);
      case 'export_html':
        result = _toolExportHtml(args);
      case 'export_dart':
        result = _toolExportDart(args);
      case 'get_ir_schema':
        result = _toolGetIrSchema(args);
      default:
        result = McpToolResult.error('unknown tool "$name"');
    }

    return RpcResponse(id, result: result.toJson());
  }

  // --- Tool implementations -------------------------------------------------

  Future<McpToolResult> _toolCreateApp(Map<String, Object?> args) async {
    final prompt = args['prompt'];
    if (prompt is! String || prompt.trim().isEmpty) {
      return McpToolResult.error(
          'create_app requires a non-empty "prompt" string');
    }

    final generated = await generator.generate(Prompt(prompt));
    final parsed = parseApp(generated.json);

    return switch (parsed) {
      PApp(app: final app) => () {
          final nodeCount = _countNodes(app);
          final summary = 'Generated: ${app.cells.length} cells, '
              '$nodeCount nodes, ${app.edges.length} edges. '
              'Passes both gates.';
          final combined = '$summary\n\n```json\n${generated.json}\n```';
          return McpToolResult.text(combined);
        }(),
      PRefusal(refusal: final r) => McpToolResult.error(
          'Generation refused by ${r.gate} at "${r.path}": ${r.msg}\n\n'
          'Raw output:\n```json\n${generated.json}\n```'),
    };
  }

  McpToolResult _toolValidateApp(Map<String, Object?> args) {
    final ir = args['ir'];
    if (ir is! String || ir.trim().isEmpty) {
      return McpToolResult.error(
          'validate_app requires a non-empty "ir" string');
    }

    final parsed = parseApp(ir);
    return switch (parsed) {
      PApp(app: final app) => () {
          final issues = WebEmit.verify(app);
          final nodeCount = _countNodes(app);
          final buf = StringBuffer();
          buf.writeln('✅ Valid — passes both gates.');
          buf.writeln('${app.cells.length} cells, $nodeCount nodes, '
              '${app.edges.length} edges.');
          if (issues.isNotEmpty) {
            buf.writeln('\nVisual quality notes:');
            for (final i in issues) {
              buf.writeln('  • $i');
            }
          }
          return McpToolResult.text(buf.toString());
        }(),
      PRefusal(refusal: final r) => McpToolResult.error(
          '❌ Refused by ${r.gate} at "${r.path}": ${r.msg}'),
    };
  }

  McpToolResult _toolExportHtml(Map<String, Object?> args) {
    final ir = args['ir'];
    if (ir is! String || ir.trim().isEmpty) {
      return McpToolResult.error(
          'export_html requires a non-empty "ir" string');
    }

    final parsed = parseApp(ir);
    return switch (parsed) {
      PApp(app: final app) => () {
          final html = WebEmit.render(app);
          return McpToolResult.text(
            'Self-contained HTML (${html.length} bytes):\n\n```html\n$html\n```',
          );
        }(),
      PRefusal(refusal: final r) => McpToolResult.error(
          'Cannot export — ${r.gate} at "${r.path}": ${r.msg}'),
    };
  }

  McpToolResult _toolExportDart(Map<String, Object?> args) {
    final ir = args['ir'];
    if (ir is! String || ir.trim().isEmpty) {
      return McpToolResult.error(
          'export_dart requires a non-empty "ir" string');
    }

    final parsed = parseApp(ir);
    return switch (parsed) {
      PApp(app: final app) => () {
          final code = DartCodeGenerator(app).generate();
          return McpToolResult.text(
            'Flutter/Dart source (${code.split('\n').length} lines):\n\n```dart\n$code\n```',
          );
        }(),
      PRefusal(refusal: final r) => McpToolResult.error(
          'Cannot export — ${r.gate} at "${r.path}": ${r.msg}'),
    };
  }

  McpToolResult _toolGetIrSchema(Map<String, Object?> args) {
    final topic = args['topic'] as String? ?? 'all';
    final prompt = kIrSystemPrompt;

    return switch (topic) {
      'all' => McpToolResult.text(prompt),
      'shape' || 'cells' || 'nodes' || 'actions' || 'styles' || 'rules' =>
        McpToolResult.text(_extractSection(prompt, topic)),
      _ => McpToolResult.error(
          'Unknown topic "$topic". Use: shape, cells, nodes, actions, styles, rules, all'),
    };
  }

  String _extractSection(String prompt, String topic) {
    // The system prompt is a markdown document with ## headings. Extract the
    // section whose heading contains the topic keyword.
    final lines = prompt.split('\n');
    final buf = StringBuffer();
    var inSection = false;
    String? currentHeading;

    for (final line in lines) {
      if (line.startsWith('## ')) {
        if (inSection) break; // hit the next section — stop
        currentHeading = line;
        if (line.toLowerCase().contains(topic)) {
          inSection = true;
          buf.writeln(line);
          continue;
        }
      }
      if (inSection) buf.writeln(line);
    }

    if (buf.isEmpty) {
      // Fallback: return the whole prompt with a note.
      return 'Section "$topic" not found separately. Full contract:\n\n$prompt';
    }
    return buf.toString();
  }

  int _countNodes(App app) {
    var count = 0;
    void walk(NodeKind k) {
      count++;
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(app.root.k);
    return count;
  }
}
