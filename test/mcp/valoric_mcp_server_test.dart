// Test the MCP server end-to-end by feeding JSON-RPC request lines into the
// public [handleLine] seam. No real stdio needed — the seam mirrors the read
// loop in run(). The cheap signal: initialize → tools/list → tools/call works.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/mcp/valoric_mcp_server.dart';

void main() {
  late ValoricMcpServer server;

  setUp(() {
    server = ValoricMcpServer(generator: const EnhancedMockGenerator());
  });

  /// Encode a JSON-RPC request, feed it to the server, decode the response.
  Future<Map<String, Object?>> call(String method, int id,
          [Map<String, Object?>? params]) async {
    final req = <String, Object?>{
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': params ?? {},
    };
    final resp = await server.handleLine(jsonEncode(req));
    expect(resp, isNotNull, reason: 'server returned null for $method');
    return resp!;
  }

  String extractText(Map<String, Object?> resp) {
    final result = resp['result'] as Map<String, Object?>;
    final raw = result['content'] as List;
    final first = raw[0] as Map<String, Object?>;
    return first['text'] as String;
  }

  /// Pull the raw JSON IR out of a create_app response.
  String extractIr(String text) {
    final start = text.indexOf('```json\n');
    expect(start, greaterThanOrEqualTo(0),
        reason: 'no JSON block in response: $text');
    final body = text.substring(start + '```json\n'.length);
    final end = body.indexOf('\n```');
    return end < 0 ? body : body.substring(0, end);
  }

  group('ValoricMcpServer', () {
    test('initialize returns server info and protocol version', () async {
      final resp = await call('initialize', 1);
      final info = resp['result'] as Map<String, Object?>;
      expect(info['protocolVersion'], '2024-11-05');
      expect((info['serverInfo'] as Map)['name'], 'valoric-mcp');
    });

    test('tools/list exposes exactly five tools', () async {
      final resp = await call('tools/list', 2);
      final tools = (resp['result'] as Map)['tools'] as List<dynamic>;
      expect(tools, hasLength(5));
      final names = tools.map((t) => (t as Map<String, Object?>)['name'] as String).toSet();
      expect(names, {
        'create_app',
        'validate_app',
        'export_html',
        'export_dart',
        'get_ir_schema',
      });
    });

    test('create_app generates a document that passes both gates', () async {
      final resp = await call('tools/call', 3, {
        'name': 'create_app',
        'arguments': {'prompt': 'a todo app with a list and add button'},
      });
      final result = resp['result'] as Map;
      expect(result['isError'], false);
      final text = extractText(resp);
      expect(text, contains('Generated:'));
      expect(text, contains('cells'));
      expect(text, contains('Passes both gates'));
    });

    test('validate_app accepts a generated IR', () async {
      final ir = extractIr(extractText(await call('tools/call', 1, {
        'name': 'create_app',
        'arguments': {'prompt': 'a counter app'},
      })));

      final resp = await call('tools/call', 2, {
        'name': 'validate_app',
        'arguments': {'ir': ir},
      });
      final text = extractText(resp);
      expect(text, contains('Valid'));
    });

    test('validate_app refuses invalid JSON', () async {
      final resp = await call('tools/call', 1, {
        'name': 'validate_app',
        'arguments': {'ir': 'not json at all'},
      });
      final result = resp['result'] as Map;
      expect(result['isError'], true);
    });

    test('export_html returns self-contained HTML', () async {
      final ir = extractIr(extractText(await call('tools/call', 1, {
        'name': 'create_app',
        'arguments': {'prompt': 'a landing page'},
      })));

      final resp = await call('tools/call', 2, {
        'name': 'export_html',
        'arguments': {'ir': ir},
      });
      final text = extractText(resp);
      expect(text, contains('Self-contained HTML'));
      expect(text, contains('<html'));
    });

    test('export_dart returns Flutter source', () async {
      final ir = extractIr(extractText(await call('tools/call', 1, {
        'name': 'create_app',
        'arguments': {'prompt': 'a form with name and email inputs'},
      })));

      final resp = await call('tools/call', 2, {
        'name': 'export_dart',
        'arguments': {'ir': ir},
      });
      final text = extractText(resp);
      expect(text, contains('Flutter/Dart source'));
      expect(text, contains('import'));
    });

    test('get_ir_schema returns the grammar contract', () async {
      final resp = await call('tools/call', 1, {
        'name': 'get_ir_schema',
        'arguments': {'topic': 'nodes'},
      });
      final text = extractText(resp);
      expect(text, contains('stack'));
      expect(text, contains('button'));
    });

    test('get_ir_schema with topic=all returns full contract', () async {
      final resp = await call('tools/call', 1, {
        'name': 'get_ir_schema',
        'arguments': {'topic': 'all'},
      });
      final text = extractText(resp);
      expect(text, contains('Document shape'));
      expect(text, contains('Cells'));
      expect(text, contains('Actions'));
    });

    test('unknown tool returns isError', () async {
      final resp = await call('tools/call', 1, {
        'name': 'nonexistent',
        'arguments': {},
      });
      final result = resp['result'] as Map;
      expect(result['isError'], true);
    });

    test('create_app with empty prompt returns isError', () async {
      final resp = await call('tools/call', 1, {
        'name': 'create_app',
        'arguments': {'prompt': ''},
      });
      final result = resp['result'] as Map;
      expect(result['isError'], true);
    });

    test('unknown method returns JSON-RPC error', () async {
      final req = jsonEncode({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'bogus',
        'params': <String, Object?>{},
      });
      final resp = await server.handleLine(req);
      expect(resp, isNotNull);
      expect(resp!['error'], isNotNull);
      expect((resp['error'] as Map)['code'], -32601);
    });

    test('handleLine returns null for blank lines', () async {
      final resp = await server.handleLine('   ');
      expect(resp, isNull);
    });

    test('handleLine returns null for notifications', () async {
      final req = jsonEncode({
        'jsonrpc': '2.0',
        'method': 'initialized',
        'params': <String, Object?>{},
      });
      final resp = await server.handleLine(req);
      expect(resp, isNull);
    });
  });
}
