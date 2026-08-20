// History Screen — the interaction ledger. Every generate, press, edit, and
// teleport is an immutable record. Browse, search, and jump to any point.
//
// Design: A vertical timeline with clear event typing (color + icon), the
// ability to jump to any step, and a branching indicator when the user acted
// from a past state. The ledger only grows — nothing is ever lost.

import 'package:flutter/material.dart';

import '../eval/history.dart';
import 'design_tokens.dart';
import 'motion.dart';

/// The history screen — browse and jump through the interaction ledger.
class HistoryScreen extends StatelessWidget {
  final RtHistory? history;
  final void Function(int index)? onJumpTo;

  const HistoryScreen({
    super.key,
    required this.history,
    this.onJumpTo,
  });

  @override
  Widget build(BuildContext context) {
    final steps = history?.steps ?? const <HistoryStep>[];
    final currentIdx = history?.currentIndex ?? 0;

    return Column(
      children: [
        _HistoryHeader(stepCount: steps.length, currentIdx: currentIdx),
        Expanded(
          child: steps.isEmpty
              ? const _EmptyHistory()
              : _Timeline(
                  steps: steps,
                  currentIdx: currentIdx,
                  onJumpTo: onJumpTo,
                ),
        ),
      ],
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _HistoryHeader extends StatelessWidget {
  final int stepCount;
  final int currentIdx;

  const _HistoryHeader({required this.stepCount, required this.currentIdx});

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgMuted = ValoricColors.fgMutedOf(context);
    final border = ValoricColors.borderOf(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      child: Row(
        children: [
          Text(
            'History',
            style: TextStyle(
              color: fg,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: ValoricColors.panelRaisedOf(context),
              borderRadius: BorderRadius.circular(ValoricRadius.pill),
              border: Border.all(color: border),
            ),
            child: Text(
              '$stepCount steps',
              style: TextStyle(
                color: fgMuted,
                fontSize: ValoricType.caption,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Spacer(),
          if (stepCount > 0)
            Text(
              'Step ${currentIdx + 1} of $stepCount',
              style: TextStyle(
                color: fgMuted,
                fontSize: ValoricType.caption,
              ),
            ),
        ],
      ),
    );
  }
}

// ── Timeline ────────────────────────────────────────────────────────────────

class _Timeline extends StatelessWidget {
  final List<HistoryStep> steps;
  final int currentIdx;
  final void Function(int index)? onJumpTo;

  const _Timeline({
    required this.steps,
    required this.currentIdx,
    this.onJumpTo,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: steps.length,
      itemBuilder: (context, i) {
        final step = steps[i];
        final isCurrent = i == currentIdx;
        final isPast = i < currentIdx;
        final isFuture = i > currentIdx;
        final isBranch = step.parentIndex != null && step.parentIndex != i - 1;

        return Entrance(
          delay: Duration(milliseconds: i * 30),
          child: _TimelineEntry(
            step: step,
            index: i,
            isCurrent: isCurrent,
            isPast: isPast,
            isFuture: isFuture,
            isBranch: isBranch,
            onTap: onJumpTo == null ? null : () => onJumpTo!(i),
          ),
        );
      },
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  final HistoryStep step;
  final int index;
  final bool isCurrent;
  final bool isPast;
  final bool isFuture;
  final bool isBranch;
  final VoidCallback? onTap;

  const _TimelineEntry({
    required this.step,
    required this.index,
    required this.isCurrent,
    required this.isPast,
    required this.isFuture,
    required this.isBranch,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgFaint = ValoricColors.fgFaintOf(context);
    final border = ValoricColors.borderOf(context);
    final accent = ValoricColors.accentOf(context);

    final (eventColor, eventIcon, eventLabel) = _eventVisuals(step.event);
    final opacity = isFuture ? 0.4 : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline rail
            SizedBox(
              width: 32,
              child: Column(
                children: [
                  if (index > 0)
                    Expanded(
                      child: Container(
                        width: 1.5,
                        color: isPast ? accent.withValues(alpha: 0.4) : border,
                      ),
                    ),
                  // Node dot
                  Container(
                    width: isCurrent ? 12 : 8,
                    height: isCurrent ? 12 : 8,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCurrent
                          ? eventColor
                          : (isPast
                              ? eventColor.withValues(alpha: 0.3)
                              : border),
                      border: isCurrent
                          ? Border.all(
                              color: eventColor.withValues(alpha: 0.3),
                              width: 3,
                            )
                          : null,
                      boxShadow: isCurrent
                          ? [
                              BoxShadow(
                                color: eventColor.withValues(alpha: 0.3),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                  if (index < (step.parentIndex ?? 0) + 1000)
                    Expanded(
                      child: Container(
                        width: 1.5,
                        color: isPast ? accent.withValues(alpha: 0.4) : border,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Opacity(
                  opacity: opacity,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onTap,
                      borderRadius:
                          BorderRadius.circular(ValoricRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? accent.withValues(alpha: 0.06)
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(ValoricRadius.sm),
                          border: Border.all(
                            color: isCurrent
                                ? accent.withValues(alpha: 0.2)
                                : border.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Event type row
                            Row(
                              children: [
                                Icon(eventIcon, size: 13, color: eventColor),
                                const SizedBox(width: 6),
                                Text(
                                  eventLabel,
                                  style: TextStyle(
                                    color: eventColor,
                                    fontSize: ValoricType.micro,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                if (isBranch) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: ValoricColors.warningOf(context)
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(
                                          ValoricRadius.pill),
                                    ),
                                    child: Text(
                                      'BRANCH',
                                      style: TextStyle(
                                        color:
                                            ValoricColors.warningOf(context),
                                        fontSize: 8,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  _formatTime(step.timestamp),
                                  style: TextStyle(
                                    color: fgFaint,
                                    fontSize: ValoricType.micro,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            // Label
                            Text(
                              step.label,
                              style: TextStyle(
                                color: fg,
                                fontSize: ValoricType.caption,
                                fontWeight: isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            // Event detail
                            if (step.event is DevPressed ||
                                step.event is DevEdited ||
                                step.event is DevTeleported) ...[
                              const SizedBox(height: 4),
                              Text(
                                _eventDetail(step.event),
                                style: TextStyle(
                                  color: fgFaint,
                                  fontSize: ValoricType.micro,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (Color, IconData, String) _eventVisuals(DevEvent event) {
    final accent = ValoricColors.accent(Brightness.dark);
    return switch (event) {
      DevInitial() => (accent, Icons.fiber_new, 'INITIAL'),
      DevGenerated() => (ValoricColors.success(Brightness.dark), Icons.auto_awesome, 'GENERATED'),
      DevPressed() => (ValoricColors.warning(Brightness.dark), Icons.touch_app, 'PRESSED'),
      DevEdited() => (ValoricColors.accentMuted(Brightness.dark), Icons.edit, 'EDITED'),
      DevTeleported() => (ValoricColors.success(Brightness.dark), Icons.alt_route, 'TELEPORTED'),
    };
  }

  String _eventDetail(DevEvent event) {
    return switch (event) {
      DevPressed(nodeId: final n, label: final l) => 'Button "$l" ($n)',
      DevEdited(nodeId: final n, text: final t) =>
        'Field "$n" → "${t.length > 30 ? '${t.substring(0, 30)}…' : t}"',
      DevTeleported(viewId: final v) => 'Screen "$v"',
      _ => '',
    };
  }

  static String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

// ── Empty State ─────────────────────────────────────────────────────────────

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final fg = ValoricColors.fgOf(context);
    final fgFaint = ValoricColors.fgFaintOf(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history, size: 40, color: fgFaint.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text(
            'No history yet',
            style: TextStyle(
              color: fg,
              fontSize: ValoricType.title,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Generate an app or interact with one to build a ledger.',
            style: TextStyle(color: fgFaint, fontSize: ValoricType.body),
          ),
        ],
      ),
    );
  }
}
