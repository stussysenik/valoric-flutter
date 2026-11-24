// Valoric for Flutter — the builder is the product surface.
//
// A prompt becomes a live, interactive app: a natural-language sentence goes
// into the left rail, the LLM returns Valoric IR JSON, the two-gate parser is
// the judge, and a passing document renders live in the center via the kernel.
// The generator is injected and selected at launch:
//   --dart-define=VALORIC_GENERATOR=cerebras  → live Cerebras client
//   (nothing, or =mock)                       → offline mock, the default
// so the builder runs with no network out of the box. The Cerebras key comes
// from --dart-define=CEREBRAS_API_KEY=... (never hardcoded).

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'src/ai/cerebras_generator.dart';
import 'src/ai/generator.dart';
import 'src/ai/mock_generator.dart';
import 'src/billing/billing_client.dart';
import 'src/billing/credit_store.dart';
import 'src/builder/builder_screen.dart';

void main() {
  runApp(const ValoricApp());
}

/// Selects the generator from the launch environment. A non-empty
/// [cerebrasKey] yields a live Cerebras client; anything else yields the
/// offline mock (the default — the builder is fully drivable with no network).
Generator resolveGenerator({String? cerebrasKey}) {
  if (cerebrasKey != null && cerebrasKey.isNotEmpty) {
    return CerebrasGenerator(apiKey: cerebrasKey);
  }
  return const MockGenerator();
}

class ValoricApp extends StatelessWidget {
  const ValoricApp({super.key});

  @override
  Widget build(BuildContext context) {
    const generator = String.fromEnvironment('VALORIC_GENERATOR');
    final cerebrasKey = switch (generator) {
      'cerebras' => const String.fromEnvironment('CEREBRAS_API_KEY'),
      _ => '',
    };
    final gen = resolveGenerator(cerebrasKey: cerebrasKey.isEmpty ? null : cerebrasKey);

    // Deep-link handoff from the landing page: /app/?prompt=... seeds the
    // prompt rail so a visitor's intent survives the click-through.
    final initialPrompt = switch (Uri.base) {
      final uri when uri.scheme == 'http' || uri.scheme == 'https' =>
        uri.queryParameters['prompt'],
      _ => null,
    };

    return MaterialApp(
      title: 'Valoric',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5C7CFF)),
      ),
      home: BuilderScreen(
        generator: gen,
        initialPrompt: initialPrompt,
        billingClient: BillingClient(
          baseUrl: defaultBillingBaseUrl(),
          client: http.Client(),
        ),
        creditStore: const SharedPreferencesCreditStore(),
      ),
    );
  }
}
