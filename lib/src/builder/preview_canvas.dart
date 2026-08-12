// The center — the generated app, rendered live. A device-frame toggle
// (mobile / tablet / desktop) wraps the preview so you see the result at the
// shape it's meant for, and a crossfade softens the swap between generations.
// When there's nothing parsed yet, an honest empty state — not a fake success.

import 'package:flutter/material.dart';

import '../emit/emit.dart';
import '../ir/ir.dart';
import 'app_theme.dart';

enum DeviceFrame { mobile, tablet, desktop }

class PreviewCanvas extends StatelessWidget {
  final DeviceFrame device;
  final ValueChanged<DeviceFrame> onDeviceChanged;
  final PApp? parsed;
  final String? refusalText;

  const PreviewCanvas({
    super.key,
    required this.device,
    required this.onDeviceChanged,
    required this.parsed,
    this.refusalText,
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
      return const _EmptyStage();
    }
    return _DeviceFrame(
      device: device,
      child: ValoricApp(app: parsed!.app),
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
  const _DeviceFrame({required this.device, required this.child});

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
  const _EmptyStage();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.smartphone_outlined,
            size: 48, color: BuilderTheme.fgFaint.withValues(alpha: 0.5)),
        const SizedBox(height: 16),
        const Text(
          'Describe an app and hit Generate.',
          style: TextStyle(color: BuilderTheme.fgMuted, fontSize: 15),
        ),
        const SizedBox(height: 6),
        Text(
          'The live preview appears here.',
          style: TextStyle(color: BuilderTheme.fgFaint, fontSize: 13),
        ),
      ],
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
