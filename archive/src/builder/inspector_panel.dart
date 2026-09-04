// The right rail — the honest surface. The raw IR JSON of the last document
// (Mono), the parse-gate status, and a legend of the closed style tokens the
// model draws from. It shows *what* was generated and *whether* it passed the
// gates — never a fake success.

import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../ir/ir.dart';
import 'app_theme.dart';
import 'style_readback.dart';

class InspectorPanel extends StatelessWidget {
  final String? rawJson;
  final GenerationStatus status;
  final String? refusalText;
  final PApp? parsed;

  const InspectorPanel({
    super.key,
    required this.rawJson,
    required this.status,
    this.refusalText,
    this.parsed,
  });

  @override
  Widget build(BuildContext context) {
    final readback = parsed == null
        ? const StyleReadback({})
        : collectStyleTokens(parsed!.app);

    return Container(
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Header(title: 'Inspector'),
          _StatusRow(status: status, refusalText: refusalText),
          const Divider(height: 1),
          if (!readback.isEmpty) ...[
            _StyleReadback(readback: readback),
            const Divider(height: 1),
          ],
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
        style: TextStyle(
          color: BuilderTheme.fgFaintOf(context),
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
      GenerationStatus.idle => ('Idle', BuilderTheme.fgFaintOf(context), Icons.circle_outlined),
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
              style: TextStyle(
                  color: BuilderTheme.fgMutedOf(context), fontSize: 12, height: 1.4),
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
      return Center(
        child: Text(
          'No document yet.',
          style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 13),
        ),
      );
    }

    // The IR arrives as canonical JSON text; pretty-print for readability.
    final pretty = _prettyPrint(rawJson!);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SelectableText(
        pretty,
        style: TextStyle(
          color: BuilderTheme.fgMutedOf(context),
          fontSize: 11.5,
          height: 1.5,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  String _prettyPrint(String raw) {
    final decoded = jsonDecode(raw);
    return const JsonEncoder.withIndent('  ').convert(decoded);
  }
}

/// The style-token readback — the distinct non-default tokens the document uses,
/// grouped by category. Derived from the parsed tree, so it can only ever show
/// tokens that passed both gates. Hidden entirely when every node is default.
class _StyleReadback extends StatelessWidget {
  final StyleReadback readback;
  const _StyleReadback({required this.readback});

  static const _order = [
    'paint',
    'step',
    'weight',
    'track',
    'family',
    'radius',
    'shadow',
    'border',
  ];

  static const _labels = {
    'paint': 'Paint',
    'step': 'Type step',
    'weight': 'Weight',
    'track': 'Tracking',
    'family': 'Family',
    'radius': 'Radius',
    'shadow': 'Shadow',
    'border': 'Border',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STYLE TOKENS',
            style: TextStyle(
              color: BuilderTheme.fgFaintOf(context),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          for (final category in _order)
            if (readback.tokens[category] != null)
              _CategoryRow(
                label: _labels[category]!,
                tokens: readback.tokens[category]!,
              ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String label;
  final List<String> tokens;
  const _CategoryRow({required this.label, required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: BuilderTheme.fgFaintOf(context),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final token in tokens)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: BuilderTheme.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
                  ),
                  child: Text(
                    token,
                    style: TextStyle(
                      color: BuilderTheme.fgOf(context),
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
