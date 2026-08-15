// The bottom panel + status bar of the IDE. The bottom panel is a tab strip
// (Issues / Console / Graph / Timeline) over a shared body:
//   • Issues   — parser/gate diagnostics, seeded from the live refusal if any.
//   • Console  — the generation log: every generate/parse/step event.
//   • Graph    — a compact legend of the three columns + node count.
//   • Timeline — the time-travel history scrubber, reused from the top bar.
// The status bar is the thin bottom strip: selection state on the left, the
// live runtime's glitch-free eval count on the right.

import 'package:flutter/material.dart';

import '../../ai/generator.dart';
import '../../eval/history.dart';
import '../../realtime/realtime_bus.dart';
import '../app_theme.dart';
import '../realtime_hud.dart';
import 'architecture_graph.dart';
import 'graph_scope.dart';
import 'valoric_graph.dart';

enum BottomTab { issues, console, graph, timeline }

class BottomPanel extends StatelessWidget {
  final BottomTab tab;
  final ValueChanged<BottomTab> onTabChanged;
  final String? refusalText;
  final RtHistory? history;
  final void Function(int stepIndex)? onJumpHistory;

  // The prompt lives in the Console tab now that the IDE owns the whole
  // surface. These wire that tab to the parent's generator seam + log.
  final TextEditingController? promptController;
  final VoidCallback? onGenerate;
  final List<String> consoleLog;
  final GenerationStatus? status;

  const BottomPanel({
    super.key,
    required this.tab,
    required this.onTabChanged,
    this.refusalText,
    this.history,
    this.onJumpHistory,
    this.promptController,
    this.onGenerate,
    this.consoleLog = const [],
    this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: BuilderTheme.panelBgOf(context),
        border: Border(top: BorderSide(color: BuilderTheme.borderOf(context))),
      ),
      child: Column(
        children: [
          _TabStrip(tab: tab, onTabChanged: onTabChanged),
          const Divider(height: 1),
          Expanded(
            child: switch (tab) {
              BottomTab.issues => _IssuesBody(refusalText: refusalText),
              BottomTab.console => _ConsoleBody(
                  controller: promptController,
                  onGenerate: onGenerate,
                  log: consoleLog,
                  status: status,
                ),
              BottomTab.graph => const _GraphLegendBody(),
              BottomTab.timeline =>
                _TimelineBody(history: history, onJump: onJumpHistory),
            },
          ),
        ],
      ),
    );
  }
}

class _TabStrip extends StatelessWidget {
  final BottomTab tab;
  final ValueChanged<BottomTab> onTabChanged;
  const _TabStrip({required this.tab, required this.onTabChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          _tab(context, BottomTab.issues, 'Issues', Icons.error_outline),
          _tab(context, BottomTab.console, 'Console', Icons.terminal_outlined),
          _tab(context, BottomTab.graph, 'Graph', Icons.hub_outlined),
          _tab(context, BottomTab.timeline, 'Timeline', Icons.history_toggle_off),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, BottomTab t, String label, IconData icon) {
    final active = tab == t;
    final accent = BuilderTheme.accent;
    return InkWell(
      onTap: () => onTabChanged(t),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: active
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: accent, width: 2)),
              )
            : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: active ? accent : BuilderTheme.fgFaintOf(context)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? accent : BuilderTheme.fgMutedOf(context),
                fontSize: 11.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IssuesBody extends StatelessWidget {
  final String? refusalText;
  const _IssuesBody({this.refusalText});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    if (refusalText == null || refusalText!.isEmpty) {
      return Center(
        child: Text('0 issues — both gates pass',
            style: TextStyle(color: BuilderTheme.green, fontSize: 12)),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        Row(
          children: [
            const Icon(Icons.error_outline, color: BuilderTheme.red, size: 14),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                refusalText!,
                style: TextStyle(color: fg, fontSize: 12, height: 1.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text('Gate refused the document in canonical order.',
            style: TextStyle(color: fgMuted, fontSize: 11)),
      ],
    );
  }
}

class _ConsoleBody extends StatelessWidget {
  final TextEditingController? controller;
  final VoidCallback? onGenerate;
  final List<String> log;
  final GenerationStatus? status;

  const _ConsoleBody({
    this.controller,
    this.onGenerate,
    this.log = const [],
    this.status,
  });

  @override
  Widget build(BuildContext context) {
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final prompt = controller;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(10),
            children: [
              for (final line in log) _line(line, fgMuted),
              if (log.isEmpty) _line('type a prompt below and hit Generate.', fgMuted),
            ],
          ),
        ),
        const Divider(height: 1),
        if (prompt != null)
          _PromptRow(
            controller: prompt,
            onGenerate: onGenerate,
            generating: status == GenerationStatus.generating,
          ),
      ],
    );
  }

  Widget _line(String s, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Text(s,
            style: TextStyle(color: c, fontSize: 11.5, fontFamily: 'monospace')),
      );
}

class _PromptRow extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback? onGenerate;
  final bool generating;

  const _PromptRow({
    required this.controller,
    required this.onGenerate,
    required this.generating,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      color: BuilderTheme.panelRaisedOf(context),
      child: Row(
        children: [
          Text('›', style: TextStyle(color: accent, fontSize: 14, fontFamily: 'monospace')),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: (_) => onGenerate?.call(),
              style: TextStyle(color: fg, fontSize: 12.5, fontFamily: 'monospace'),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: generating ? 'generating…' : 'describe the app…',
                hintStyle: TextStyle(color: fgMuted, fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: generating ? null : onGenerate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: generating ? fgMuted.withValues(alpha: 0.12) : accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: generating ? border : accent.withValues(alpha: 0.4)),
              ),
              child: Text(
                generating ? '…' : 'Run',
                style: TextStyle(
                  color: generating ? fgMuted : accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GraphLegendBody extends StatelessWidget {
  const _GraphLegendBody();

  @override
  Widget build(BuildContext context) {
    final graph = valoricGraph;
    final counts = <ArchColumn, int>{};
    for (final c in ArchColumn.values) {
      counts[c] = graph.nodes.where((n) => n.col == c).length;
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          for (final c in ArchColumn.values) ...[
            Expanded(child: _colCard(c, counts[c]!)),
            if (c != ArchColumn.values.last) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _colCard(ArchColumn c, int count) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.color.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(c.title,
              style: TextStyle(
                  color: c.color, fontSize: 11, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('$count nodes',
              style: TextStyle(
                  color: c.color.withValues(alpha: 0.8), fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _TimelineBody extends StatelessWidget {
  final RtHistory? history;
  final void Function(int stepIndex)? onJump;
  const _TimelineBody({this.history, this.onJump});

  @override
  Widget build(BuildContext context) {
    final h = history;
    if (h == null || h.steps.isEmpty) {
      return Center(
        child: Text('no interactions yet',
            style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12)),
      );
    }
    return Row(
      children: [
        IconButton(
          onPressed: h.canUndo ? () => onJump?.call(h.currentIndex - 1) : null,
          icon: const Icon(Icons.undo_rounded, size: 16),
          color: BuilderTheme.fgOf(context),
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            itemCount: h.steps.length,
            separatorBuilder: (context, index) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final step = h.steps[i];
              final isCurrent = i == h.currentIndex;
              return Tooltip(
                message: '${i + 1}. ${step.label}',
                child: InkWell(
                  onTap: () => onJump?.call(i),
                  child: Container(
                    width: 28,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? BuilderTheme.accent.withValues(alpha: 0.2)
                          : BuilderTheme.panelRaisedOf(context),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                          color: isCurrent ? BuilderTheme.accent : BuilderTheme.borderOf(context)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: isCurrent ? BuilderTheme.accent : BuilderTheme.fgFaintOf(context),
                        fontSize: 11,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        IconButton(
          onPressed: h.canRedo ? () => onJump?.call(h.currentIndex + 1) : null,
          icon: const Icon(Icons.redo_rounded, size: 16),
          color: BuilderTheme.fgOf(context),
        ),
      ],
    );
  }
}

/// The thin bottom status bar. Left = selection label; right = runtime health
/// + the multiplayer HUD (connection state + live collaborator count).
class StatusBar extends StatelessWidget {
  final String? selectedNodeId;
  final int evalCount;
  final RealtimeBus? bus;

  const StatusBar({
    super.key,
    required this.selectedNodeId,
    required this.evalCount,
    this.bus,
  });

  @override
  Widget build(BuildContext context) {
    final fgMuted = BuilderTheme.fgFaintOf(context);
    final graph = GraphScope.of(context);
    final sel = selectedNodeId == null ? null : graph.node(selectedNodeId!);
    final selLabel = sel == null ? 'no selection' : '${sel.col.title} · ${sel.title}';
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: BuilderTheme.accent.withValues(alpha: 0.08),
        border: Border(top: BorderSide(color: BuilderTheme.borderOf(context))),
      ),
      child: Row(
        children: [
          Icon(Icons.adjust, size: 12, color: BuilderTheme.accent),
          const SizedBox(width: 6),
          Text(selLabel,
              style: TextStyle(color: fgMuted, fontSize: 11)),
          const Spacer(),
          Text('$evalCount nodes',
              style: TextStyle(color: fgMuted, fontSize: 11)),
          const SizedBox(width: 16),
          if (bus != null) ...[
            RealtimeHud(bus: bus!),
            const SizedBox(width: 16),
          ],
          Icon(Icons.check_circle_outline, size: 11, color: BuilderTheme.green),
          const SizedBox(width: 4),
          Text('glitch-free',
              style: TextStyle(color: fgMuted, fontSize: 11)),
        ],
      ),
    );
  }
}
