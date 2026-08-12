// The right rail — the honest surface. The raw IR JSON of the last document
// (Mono), the parse-gate status, and a legend of the closed style tokens the
// model draws from. It shows *what* was generated and *whether* it passed the
// gates — never a fake success.

import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import 'app_theme.dart';

class InspectorPanel extends StatelessWidget {
  final String? rawJson;
  final GenerationStatus status;
  final String? refusalText;

  const InspectorPanel({
    super.key,
    required this.rawJson,
    required this.status,
    this.refusalText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BuilderTheme.panelBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(title: 'Inspector'),
          _StatusRow(status: status, refusalText: refusalText),
          const Divider(height: 1),
          Expanded(
            child: _JsonView(rawJson: rawJson),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  const _Header({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: BuilderTheme.fgFaint,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final GenerationStatus status;
  final String? refusalText;
  const _StatusRow({required this.status, this.refusalText});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      GenerationStatus.idle => ('Idle', BuilderTheme.fgFaint, Icons.circle_outlined),
      GenerationStatus.generating => ('Generating', BuilderTheme.accent, Icons.autorenew),
      GenerationStatus.ready => ('Passed both gates', BuilderTheme.green, Icons.check_circle_outline),
      GenerationStatus.refused => ('Refused', BuilderTheme.red, Icons.error_outline),
      GenerationStatus.error => ('Error', BuilderTheme.red, Icons.warning_amber_rounded),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (refusalText != null) ...[
            const SizedBox(height: 8),
            Text(
              refusalText!,
              style: const TextStyle(
                  color: BuilderTheme.fgMuted, fontSize: 12, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _JsonView extends StatelessWidget {
  final String? rawJson;
  const _JsonView({required this.rawJson});

  @override
  Widget build(BuildContext context) {
    if (rawJson == null) {
      return const Center(
        child: Text(
          'No document yet.',
          style: TextStyle(color: BuilderTheme.fgFaint, fontSize: 13),
        ),
      );
    }

    // The IR arrives as canonical JSON text; pretty-print for readability.
    final pretty = _prettyPrint(rawJson!);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SelectableText(
        pretty,
        style: const TextStyle(
          color: BuilderTheme.fgMuted,
          fontSize: 11.5,
          height: 1.5,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  String _prettyPrint(String raw) {
    final decoded = jsonDecode(raw);
    return const JsonEncoder.withIndent('  ').convert(decoded);
  }
}
