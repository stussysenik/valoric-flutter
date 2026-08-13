// The interview wizard — collects context *before* generation, then synthesizes the
// answers + the user's original prompt into one generation prompt.
//
// The builder chrome used to be a single textarea. Now generation starts here: a
// short focused interview that gathers what the app is, who it's for, how it should
// feel, and must-have features. Each step is rendered through the design-system
// abstraction (buildTextInput / buildPrimaryButton / buildHeading / buildCard), so
// the wizard restyles live with the rest of the chrome when the design mode toggles.
//
// On the final step, "Generate" synthesizes a single prompt — the original base
// prompt preserved verbatim at the head, then the structured answers — and hands it
// up via [onGenerate]. BuilderScreen stuffs that synthesis into its controller and
// runs the existing `_generate()` seam. The "original + one synthesized prompt"
// contract lives in [synthesize].

import 'package:flutter/material.dart';

import '../design/design_system.dart';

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

/// The multi-step interview. Owns its step index and the per-step text controllers;
// everything visual is delegated to the current [BuilderDesignSystem].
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
    final ds = DesignModeScope.of(context).designSystem;
    final isLast = _step == _stepTitles.length - 1;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ds.buildCard(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Step indicator: "Step 1 of 4".
                ds.buildFaint('Step ${_step + 1} of ${_stepTitles.length}'),
                const SizedBox(height: 8),
                ds.buildHeading(_stepTitles[_step]),
                const SizedBox(height: 16),
                ds.buildTextInput(
                  controller: _controllers[_step],
                  hint: _stepHints[_step],
                  maxLines: _step == 0 ? 3 : 1,
                  keyboardType: TextInputType.text,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (_step > 0)
                      ds.buildSecondaryButton(
                        label: 'Back',
                        onPressed: _back,
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      child: ds.buildPrimaryButton(
                        label: isLast ? 'Generate' : 'Next',
                        loading: false,
                        onPressed: isLast ? _generate : _next,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
