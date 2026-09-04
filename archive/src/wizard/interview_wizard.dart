// The interview wizard — collects context *before* generation, then synthesizes
// the answers + the user's original prompt into one generation prompt.
//
// The builder chrome used to be a single textarea. Now generation starts here: a
// short focused interview that gathers what the app is, who it's for, how it should
// feel, and must-have features.
//
// Design: Minimal essentialist B2B. Clean card, subtle shadow, clear progress,
// generous whitespace. 60/30/10 color rule. 8px grid. Every element earns its
// place — no decoration for decoration's sake.
//
// Reference pattern: Onlook's step-by-step flow, Penpot's focused workspace.

import 'package:flutter/material.dart';

import '../builder/app_theme.dart';

/// The four interview answers, keyed. [basePrompt] is the user's own words (the
/// "original prompt"); the rest is structured context folded into the synthesis.
class InterviewAnswers {
  final String basePrompt;
  final String audience;
  final String tone;
  final String features;

  const InterviewAnswers({
    this.basePrompt = '',
    this.audience = '',
    this.tone = '',
    this.features = '',
  });

  /// The single generation prompt: base prompt verbatim, then the structured
  /// answers. This is the "original + one synthesized prompt" the kernel sees.
  String synthesize() {
    final buf = StringBuffer(basePrompt.trim());
    if (audience.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln('Audience: ${audience.trim()}');
    }
    if (tone.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln('Tone: ${tone.trim()}');
    }
    if (features.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln('Features: ${features.trim()}');
    }
    return buf.toString().trim();
  }
}

/// The multi-step interview. Owns its step index and the per-step text controllers.
class InterviewWizard extends StatefulWidget {
  final void Function(String synthesizedPrompt) onGenerate;

  const InterviewWizard({super.key, required this.onGenerate});

  @override
  State<InterviewWizard> createState() => _InterviewWizardState();
}

class _InterviewWizardState extends State<InterviewWizard> {
  static const _stepTitles = [
    'What are you building?',
    'Who is it for?',
    'What should it feel like?',
    'Any must-have features?',
  ];
  static const _stepHints = [
    'A todo app, a landing page, a dashboard…',
    'Myself, my team, customers, students…',
    'Calm and minimal, bold and playful, premium…',
    'Auth, dark mode, charts, offline…',
  ];

  int _step = 0;
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(4, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (_controllers[_step].text.trim().isEmpty) return;
    if (_step < _stepTitles.length - 1) {
      setState(() => _step++);
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  void _generate() {
    if (_controllers[_step].text.trim().isEmpty) return;
    final answers = InterviewAnswers(
      basePrompt: _controllers[0].text,
      audience: _controllers[1].text,
      tone: _controllers[2].text,
      features: _controllers[3].text,
    );
    widget.onGenerate(answers.synthesize());
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;
    final isDark = BuilderTheme.isDarkOf(context);
    final isLast = _step == _stepTitles.length - 1;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? BuilderTheme.panelRaised : const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step indicator: "Step 1 of 4" + progress dots
              Row(
                children: [
                  Text(
                    'Step ${_step + 1} of ${_stepTitles.length}',
                    style: TextStyle(
                      color: fgFaint,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  // Progress dots
                  ...List.generate(4, (i) {
                    final isActive = i <= _step;
                    return Container(
                      width: 6,
                      height: 6,
                      margin: EdgeInsets.only(left: i > 0 ? 4 : 0),
                      decoration: BoxDecoration(
                        color: isActive
                            ? accent
                            : fgFaint.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),
              // Step title
              Text(
                _stepTitles[_step],
                style: TextStyle(
                  color: fg,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 20),
              // Input
              TextField(
                controller: _controllers[_step],
                maxLines: _step == 0 ? 3 : 1,
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  height: 1.5,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: isDark
                      ? BuilderTheme.bgDeep
                      : const Color(0xFFFAFAFA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: accent, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                  hintText: _stepHints[_step],
                  hintStyle: TextStyle(
                    color: fgFaint,
                    fontSize: 13,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 24),
              // Navigation
              Row(
                children: [
                  if (_step > 0)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _back,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: border),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Back',
                            style: TextStyle(
                              color: fgMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    child: Material(
                      color: _controllers[_step].text.trim().isNotEmpty
                          ? accent
                          : accent.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(6),
                      child: InkWell(
                        onTap: _controllers[_step].text.trim().isNotEmpty
                            ? (isLast ? _generate : _next)
                            : null,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          child: Text(
                            isLast ? 'Generate' : 'Next',
                            style: TextStyle(
                              color: _controllers[_step].text.trim().isNotEmpty
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.6),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
