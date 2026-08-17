// The Valoric MCP server entry point.
//
// Run with: dart run bin/valoric_mcp.dart
// Configure in Claude Desktop / Cursor / VS Code as a stdio MCP server:
//
//   {
//     "mcpServers": {
//       "valoric": {
//         "command": "dart",
//         "args": ["run", "/path/to/valoric-flutter/bin/valoric_mcp.dart"]
//       }
//     }
//   }
//
// The server exposes five tools: create_app, validate_app, export_html,
// export_dart, get_ir_schema. It uses the offline mock generator by default;
// pass --cerebras-key to use the live LLM.

import 'dart:io';

import 'package:valoric/src/ai/cerebras_generator.dart';
import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/mcp/valoric_mcp_server.dart';

Future<void> main(List<String> args) async {
  final generator = _resolveGenerator(args);
  final server = ValoricMcpServer(generator: generator);
  await server.run();
}

Generator _resolveGenerator(List<String> args) {
  // --cerebras-key <key>
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--cerebras-key' && i + 1 < args.length) {
      final key = args[i + 1];
      if (key.isNotEmpty) {
        return CerebrasGenerator(apiKey: key);
      }
    }
  }
  return const EnhancedMockGenerator();
}
