// The center — the generated app, rendered live. A device-frame toggle
// (mobile / tablet / desktop) wraps the preview so you see the result at the
// shape it's meant for, and a crossfade softens the swap between generations.
// When there's nothing parsed yet, an honest empty state — not a fake success.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../emit/emit.dart';
import '../eval/eval.dart';
import '../ir/ir.dart';
import 'app_theme.dart';
import 'content_edit_scope.dart';
import 'motion.dart';
import 'project_store.dart';
import 'shimmer.dart';
import 'templates.dart';

enum DeviceFrame { mobile, tablet, desktop }

class PreviewCanvas extends StatelessWidget {
  final DeviceFrame device;
  final GenerationStatus status;
  final PApp? parsed;
  final String? refusalText;
  final ValueChanged<String>? onTry;

  // Recent-projects strip: a list of previously generated projects to surface
  // above the template gallery. Empty or null hides the strip.
  final List<ProjectSummary>? recentProjects;
  final void Function(String projectId)? onLoadProject;

  // Controlled-runtime seam. When supplied, the canvas renders the parent's
  // live [rt] (so time-travel + ledger state shows through) and reports every
  // interaction to [onStepped] instead of owning its own runtime. In
  // uncontrolled mode (both null) the canvas drives its own Rt — what the
  // isolated widget tests rely on.
  final Rt? rt;
  final StepFn? onStepped;

  // The chrome brightness. The generated app matches it so the preview never
  // shows a light rectangle floating in a dark surround (the discoloration).
  final Brightness brightness;

  // Content mode: when [contentEditEnabled] is true the preview renders text
  // nodes as inline-editable fields instead of static text. Edits accumulate in
  // [contentOverrides] (nodeId → text) and route back through
  // [onContentTextChanged]; the IR kernel is never mutated. All three null in
  // the isolated widget tests, which keep their read-only preview.
  final bool contentEditEnabled;
  final Map<String, String>? contentOverrides;
  final void Function(String nodeId, String text)? onContentTextChanged;

  const PreviewCanvas({
    super.key,
    required this.device,
    required this.status,
    required this.parsed,
    this.refusalText,
    this.onTry,
    this.recentProjects,
    this.onLoadProject,
    this.rt,
    this.onStepped,
    this.brightness = Brightness.light,
    this.contentEditEnabled = false,
    this.contentOverrides,
    this.onContentTextChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BuilderTheme.panelBg,
      child: Center(
        child: _buildStage(),
      ),
    );
  }

  Widget _buildStage() {
    if (refusalText != null) {
      return _RefusalSurface(text: refusalText!);
    }
    if (parsed == null) {
      // No app yet: a loading pulse while generating, otherwise an honest empty state.
      return status == GenerationStatus.generating
          ? const _LoadingStage()
          : _EmptyStage(
              onTry: onTry,
              recentProjects: recentProjects,
              onLoadProject: onLoadProject,
            );
    }
    // We have an app (current or previous). A persistent AnimatedSwitcher keyed on
    // the document instance crossfades between generations; while a new one generates
    // it swaps in a loading stage. First mount shows the app with a scale-in reveal.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(begin: 0.98, end: 1.0).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      child: status == GenerationStatus.generating
          ? const _LoadingStage(key: ValueKey('loading'))
          : ScaleIn(
              key: ValueKey(parsed),
              beginScale: 0.95,
              duration: const Duration(milliseconds: 450),
              child: _DeviceFrame(
                device: device,
                child: ContentEditScope(
                  enabled: contentEditEnabled,
                  overrides: contentOverrides ?? const {},
                  onTextChanged: onContentTextChanged ?? (id, text) {},
                  child: ValoricApp(
                    app: parsed!.app,
                    rt: rt,
                    onStepped: onStepped,
                    brightness: brightness,
                  ),
                ),
              ),
            ),
    );
  }
}

class _LoadingStage extends StatelessWidget {
  const _LoadingStage({super.key});

  @override
  Widget build(BuildContext context) {
    // A skeleton that previews the *shape* of the app about to arrive — a
    // header bar, a title, a few text lines, a card grid — under a sweeping
    // shimmer. Feels shorter than a spinner and never lies about the state.
    final base = BuilderTheme.panelRaisedOf(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Blocks are opaque baseColor; the Shimmer's translucent-white band
        // lightens each as it sweeps past.
        ShimmerBlock(width: 96, height: 16, radius: 8, color: base),
        const SizedBox(height: 10),
        ShimmerBlock(width: 220, height: 22, radius: 6, color: base),
        const SizedBox(height: 8),
        ShimmerBlock(width: 170, height: 12, radius: 6, color: base),
        const SizedBox(height: 8),
        ShimmerBlock(width: 200, height: 12, radius: 6, color: base),
        const SizedBox(height: 18),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Container(
                width: 92,
                height: 64,
                decoration: BoxDecoration(
                  color: base,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ],
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Shimmer(
          baseColor: base,
          // srcATop: a translucent-white band lightens the opaque blocks as it
          // passes — a clean sweep in both light and dark themes.
          highlightColor: Colors.white.withValues(alpha: 0.22),
          child: content,
        ),
        const SizedBox(height: 16),
        const Text(
          'Generating…',
          style: TextStyle(color: BuilderTheme.fgFaint, fontSize: 13),
        ),
      ],
    );
  }
}

class _DeviceFrame extends StatefulWidget {
  final DeviceFrame device;
  final Widget child;
  const _DeviceFrame({required this.device, required this.child});

  @override
  State<_DeviceFrame> createState() => _DeviceFrameState();
}

class _DeviceFrameState extends State<_DeviceFrame> {
  @override
  Widget build(BuildContext context) {
    const bgDeep = BuilderTheme.bgDeep;
    final (width, padding, radius) = switch (widget.device) {
      DeviceFrame.mobile => (390.0, 12.0, 24.0),
      DeviceFrame.tablet => (768.0, 16.0, 20.0),
      DeviceFrame.desktop => (1280.0, 0.0, 12.0),
    };

    final frame = AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: bgDeep,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        border: Border.all(color: BuilderTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 40,
            spreadRadius: 4,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: widget.child,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(padding),
      child: widget.device == DeviceFrame.desktop
          ? frame
          : AspectRatio(
              aspectRatio: width / 844,
              child: frame,
            ),
    );
  }
}

/// A lightweight summary of a project for the recent-projects strip.
class ProjectSummary {
  final String id;
  final String name;
  final DateTime updatedAt;

  const ProjectSummary({
    required this.id,
    required this.name,
    required this.updatedAt,
  });

  factory ProjectSummary.fromProject(Project p) => ProjectSummary(
        id: p.id,
        name: p.displayName,
        updatedAt: p.updatedAt,
      );
}

class _EmptyStage extends StatelessWidget {
  final ValueChanged<String>? onTry;
  final List<ProjectSummary>? recentProjects;
  final void Function(String projectId)? onLoadProject;

  const _EmptyStage({
    this.onTry,
    this.recentProjects,
    this.onLoadProject,
  });

  bool get _hasRecents =>
      recentProjects != null && recentProjects!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),
              // ── Hero ──────────────────────────────────────────────
              Entrance(
                child: Icon(
                  Icons.auto_awesome_outlined,
                  size: 36,
                  color: BuilderTheme.accent.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 12),
              Entrance(
                delay: const Duration(milliseconds: 60),
                child: Text(
                  'Start building',
                  style: TextStyle(
                    color: BuilderTheme.fg,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Entrance(
                delay: const Duration(milliseconds: 120),
                child: Text(
                  'Pick a template or describe what you want.',
                  style: TextStyle(
                    color: BuilderTheme.fgFaint,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // ── Recent projects strip ─────────────────────────────
              if (_hasRecents) ...[
                Entrance(
                  delay: const Duration(milliseconds: 180),
                  child: _RecentProjectsStrip(
                    projects: recentProjects!,
                    onTap: onLoadProject,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              // ── Template grid ────────────────────────────────────
              Entrance(
                delay: Duration(milliseconds: _hasRecents ? 300 : 180),
                child: _TemplateGrid(
                  onTry: onTry,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

/// Horizontal strip of recent projects — each card loads the project on tap.
class _RecentProjectsStrip extends StatelessWidget {
  final List<ProjectSummary> projects;
  final void Function(String projectId)? onTap;

  const _RecentProjectsStrip({
    required this.projects,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'RECENT',
            style: TextStyle(
              color: fgMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: projects.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final p = projects[i];
              return SpringPress(
                onTap: onTap == null ? null : () => onTap!(p.id),
                child: Container(
                  width: 140,
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: panelRaised,
                    borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 14,
                        color: BuilderTheme.accent,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.name,
                        style: TextStyle(
                          color: fg,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _relativeTime(p.updatedAt),
                        style: TextStyle(
                          color: fgMuted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _relativeTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${t.month}/${t.day}';
  }
}

/// Responsive grid of template cards — 4 columns on wide, 2 on narrow.
class _TemplateGrid extends StatelessWidget {
  final ValueChanged<String>? onTry;

  const _TemplateGrid({this.onTry});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);
    final accent = BuilderTheme.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'TEMPLATES',
            style: TextStyle(
              color: fgMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 560 ? 4 : 2;
              final chunked = <List<AppTemplate>>[];
              for (var i = 0; i < templateGallery.length; i += cols) {
                chunked.add(templateGallery.sublist(
                  i,
                  i + cols > templateGallery.length
                      ? templateGallery.length
                      : i + cols,
                ));
              }
              return Column(
                children: [
                  for (var row = 0; row < chunked.length; row++) ...[
                    if (row > 0) const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var col = 0; col < chunked[row].length; col++) ...[
                          if (col > 0) const SizedBox(width: 8),
                          Expanded(
                            child: Entrance(
                              delay: Duration(milliseconds: 60 * (row * cols + col)),
                              child: _TemplateCard(
                                template: chunked[row][col],
                                fg: fg,
                                fgMuted: fgMuted,
                                border: border,
                                panelRaised: panelRaised,
                                accent: accent,
                                onTap:
                                    onTry == null ? null : () => onTry!(chunked[row][col].prompt),
                              ),
                            ),
                          ),
                        ],
                        // Pad incomplete last row
                        for (var p = chunked[row].length; p < cols; p++)
                          const Expanded(child: SizedBox()),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final AppTemplate template;
  final Color fg;
  final Color fgMuted;
  final Color border;
  final Color panelRaised;
  final Color accent;
  final VoidCallback? onTap;

  const _TemplateCard({
    required this.template,
    required this.fg,
    required this.fgMuted,
    required this.border,
    required this.panelRaised,
    required this.accent,
    this.onTap,
  });

  IconData get _icon => switch (template.icon) {
        'dashboard_outlined' => Icons.dashboard_outlined,
        'checklist_outlined' => Icons.checklist_outlined,
        'storefront_outlined' => Icons.storefront_outlined,
        'chat_outlined' => Icons.chat_bubble_outline,
        'rocket_launch_outlined' => Icons.rocket_launch_outlined,
        'settings_outlined' => Icons.settings_outlined,
        'person_outline' => Icons.person_outline,
        'article_outlined' => Icons.article_outlined,
        _ => Icons.widgets_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return SpringPress(
      onTap: onTap,
      child: Container(
        height: 96,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: panelRaised,
          borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, size: 18, color: accent),
            const SizedBox(height: 8),
            Text(
              template.name,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Expanded(
              child: Text(
                template.description,
                style: TextStyle(
                  color: fgMuted,
                  fontSize: 9.5,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RefusalSurface extends StatelessWidget {
  final String text;
  const _RefusalSurface({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(40),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: BuilderTheme.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BuilderTheme.red.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.error_outline, color: BuilderTheme.red, size: 18),
              SizedBox(width: 8),
              Text(
                'Generation refused',
                style: TextStyle(
                    color: BuilderTheme.red,
                    fontWeight: FontWeight.w600,
                    fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            text,
            style: const TextStyle(
                color: BuilderTheme.fgMuted, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }
}
