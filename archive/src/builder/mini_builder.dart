// The mini builder — an embedded, zero-friction generation surface.
//
// This is the "show, don't tell" heart of the marketing page. A visitor lands
// on the hero, types a sentence, and watches a live app materialize — no
// signup, no setup, no leaving the page. It reuses the same generator seam,
// two-gate parser, and preview canvas as the full builder, so what they see is
// exactly what they get.
//
// Three states:
//   • idle     → prompt input + example chips, empty stage behind
//   • generating → shimmer skeleton in the preview, input disabled
//   • ready    → the generated app in a device frame, "Open in Builder" CTA
//
// The widget is a pure projection: it reports "open in builder" taps up to the
// parent, which owns navigation. It holds no business logic beyond the single
// generation it performs.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../eval/eval.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'app_theme.dart';
import 'motion.dart';
import 'preview_canvas.dart';

/// The mini builder — embedded generation surface for the marketing page.
class MiniBuilder extends StatefulWidget {
  final Generator generator;
  final void Function(String prompt)? onOpenInBuilder;

  const MiniBuilder({
    super.key,
    required this.generator,
    this.onOpenInBuilder,
  });

  @override
  State<MiniBuilder> createState() => _MiniBuilderState();
}

class _MiniBuilderState extends State<MiniBuilder> {
  final _controller = TextEditingController();
  GenerationStatus _status = GenerationStatus.idle;
  PApp? _parsed;
  String? _refusalText;
  Rt? _rt;

  static const _examples = [
    'A fitness tracker with workouts',
    'A recipe book with ingredients',
    'A travel planner with itineraries',
    'A crypto portfolio tracker',
    'A team directory with profiles',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _status = GenerationStatus.generating;
      _refusalText = null;
    });

    try {
      final generated = await widget.generator.generate(Prompt(text));
      final parsed = parseApp(generated.json);
      if (!mounted) return;
      switch (parsed) {
        case PApp(app: final app):
          final rt = Eval.init(app);
          setState(() {
            _status = GenerationStatus.ready;
            _parsed = PApp(app);
            _rt = rt;
            _refusalText = null;
          });
        case PRefusal(refusal: final r):
          setState(() {
            _status = GenerationStatus.refused;
            _refusalText = 'Gate ${r.gate} at "${r.path}": ${r.msg}';
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = GenerationStatus.error;
        _refusalText = e.toString();
      });
    }
  }

  void _tryExample(String prompt) {
    _controller.text = prompt;
    _controller.selection = TextSelection.collapsed(offset: prompt.length);
    _generate();
  }

  void _reset() {
    setState(() {
      _status = GenerationStatus.idle;
      _parsed = null;
      _refusalText = null;
      _rt = null;
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Entrance(
      duration: const Duration(milliseconds: 500),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Input area ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onSubmitted: (_) => _generate(),
                      maxLines: 2,
                      minLines: 1,
                      enabled: _status != GenerationStatus.generating,
                      style: TextStyle(color: fg, fontSize: 14, height: 1.4),
                      decoration: InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: accent, width: 1.5),
                        ),
                        hintText: 'Describe the app you want…',
                        hintStyle: TextStyle(color: fgFaint, fontSize: 14),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SpringPress(
                    onTap: _status == GenerationStatus.generating ? null : _generate,
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _status == GenerationStatus.generating
                            ? fgFaint.withValues(alpha: 0.2)
                            : accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _status == GenerationStatus.generating
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            )
                          : const Icon(Icons.arrow_upward_rounded,
                              size: 22, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

            // ── Example chips ─────────────────────────────────────────
            if (_status == GenerationStatus.idle)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final ex in _examples)
                      _Chip(
                        label: ex,
                        onTap: () => _tryExample(ex),
                      ),
                  ],
                ),
              ),

            // ── Preview area ─────────────────────────────────────────
            if (_status != GenerationStatus.idle)
              Container(
                height: 320,
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                decoration: BoxDecoration(
                  color: BuilderTheme.bgDeep,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: border),
                ),
                clipBehavior: Clip.antiAlias,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: PreviewCanvas(
                    device: DeviceFrame.mobile,
                    status: _status,
                    parsed: _parsed,
                    refusalText: _refusalText,
                    rt: _rt,
                    brightness: Brightness.dark,
                  ),
                ),
              ),

            // ── Ready state: CTA ─────────────────────────────────────
            if (_status == GenerationStatus.ready)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Generated! Want to iterate?',
                        style: TextStyle(color: fgMuted, fontSize: 12.5),
                      ),
                    ),
                    SpringPress(
                      onTap: _reset,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Try another',
                          style: TextStyle(color: fgMuted, fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SpringPress(
                      onTap: widget.onOpenInBuilder == null
                          ? null
                          : () =>
                              widget.onOpenInBuilder!(_controller.text.trim()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Open in Builder →',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = BuilderTheme.accent;
    final fgMuted = BuilderTheme.fgMutedOf(context);
    return Material(
      color: accent.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              color: accent.withValues(alpha: fgMuted == BuilderTheme.fgMuted ? 1.0 : 1.0),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
