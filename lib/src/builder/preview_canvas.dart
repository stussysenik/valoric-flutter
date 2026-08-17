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
import 'shimmer.dart';

enum DeviceFrame { mobile, tablet, desktop }

class PreviewCanvas extends StatelessWidget {
  final DeviceFrame device;
  final GenerationStatus status;
  final PApp? parsed;
  final String? refusalText;
  final ValueChanged<String>? onTry;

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
          : _EmptyStage(onTry: onTry);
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

class _EmptyStage extends StatelessWidget {
  final ValueChanged<String>? onTry;
  const _EmptyStage({this.onTry});

  /// One example prompt per document type — each maps to a real dispatch in
  /// `MockGenerator`, so tapping a chip builds a distinct, working app.
  static const _examples = [
    _Example('Landing', 'a landing page for a note-taking app'),
    _Example('Dashboard', 'an analytics dashboard'),
    _Example('Ecommerce', 'an ecommerce store with products'),
    _Example('Kanban', 'a kanban board for project tracking'),
    _Example('Chat', 'a messaging app with conversations'),
    _Example('Fitness', 'a fitness tracker with workouts'),
    _Example('Travel', 'a travel planner with itineraries'),
    _Example('Real Estate', 'a real estate listing app'),
    _Example('Restaurant', 'a restaurant menu with dishes'),
    _Example('Crypto', 'a cryptocurrency tracker'),
    _Example('Weather', 'a weather forecast app'),
    _Example('Music', 'a music streaming app'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Entrance(
          child: Icon(Icons.smartphone_outlined,
              size: 44, color: BuilderTheme.fgFaint.withValues(alpha: 0.5)),
        ),
        const SizedBox(height: 14),
        Entrance(
          delay: const Duration(milliseconds: 80),
          child: const Text(
            'Synthesize a Live App',
            style: TextStyle(color: BuilderTheme.fgMuted, fontSize: 15),
          ),
        ),
        const SizedBox(height: 6),
        Entrance(
          delay: const Duration(milliseconds: 160),
          child: Text(
            'Tap a chip or describe what you want.',
            style: TextStyle(
                color: BuilderTheme.fgFaint.withValues(alpha: 0.7),
                fontSize: 12),
          ),
        ),
        const SizedBox(height: 18),
        Entrance(
          delay: const Duration(milliseconds: 240),
          child: SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: _examples.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final ex = _examples[i];
                return Entrance(
                  delay: Duration(milliseconds: 300 + i * 60),
                  child: _ExampleChip(
                    label: ex.label,
                    onTap: onTry == null ? null : () => onTry!(ex.prompt),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Example {
  final String label;
  final String prompt;
  const _Example(this.label, this.prompt);
}

class _ExampleChip extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _ExampleChip({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return SpringPress(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: BuilderTheme.panelRaised,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: BuilderTheme.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: enabled ? BuilderTheme.fg : BuilderTheme.fgFaint,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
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
