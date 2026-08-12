// The center — the generated app, rendered live. A device-frame toggle
// (mobile / tablet / desktop) wraps the preview so you see the result at the
// shape it's meant for, and a crossfade softens the swap between generations.
// When there's nothing parsed yet, an honest empty state — not a fake success.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../emit/emit.dart';
import '../ir/ir.dart';
import 'app_theme.dart';

enum DeviceFrame { mobile, tablet, desktop }

class PreviewCanvas extends StatelessWidget {
  final DeviceFrame device;
  final ValueChanged<DeviceFrame> onDeviceChanged;
  final GenerationStatus status;
  final PApp? parsed;
  final String? refusalText;
  final ValueChanged<String>? onTry;

  const PreviewCanvas({
    super.key,
    required this.device,
    required this.onDeviceChanged,
    required this.status,
    required this.parsed,
    this.refusalText,
    this.onTry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BuilderTheme.panelBg,
      child: Column(
        children: [
          _DeviceBar(
            device: device,
            onDeviceChanged: onDeviceChanged,
          ),
          const Divider(height: 1),
          Expanded(
            child: Center(
              child: _buildStage(),
            ),
          ),
        ],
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
    // it swaps in a loading stage. First mount shows the app with no animation.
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
          : _DeviceFrame(
              key: ValueKey(parsed),
              device: device,
              child: ValoricApp(app: parsed!.app),
            ),
    );
  }
}

class _LoadingStage extends StatefulWidget {
  const _LoadingStage({super.key});

  @override
  State<_LoadingStage> createState() => _LoadingStageState();
}

class _LoadingStageState extends State<_LoadingStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  late final Animation<double> _opacity =
      Tween<double>(begin: 0.35, end: 1.0).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: _opacity,
          child: Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              color: BuilderTheme.accent,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Generating…',
          style: TextStyle(color: BuilderTheme.fgFaint, fontSize: 13),
        ),
      ],
    );
  }
}

class _DeviceBar extends StatelessWidget {
  final DeviceFrame device;
  final ValueChanged<DeviceFrame> onDeviceChanged;
  const _DeviceBar({required this.device, required this.onDeviceChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Text(
            'PREVIEW',
            style: TextStyle(
              color: BuilderTheme.fgFaint,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const Spacer(),
          for (final d in DeviceFrame.values)
            _DeviceButton(
              label: d.label,
              icon: d.icon,
              selected: d == device,
              onTap: () => onDeviceChanged(d),
            ),
        ],
      ),
    );
  }
}

class _DeviceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _DeviceButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? BuilderTheme.accent.withValues(alpha: 0.15) : null,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon,
              size: 16,
              color: selected ? BuilderTheme.accent : BuilderTheme.fgFaint),
        ),
      ),
    );
  }
}

class _DeviceFrame extends StatelessWidget {
  final DeviceFrame device;
  final Widget child;
  const _DeviceFrame({super.key, required this.device, required this.child});

  @override
  Widget build(BuildContext context) {
    const bgDeep = BuilderTheme.bgDeep;
    final (width, padding, radius) = switch (device) {
      DeviceFrame.mobile => (390.0, 12.0, 24.0),
      DeviceFrame.tablet => (768.0, 16.0, 20.0),
      DeviceFrame.desktop => (1280.0, 0.0, 12.0),
    };

    final frame = Container(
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
      child: child,
    );

    return Padding(
      padding: EdgeInsets.all(padding),
      child: device == DeviceFrame.desktop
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
    _Example('Gallery', 'a photo gallery'),
    _Example('Tabs', 'an app with tabs'),
    _Example('Todos', 'a todo list'),
    _Example('Settings', 'a settings form'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.smartphone_outlined,
            size: 44, color: BuilderTheme.fgFaint.withValues(alpha: 0.5)),
        const SizedBox(height: 14),
        const Text(
          'Try one, or write your own.',
          style: TextStyle(color: BuilderTheme.fgMuted, fontSize: 15),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: _examples.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final ex = _examples[i];
              return _ExampleChip(
                label: ex.label,
                onTap: onTry == null ? null : () => onTry!(ex.prompt),
              );
            },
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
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

extension on DeviceFrame {
  String get label => switch (this) {
        DeviceFrame.mobile => 'Mobile',
        DeviceFrame.tablet => 'Tablet',
        DeviceFrame.desktop => 'Desktop',
      };

  IconData get icon => switch (this) {
        DeviceFrame.mobile => Icons.smartphone_outlined,
        DeviceFrame.tablet => Icons.tablet_mac_outlined,
        DeviceFrame.desktop => Icons.desktop_mac_outlined,
      };
}
