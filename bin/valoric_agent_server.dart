// The Valoric hosted agent server — run this to start the agent infrastructure.
//
// Usage:
//   dart run bin/valoric_agent_server.dart
//
// This starts an HTTP server on port 3080 that hosts the MCP protocol.
// Users connect their AI agents with an API key. Every tool call is metered
// and charged to the user's credit balance.
//
// Environment variables:
//   STRIPE_SECRET_KEY     — Stripe secret key for payment processing
//   STRIPE_PRICE_STARTER  — Stripe price ID for Starter package
//   STRIPE_PRICE_PRO      — Stripe price ID for Pro package
//   STRIPE_PRICE_TEAM     — Stripe price ID for Team package
//   VALORIC_API_KEY       — Admin API key for managing the server

import 'dart:io';

import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/cloud/agent_gateway.dart';
import 'package:valoric/src/cloud/credit_system.dart';
import 'package:valoric/src/mcp/valoric_mcp_server.dart';

Future<void> main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '3080') ?? 3080;

  // Initialize the credit system with some demo credits.
  final credits = CreditTracker();
  // Mint demo credits for testing.
  credits.mint(100, 'demo_signup', meta: {'reason': 'initial demo credits'});

  // Initialize the API key registry.
  final apiKeys = ApiKeyRegistry();
  // Issue a demo key.
  final demoKey = apiKeys.issue(
    userId: 'demo-user',
    name: 'Demo Key',
    expiresIn: const Duration(days: 30),
  );

  // Create the MCP server.
  final mcpServer = ValoricMcpServer(generator: const EnhancedMockGenerator());

  // Create the metered handler.
  final handler = MeteredMcpHandler(
    server: mcpServer,
    credits: credits,
    apiKeys: apiKeys,
  );

  // Create and start the gateway.
  final gateway = AgentGateway(handler: handler, port: port);

  // Print startup info.
  _printBanner();
  _print('');
  const埠 = 3080;
  _print('🌐 Gateway:   http://localhost:$port');
  _print('');
  _print('🔑 Demo API Key: ${demoKey.key}');
  _print('   (expires: ${demoKey.expiresAt})');
  _print('');
  _print('💰 Demo Credits: ${credits.balance}');
  _print('');
  _print('📊 Pricing:');
  for (final pkg in CreditPackages.all) {
    _print('   ${pkg.name}: ${pkg.credits} credits for \$${pkg.priceDollars.toStringAsFixed(0)}');
  }
  _print('');
  _print('🔧 Connect your AI agent:');
  _print('   {');
  _print('     "mcpServers": {');
  _print('       "valoric": {');
  _print('         "command": "curl",');
  _print('         "args": ["-X", "POST", "-H", "Content-Type: application/json",');
  _print('                  "-H", "Authorization: Bearer ${demoKey.key}",');
  _print('                  "-d", "@-", "http://localhost:$port"]');
  _print('       }');
  _print('     }');
  _print('   }');
  _print('');
  _print('─' * 50);

  await gateway.start();
}

void _print(String msg) {
  stdout.writeln(msg);
}

void _printBanner() {
  _print('');
  _print('┌─────────────────────────────────────────────┐');
  _print('│  Valoric Cloud — Agent Infrastructure       │');
  _print('│  Hosted MCP Server with Credit Metering     │');
  _print('└─────────────────────────────────────────────┘');
}
