// Docs — the product documentation leaf of the nav tree.
//
// A static reference covering the IR algebra, the data pipeline, the node
// kinds, and how to use the builder. No network — everything is inline so the
// product is fully usable offline.

import 'package:flutter/material.dart';

import 'app_theme.dart';

class DocsScreen extends StatelessWidget {
  const DocsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Documentation',
            style: TextStyle(
              color: fg,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),
          _section(
            'Overview',
            'Valoric generates working apps from natural language. A prompt goes '
                'in, the LLM returns IR JSON, the two-gate parser validates it, and '
                'a passing document renders live. The core formula: state = fold(ledger).',
            fg,
            fgMuted,
          ),
          _section(
            'The Pipeline',
            '1. Describe the app in plain language.\n'
                '2. The generator seam returns Valoric IR JSON.\n'
                '3. Gate 1 (shape) checks the document structure.\n'
                '4. Gate 2 (graph) checks the data-flow edges.\n'
                '5. A passing document (PApp) renders live in the canvas.\n'
                '6. A refusal (PRefusal) explains which gate failed and why.',
            fg,
            fgMuted,
          ),
          _section(
            'The 9 Node Kinds',
            'NStack — vertical/horizontal layout.\n'
                'NText — a text node.\n'
                'NButton — triggers an action.\n'
                'NInput — binds input to a cell.\n'
                'NEach — reactive repeater over a list cell.\n'
                'NImg — an image.\n'
                'NGrid — responsive card grid.\n'
                'NScreen — the router (the only navigation primitive).\n'
                'NPath — a vector path.',
            fg,
            fgMuted,
          ),
          _section(
            'Keyboard Shortcuts',
            '⌘K or Ctrl+K — command palette.\n'
                '⌘⇧E or Ctrl+Shift+E — export HTML to clipboard.',
            fg,
            fgMuted,
          ),
          _section(
            'Data & Privacy',
            'Everything is local-first. Your prompts, projects, and generated '
                'documents never leave your device unless you export them. The '
                'builder runs offline with the built-in mock generator.',
            fg,
            fgMuted,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: panelRaised,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            child: Text(
              'Valoric · the open-source substrate where invalid software is '
              'unrepresentable. Licensed under MIT.',
              style: TextStyle(color: fgFaint, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    String title,
    String body,
    Color fg,
    Color fgMuted,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: fg,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(body,
              style: TextStyle(
                  color: fgMuted,
                  fontSize: 13,
                  height: 1.6)),
        ],
      ),
    );
  }
}
