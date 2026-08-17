// The decision screen — the entry point and parent navigation between the two
// ways to describe an app: Interview (guided questions) and Custom (freeflow).
//
// Design: Sketch-application aesthetic. Generous whitespace, subtle shadows,
// precise 8px grid, monochromatic palette with electric-blue accent (60/30/10
// rule). Two kanban-style cards side-by-side — each a clear, trustworthy path.
// The user picks their verb; the parent navigation lets them switch any time.
//
// Reference pattern: Zed's minimal chrome, Penpot's dashboard choice, Onlook's
// clean entry. Three-panel thinking compressed into a single decision surface.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../wizard/interview_wizard.dart';
import 'app_theme.dart';
import 'builder_screen.dart';
import 'custom_prompt_screen.dart';
import 'project_store.dart';
import 'saas/workspace_store_stub.dart' if (dart.library.html) 'saas/workspace_store.dart';

/// The two ways to describe an app. This is the decision tree — the parent
/// navigation switches between these two modes.
enum DescribeMode { interview, custom }

/// Callback from a child mode: the user has produced a prompt and wants to
/// generate. The parent (BuilderScreen) owns the generator seam.
typedef OnGenerate = void Function(String synthesizedPrompt);

class DecisionScreen extends StatefulWidget {
  final Generator generator;
  final String projectName;
  final SaasWorkspaceStore saasStore;
  final String? saasProjectId;
  final ProjectStore? projectStore;

  const DecisionScreen({
    super.key,
    required this.generator,
    required this.projectName,
    required this.saasStore,
    this.saasProjectId,
    this.projectStore,
  });

  @override
  State<DecisionScreen> createState() => _DecisionScreenState();
}

class _DecisionScreenState extends State<DecisionScreen> {
  DescribeMode _mode = DescribeMode.interview;

  void _onGenerate(String prompt) {
    // Navigate to the BuilderScreen with the generated prompt + SaaS context
    // so generation can link the IR back to the SaaS project and track outputs.
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => BuilderScreen(
          generator: widget.generator,
          initialPrompt: prompt,
          projectName: widget.projectName,
          saasStore: widget.saasStore,
          saasProjectId: widget.saasProjectId,
          projectStore: widget.projectStore,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = BuilderTheme.panelBgOf(context);

    return Container(
      color: bg,
      child: Column(
        children: [
          // ── Parent navigation bar ────────────────────────────────────
          _ParentNavBar(
            mode: _mode,
            onModeChanged: (m) => setState(() => _mode = m),
          ),
          // ── Content area ─────────────────────────────────────────────
          Expanded(
            child: _mode == DescribeMode.interview
                ? InterviewWizard(onGenerate: _onGenerate)
                : CustomPromptScreen(onGenerate: _onGenerate),
          ),
        ],
      ),
    );
  }
}

/// The parent navigation — a segmented control that lets the user switch
// between Interview and Custom modes. Always visible, always accessible.
class _ParentNavBar extends StatelessWidget {
  final DescribeMode mode;
  final ValueChanged<DescribeMode> onModeChanged;

  const _ParentNavBar({required this.mode, required this.onModeChanged});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          // Brand mark
          SizedBox(
            width: 20,
            height: 20,
            child: CustomPaint(
              painter: _ValoricMark(color: accent, scale: 0.85),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Valoric',
            style: TextStyle(
              color: fg,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          // Segmented control — the parent navigation
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _navChip(
                  'Interview',
                  Icons.format_list_bulleted_outlined,
                  mode == DescribeMode.interview,
                  fg,
                  fgMuted,
                  accent,
                  border,
                  () => onModeChanged(DescribeMode.interview),
                  isLeft: true,
                ),
                _navChip(
                  'Custom',
                  Icons.edit_outlined,
                  mode == DescribeMode.custom,
                  fg,
                  fgMuted,
                  accent,
                  border,
                  () => onModeChanged(DescribeMode.custom),
                  isLeft: false,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  Widget _navChip(
    String label,
    IconData icon,
    bool active,
    Color fg,
    Color fgMuted,
    Color accent,
    Color border,
    VoidCallback onTap, {
    required bool isLeft,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.horizontal(
          left: isLeft ? const Radius.circular(5) : Radius.zero,
          right: isLeft ? Radius.zero : const Radius.circular(5),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: active ? accent.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.horizontal(
              left: isLeft ? const Radius.circular(5) : Radius.zero,
              right: isLeft ? Radius.zero : const Radius.circular(5),
            ),
            border: isLeft ? Border(right: BorderSide(color: border)) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: active ? accent : fgMuted),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? accent : fgMuted,
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Valoric mark — a hexagon with an inner V.
class _ValoricMark extends CustomPainter {
  final Color color;
  final double scale;

  _ValoricMark({required this.color, this.scale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.42 * scale;

    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (i * 60 - 90) * 3.14159 / 180;
      final hx = cx + r * _cos(angle);
      final hy = cy + r * _sin(angle);
      if (i == 0) {
        path.moveTo(hx, hy);
      } else {
        path.lineTo(hx, hy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    final vPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - r * 0.3, cy - r * 0.15),
      Offset(cx, cy + r * 0.35),
      vPaint,
    );
    canvas.drawLine(
      Offset(cx, cy + r * 0.35),
      Offset(cx + r * 0.3, cy - r * 0.15),
      vPaint,
    );
  }

  static double _cos(double rad) {
    const cosTable = [0.0, 0.866, 0.866, 0.0, -0.866, -0.866];
    final idx = ((rad + 10).round()) % 6;
    return cosTable[idx < 0 ? idx + 6 : idx];
  }

  static double _sin(double rad) {
    const sinTable = [-1.0, -0.5, 0.5, 1.0, 0.5, -0.5];
    final idx = ((rad + 10).round()) % 6;
    return sinTable[idx < 0 ? idx + 6 : idx];
  }

  @override
  bool shouldRepaint(covariant _ValoricMark oldDelegate) =>
      oldDelegate.color != color || oldDelegate.scale != scale;
}
