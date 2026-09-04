// The dashboard — a calm, scannable overview of the generated app.
//
// The "dashboard mode" of the tri-mode surface. Where the canvas shows the app
// and the semantic inspector shows its content tree + state machine, the dashboard
// shows the app *as a system*: its identity, its screens (tappable to teleport),
// its live data model, and the interaction ledger. Designed to the Things × iA
// Writer bar — calm surfaces, one accent, clear type hierarchy, every element
// earning its place. Composes existing [BuilderTheme] tokens and `motion.dart`
// primitives; nothing new invented.

import 'package:flutter/material.dart';

import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart' hide Path;
import 'app_theme.dart';
import 'motion.dart';

/// The dashboard overview. Reads the live runtime + history to present the app as
/// a scannable system: identity, screens, data model, activity.
class DashboardOverview extends StatelessWidget {
  final Rt? rt;
  final RtHistory? history;
  final void Function(String viewId) onTeleport;
  final void Function(int index) onJumpHistory;

  const DashboardOverview({
    super.key,
    required this.rt,
    required this.history,
    required this.onTeleport,
    required this.onJumpHistory,
  });

  @override
  Widget build(BuildContext context) {
    final live = rt;
    if (live == null) {
      return Center(
        child: Text(
          'Generate an app first, then open Dashboard for an overview.',
          textAlign: TextAlign.center,
          style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12),
        ),
      );
    }
    final app = live.app;
    final name = Ir.firstText(app.root.k) ?? 'Untitled app';
    final nodeCount = _countNodes(app.root.k);
    final cellCount = app.cells.length;
    final screenCount = _countScreens(app.root.k);

    return Container(
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Identity card
                _identityCard(context, name, nodeCount, cellCount, screenCount),
                const SizedBox(height: 16),
                // Screens strip
                _screensStrip(context, live),
                const SizedBox(height: 16),
                // Data model
                _dataModel(context, live),
                const SizedBox(height: 16),
                // Activity ledger
                _activityLedger(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border))),
      alignment: Alignment.centerLeft,
      child: Text(
        'DASHBOARD',
        style: TextStyle(
          color: fgFaint,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _identityCard(BuildContext context, String name, int nodes, int cells, int screens) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;
    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.bolt_outlined, size: 18, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Generated app',
                      style: TextStyle(color: fgMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _stat(context, nodes.toString(), 'nodes', Icons.widgets_outlined),
              _stat(context, cells.toString(), 'cells', Icons.memory_outlined),
              _stat(context, screens.toString(), 'screens', Icons.view_carousel_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label, IconData icon) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
                Text(label, style: TextStyle(color: fgMuted, fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _screensStrip(BuildContext context, Rt rt) {
    final fg = BuilderTheme.fgOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;

    final screens = <_ScreenInfo>[];
    void collect(NodeKind k) {
      switch (k) {
        case NScreen(at: final at, kids: final kids):
          final active = rt.cells[at];
          final activeId = active is VStr ? active.value : null;
          for (final c in kids) {
            screens.add(_ScreenInfo(c.id, Ir.firstText(c.k) ?? c.id, c.id == activeId));
          }
          for (final c in kids) {
            collect(c.k);
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            collect(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }
    collect(rt.app.root.k);

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel(context, 'SCREENS', Icons.view_carousel_outlined),
          const SizedBox(height: 10),
          if (screens.isEmpty)
            Text('Single view — no screens.', style: TextStyle(color: fgFaint, fontSize: 12))
          else
            SizedBox(
              height: 76,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final s in screens)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: SpringPress(
                        onTap: () => onTeleport(s.id),
                        child: Container(
                          width: 120,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: s.active ? accent.withValues(alpha: 0.1) : BuilderTheme.panelRaisedOf(context),
                            borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
                            border: Border.all(
                              color: s.active ? accent.withValues(alpha: 0.5) : BuilderTheme.borderOf(context),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                s.active ? Icons.circle : Icons.circle_outlined,
                                size: 10,
                                color: s.active ? accent : fgFaint,
                              ),
                              const Spacer(),
                              Text(
                                s.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 12,
                                  fontWeight: s.active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _dataModel(BuildContext context, Rt rt) {
    final fg = BuilderTheme.fgOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;

    // Group cells by type, show live value.
    final byType = <String, List<MapEntry<String, Val>>>{};
    rt.cellTy.forEach((id, ty) {
      final name = Ir.aTy(ty);
      byType.putIfAbsent(name, () => []).add(MapEntry(id, rt.cells[id] ?? const VStr('')));
    });

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel(context, 'DATA MODEL', Icons.memory_outlined),
          const SizedBox(height: 10),
          if (byType.isEmpty)
            Text('No cells.', style: TextStyle(color: fgFaint, fontSize: 12))
          else
            ...byType.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${e.key} · ${e.value.length}',
                        style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: e.value
                            .take(8)
                            .map((c) => _cellChip(context, c.key, _valueOf(c.value), fg, BuilderTheme.fgMutedOf(context), fgFaint))
                            .toList(),
                      ),
                      if (e.value.length > 8)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '+${e.value.length - 8} more',
                            style: TextStyle(color: fgFaint, fontSize: 10),
                          ),
                        ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _cellChip(BuildContext context, String id, String value, Color fg, Color fgMuted, Color fgFaint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(id, style: TextStyle(color: fgMuted, fontSize: 10)),
          const SizedBox(width: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _valueOf(Val v) => switch (v) {
        VInt(value: final i) => i.toString(),
        VStr(value: final s) => s.isEmpty ? '∅' : (s.length > 18 ? '${s.substring(0, 18)}…' : s),
        VBool(value: final b) => b ? 'true' : 'false',
        VList(items: final items) => '${items.length} items',
        VRec(fields: final f) => '${f.length} fields',
      };

  Widget _activityLedger(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);

    final h = history;
    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel(context, 'ACTIVITY', Icons.history_outlined),
          const SizedBox(height: 10),
          if (h == null || h.steps.isEmpty)
            Text('No activity yet.', style: TextStyle(color: fgFaint, fontSize: 12))
          else
            ...List.generate(h.steps.length, (i) {
              final step = h.steps[i];
              final isCurrent = i == h.currentIndex;
              return InkWell(
                onTap: () => onJumpHistory(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: border.withValues(alpha: 0.4))),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCurrent ? Icons.circle : Icons.circle_outlined,
                        size: 8,
                        color: isCurrent ? accent : fgFaint,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          step.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isCurrent ? fg : fgMuted,
                            fontSize: 11,
                            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                      Text(
                        '#$i',
                        style: TextStyle(color: fgFaint, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 12, color: BuilderTheme.accent),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            color: BuilderTheme.accent,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: child,
    );
  }
}

class _ScreenInfo {
  final String id;
  final String label;
  final bool active;
  const _ScreenInfo(this.id, this.label, this.active);
}

int _countNodes(NodeKind k) {
  var count = 1;
  switch (k) {
    case NStack(kids: final kids) ||
          NEach(kids: final kids) ||
          NGrid(kids: final kids) ||
          NScreen(kids: final kids) || NIf(kids: final kids):
      for (final c in kids) {
        count += _countNodes(c.k);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
      break;
  }
  return count;
}

int _countScreens(NodeKind k) {
  var count = 0;
  switch (k) {
    case NScreen(kids: final kids):
      count += kids.length;
      for (final c in kids) {
        count += _countScreens(c.k);
      }
    case NStack(kids: final kids) ||
          NEach(kids: final kids) ||
          NGrid(kids: final kids) || NIf(kids: final kids):
      for (final c in kids) {
        count += _countScreens(c.k);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
      break;
  }
  return count;
}
