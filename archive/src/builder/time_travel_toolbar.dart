// Time-travel toolbar & Notion-caliber top bar surface for Valoric.

import 'package:flutter/material.dart';

import '../design/design_system.dart';
import '../ai/generator.dart';
import '../eval/history.dart';
import 'app_theme.dart';
import 'preview_canvas.dart';

class TimeTravelTopBar extends StatelessWidget {
  final GenerationStatus status;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final VoidCallback? onCopyJson;
  final RtHistory? history;
  final void Function(int stepIndex)? onJumpHistory;
  final DeviceFrame device;
  final ValueChanged<DeviceFrame> onDeviceChanged;

  // Inspect-mode + design-mode toggles are opt-in chrome: pass the callback to
  // show the control, leave it null to keep the bar clean. The builder surface
  // doesn't ask for them, so they stay hidden by default.
  final bool isInspectMode;
  final VoidCallback? onToggleInspect;
  final DesignMode? designMode;
  final ValueChanged<DesignMode>? onDesignModeChanged;

  // Outcome-based navigation: the ordered set of every view the routers can
  // reach, the one currently shown, and a callback to jump straight to a view.
  final List<String> views;
  final String? currentView;
  final void Function(String viewId)? onTeleport;

  // Human labels for the view strip (view id → title). When absent a view shows
  // its raw id; with it the strip reads as "Home / Profile" not "home-1 / prof-2".
  final Map<String, String>? viewLabels;

  // The command palette — the "pull out what you need" jump surface. When passed,
  // a search glyph sits at the start of the bar; Ctrl/Cmd+K triggers the same.
  final VoidCallback? onOpenPalette;

  const TimeTravelTopBar({
    super.key,
    required this.status,
    required this.isDark,
    required this.onToggleTheme,
    this.onCopyJson,
    this.history,
    this.onJumpHistory,
    required this.device,
    required this.onDeviceChanged,
    this.isInspectMode = false,
    this.onToggleInspect,
    this.designMode,
    this.onDesignModeChanged,
    this.views = const [],
    this.currentView,
    this.onTeleport,
    this.viewLabels,
    this.onOpenPalette,
  });

  @override
  Widget build(BuildContext context) {
    final canUndo = history?.canUndo ?? false;
    final canRedo = history?.canRedo ?? false;
    final stepCount = history?.steps.length ?? 0;
    final currentIdx = history?.currentIndex ?? 0;

    // Opt-in chrome: the design-mode toggle only resolves when both the value and
    // its handler are supplied. Captured into a local so the null-guard promotes.
    final designToggle = designMode != null && onDesignModeChanged != null
        ? _DesignModeToggle(
            mode: designMode!,
            onModeChanged: onDesignModeChanged!,
          )
        : null;

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: BuilderTheme.panelBgOf(context),
      child: Row(
        children: [
          // Wordmark
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: BuilderTheme.accent,
              borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
            ),
            child: const Icon(Icons.auto_awesome, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Text(
            'valoric',
            style: TextStyle(
              color: BuilderTheme.fgOf(context),
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: BuilderTheme.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
            ),
            child: const Text(
              'substrate',
              style: TextStyle(
                color: BuilderTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 16),

          // COMMAND PALETTE — the "pull out what you need" jump surface. A search
          // glyph that opens the palette; Ctrl/Cmd+K triggers the same callback.
          if (onOpenPalette != null) ...[
            Tooltip(
              message: 'Command palette (⌘K)',
              child: InkWell(
                onTap: onOpenPalette,
                borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: BuilderTheme.panelRaisedOf(context),
                    borderRadius:
                        BorderRadius.circular(BuilderTheme.radiusControl),
                    border: Border.all(color: BuilderTheme.borderOf(context)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search,
                          size: 14, color: BuilderTheme.fgFaintOf(context)),
                      const SizedBox(width: 6),
                      Text('Jump to…',
                          style: TextStyle(
                              color: BuilderTheme.fgFaintOf(context),
                              fontSize: 12)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: BuilderTheme.fgFaintOf(context)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text('⌘K',
                            style: TextStyle(
                                color: BuilderTheme.fgFaintOf(context),
                                fontSize: 10,
                                fontFamily: 'monospace')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],

          // TIMELINE SCRUBBER — the visual ledger. Every step is a notch; the
          // current one is filled. Tap any notch to jump there (outcome-based
          // navigation across the whole interaction history). The ledger never
          // truncates, so the full branched timeline stays scrubbable.
          if (history != null && stepCount > 0) ...[
            IconButton(
              onPressed: canUndo ? () => onJumpHistory?.call(currentIdx - 1) : null,
              icon: const Icon(Icons.undo_rounded, size: 18),
              tooltip: 'Step back',
              color: canUndo ? BuilderTheme.fgOf(context) : BuilderTheme.fgFaintOf(context),
            ),
            _Timeline(
              history: history!,
              currentIndex: currentIdx,
              onJump: onJumpHistory ?? (_) {},
            ),
            IconButton(
              onPressed: canRedo ? () => onJumpHistory?.call(currentIdx + 1) : null,
              icon: const Icon(Icons.redo_rounded, size: 18),
              tooltip: 'Step forward',
              color: canRedo ? BuilderTheme.fgOf(context) : BuilderTheme.fgFaintOf(context),
            ),
            const SizedBox(width: 16),
          ],

          // VIEW-ORDER STRIP — every view the routers can reach, in document
          // order. The current view is highlighted; tapping any other teleports
          // straight there (skips the navigation flow). This is the "always in
          // charge of the view order" surface.
          if (views.isNotEmpty) ...[
            _ViewStrip(
              views: views,
              currentView: currentView,
              onTeleport: onTeleport,
              labels: viewLabels,
            ),
            const SizedBox(width: 16),
          ],

          _StatusDot(status: status),

          const Spacer(),

          // Device Viewport Controls
          _DeviceToggle(device: device, onDeviceChanged: onDeviceChanged),
          const SizedBox(width: 8),

          // Canvas Inspect Mode Toggle — opt-in chrome.
          if (onToggleInspect != null) ...[
            IconButton(
              onPressed: onToggleInspect,
              icon: Icon(
                isInspectMode ? Icons.center_focus_strong : Icons.center_focus_weak,
                size: 18,
              ),
              tooltip: isInspectMode ? 'Exit Component Inspector' : 'Inspect Canvas Component',
              color: isInspectMode ? BuilderTheme.accent : BuilderTheme.fgMutedOf(context),
            ),
            const SizedBox(width: 8),
          ],

          // Design-mode toggle — swaps the chrome + wizard between the three
          // philosophies. The subtree under DesignModeScope restyles on change.
          // Opt-in chrome; null callback hides it.
          if (designToggle != null) ...[
            designToggle,
            const SizedBox(width: 8),
          ],

          // Theme toggle
          IconButton(
            onPressed: onToggleTheme,
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 18),
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            color: BuilderTheme.fgMutedOf(context),
          ),
          const SizedBox(width: 4),

          // Copy JSON Button
          if (onCopyJson != null)
            TextButton.icon(
              onPressed: onCopyJson,
              icon: const Icon(Icons.copy_all, size: 15),
              label: const Text('Export IR', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(
                foregroundColor: BuilderTheme.fgMutedOf(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeviceToggle extends StatelessWidget {
  final DeviceFrame device;
  final ValueChanged<DeviceFrame> onDeviceChanged;

  const _DeviceToggle({
    required this.device,
    required this.onDeviceChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DeviceOption(
            icon: Icons.desktop_windows_outlined,
            tooltip: 'Desktop (1200px)',
            isSelected: device == DeviceFrame.desktop,
            onTap: () => onDeviceChanged(DeviceFrame.desktop),
          ),
          _DeviceOption(
            icon: Icons.tablet_mac_outlined,
            tooltip: 'Tablet (768px)',
            isSelected: device == DeviceFrame.tablet,
            onTap: () => onDeviceChanged(DeviceFrame.tablet),
          ),
          _DeviceOption(
            icon: Icons.smartphone_outlined,
            tooltip: 'Mobile (375px)',
            isSelected: device == DeviceFrame.mobile,
            onTap: () => onDeviceChanged(DeviceFrame.mobile),
          ),
        ],
      ),
    );
  }
}

class _DeviceOption extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onTap;

  const _DeviceOption({
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: isSelected
              ? BoxDecoration(
                  color: BuilderTheme.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(5),
                )
              : null,
          child: Icon(
            icon,
            size: 16,
            color: isSelected ? BuilderTheme.accent : BuilderTheme.fgFaintOf(context),
          ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final GenerationStatus status;
  const _StatusDot({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      GenerationStatus.idle => ('Idle', BuilderTheme.fgFaintOf(context), Icons.circle_outlined),
      GenerationStatus.generating => ('Generating', BuilderTheme.accent, Icons.autorenew),
      GenerationStatus.ready => ('Passed both gates', BuilderTheme.green, Icons.check_circle_outline),
      GenerationStatus.refused => ('Refused', BuilderTheme.red, Icons.error_outline),
      GenerationStatus.error => ('Error', BuilderTheme.red, Icons.warning_amber_rounded),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// A three-segment design-mode toggle. Each segment is a philosophy; tapping
/// one calls [onModeChanged], which rebuilds the design subtree. The segments
/// are built from the fixed Material [BuilderTheme] (the toggle itself is chrome
/// that stays constant) but the *subtree* it controls restyles per mode.
class _DesignModeToggle extends StatelessWidget {
  final DesignMode mode;
  final ValueChanged<DesignMode> onModeChanged;

  const _DesignModeToggle({
    required this.mode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeSegment(
            label: 'Native',
            icon: Icons.phone_iphone_outlined,
            isSelected: mode == DesignMode.native,
            onTap: () => onModeChanged(DesignMode.native),
          ),
          _ModeSegment(
            label: 'Minimal',
            icon: Icons.crop_square,
            isSelected: mode == DesignMode.minimal,
            onTap: () => onModeChanged(DesignMode.minimal),
          ),
          _ModeSegment(
            label: 'Token',
            icon: Icons.tune,
            isSelected: mode == DesignMode.token,
            onTap: () => onModeChanged(DesignMode.token),
          ),
          _ModeSegment(
            label: 'Carbon',
            icon: Icons.grid_on_outlined,
            isSelected: mode == DesignMode.carbon,
            onTap: () => onModeChanged(DesignMode.carbon),
          ),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeSegment({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: isSelected
              ? BoxDecoration(
                  color: BuilderTheme.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(5),
                )
              : null,
          child: Icon(
            icon,
            size: 16,
            color: isSelected ? BuilderTheme.accent : BuilderTheme.fgFaintOf(context),
          ),
        ),
      ),
    );
  }
}

/// Icon for a [DevEvent] — the glyph that represents each step's cause in the
/// timeline, so a glance reads the interaction history (generate / tap / type /
/// teleport / initial).
IconData _eventIcon(DevEvent e) => switch (e) {
      DevGenerated() => Icons.auto_awesome,
      DevPressed() => Icons.touch_app_outlined,
      DevEdited() => Icons.keyboard_outlined,
      DevTeleported() => Icons.flash_on_outlined,
      DevInitial() => Icons.circle_outlined,
    };

/// A horizontal scrubbable timeline of the whole ledger. Each history step is
/// a notch; the current step is filled and taller. Tapping a notch jumps there.
/// Branch steps (parentIndex != index-1) get a small dot above to mark the fork
/// — the tree structure is visible without cluttering the line.
class _Timeline extends StatelessWidget {
  final RtHistory history;
  final int currentIndex;
  final void Function(int index) onJump;

  const _Timeline({
    required this.history,
    required this.currentIndex,
    required this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < history.steps.length; i++)
            _TimelineNotch(
              index: i,
              step: history.steps[i],
              isCurrent: i == currentIndex,
              isBranch: i > 0 && history.steps[i].parentIndex != i - 1,
              onTap: () => onJump(i),
            ),
        ],
      ),
    );
  }
}

class _TimelineNotch extends StatelessWidget {
  final int index;
  final HistoryStep step;
  final bool isCurrent;
  final bool isBranch;
  final VoidCallback onTap;

  const _TimelineNotch({
    required this.index,
    required this.step,
    required this.isCurrent,
    required this.isBranch,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = BuilderTheme.accent;
    final fg = BuilderTheme.fgFaintOf(context);
    final label = step.label.isEmpty ? 'Step ${index + 1}' : step.label;
    return Tooltip(
      message: '${index + 1}. $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          width: 22,
          height: 30,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // branch marker
              Container(
                width: 3,
                height: 3,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isBranch ? accent : Colors.transparent,
                ),
              ),
              const SizedBox(height: 2),
              Icon(
                _eventIcon(step.event),
                size: isCurrent ? 15 : 12,
                color: isCurrent
                    ? accent
                    : (isBranch ? fg.withValues(alpha: 0.8) : fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ordered set of views the routers can reach. The current one is accented;
/// tapping any other fires [onTeleport] to jump straight there — outcome-based
/// navigation that skips the user flow.
class _ViewStrip extends StatelessWidget {
  final List<String> views;
  final String? currentView;
  final void Function(String viewId)? onTeleport;
  final Map<String, String>? labels;

  const _ViewStrip({
    required this.views,
    required this.currentView,
    this.onTeleport,
    this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.layers_outlined, size: 13, color: BuilderTheme.fgFaintOf(context)),
          const SizedBox(width: 6),
          for (final v in views)
            _ViewChip(
              view: v,
              label: labels?[v],
              isCurrent: v == currentView,
              onTeleport: onTeleport,
            ),
        ],
      ),
    );
  }
}

class _ViewChip extends StatelessWidget {
  final String view;
  final String? label;
  final bool isCurrent;
  final void Function(String viewId)? onTeleport;

  const _ViewChip({
    required this.view,
    required this.isCurrent,
    this.label,
    this.onTeleport,
  });

  @override
  Widget build(BuildContext context) {
    final accent = BuilderTheme.accent;
    // Prefer the human label; fall back to the raw id only when none is given.
    final shown = (label != null && label!.isNotEmpty) ? label! : view;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: isCurrent || onTeleport == null ? null : () => onTeleport!(view),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: isCurrent
              ? BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                )
              : null,
          child: Text(
            shown,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
              color: isCurrent ? accent : BuilderTheme.fgFaintOf(context),
            ),
          ),
        ),
      ),
    );
  }
}
