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

import 'src/builder/builder_screen.dart';

void main() {
  runApp(const ValoricRoot());
}

class ValoricRoot extends StatelessWidget {
  const ValoricRoot({super.key});

  @override
  Widget build(BuildContext context) {
    const generator = String.fromEnvironment('VALORIC_GENERATOR');
    final cerebrasKey = switch (generator) {
      'cerebras' => const String.fromEnvironment('CEREBRAS_API_KEY'),
      _ => '',
    };

    return MaterialApp(
      title: 'Valoric Builder',
      debugShowCheckedModeBanner: false,
      home: BuilderScreen(
        key: ValueKey(generator),
        generator: resolveGenerator(cerebrasKey: cerebrasKey.isEmpty ? null : cerebrasKey),
      ),
    );
  }
}

// The preview canvas re-exports DeviceFrame; the screen re-exports the resolver.
// Keep main.dart a thin launch surface — all chrome lives in lib/src/builder/.
