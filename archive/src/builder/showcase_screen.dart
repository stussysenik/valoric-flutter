// Showcase — the truth.
//
// Renders the composition engine's output through the emitter with the full
// Scandinavian design system. A variant toggle (Scandinavian / Dark / Warm
// Editorial) re-renders the same IR with different DesignSystem configs, proving
// the architecture: IR carries intent, the design system decides how intent
// looks. This is the screen that sells the vision — "describe what you want,
// and our design knowledge composes it beautifully."

import 'package:flutter/material.dart';

import '../ai/composition_engine.dart';
import '../emit/emit.dart';
import '../eval/eval.dart';
import '../ir/ir.dart';
import '../scale/style.dart';
import 'app_theme.dart';
import 'preview_canvas.dart';
import 'shimmer.dart';

/// The active design system variant. Cycling these re-renders the same IR
/// differently — the core proof that design knowledge is configuration.
enum DesignVariant {
  scandinavian('Scandinavian', 'White · ink · blue accent'),
  dark('Dark Mode', 'Dark surface · light text'),
  warm('Warm Editorial', 'Warm paper · amber accent');

  final String label;
  final String description;
  const DesignVariant(this.label, this.description);

  DesignSystem get system => switch (this) {
        DesignVariant.scandinavian => DesignSystem.scandinavian,
        DesignVariant.dark => DesignSystem.darkMode,
        DesignVariant.warm => DesignSystem.warmEditorial,
      };
}

/// Showcase screen — renders the composition engine's reading list with a
/// design system variant selector. The proof that the system works.
class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({super.key});

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  DesignVariant _variant = DesignVariant.scandinavian;
  DeviceFrame _device = DeviceFrame.mobile;

  // The composition engine builds this once. Same IR for all variants.
  static final App _app = DesignKnowledge().composeReadingList(items: const [
    ReadingItem(
      key: 'b1',
      title: 'Design as Art',
      author: 'Bruno Munari',
      tag: 'Design',
      coverUrl: 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400',
    ),
    ReadingItem(
      key: 'b2',
      title: 'The Design of Everyday Things',
      author: 'Don Norman',
      tag: 'UX',
      coverUrl: 'https://images.unsplash.com/photo-1589829085413-56de8ae18c73?w=400',
    ),
    ReadingItem(
      key: 'b3',
      title: 'Grid Systems',
      author: 'Josef Müller-Brockmann',
      tag: 'Layout',
      coverUrl: 'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?w=400',
    ),
    ReadingItem(
      key: 'b4',
      title: 'Thinking with Type',
      author: 'Ellen Lupton',
      tag: 'Typography',
      coverUrl: 'https://images.unsplash.com/photo-1524578271613-d550eacf6090?w=400',
    ),
    ReadingItem(
      key: 'b5',
      title: 'Sprint',
      author: 'Jake Knapp',
      tag: 'Process',
      coverUrl: 'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=400',
    ),
    ReadingItem(
      key: 'b6',
      title: 'Atomic Design',
      author: 'Brad Frost',
      tag: 'Systems',
      coverUrl: 'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=400',
    ),
  ]);

  Rt? _rt;

  @override
  void initState() {
    super.initState();
    _rt = Eval.init(_app);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = switch (_variant) {
      DesignVariant.scandinavian => Brightness.light,
      DesignVariant.dark => Brightness.dark,
      DesignVariant.warm => Brightness.light,
    };

    return Row(
      children: [
        // Left control rail
        _controlRail(brightness),
        // Preview area
        Expanded(
          child: _previewArea(brightness),
        ),
      ],
    );
  }

  Widget _controlRail(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? BuilderTheme.bgDeep : BuilderTheme.panelBg;
    final fg = isDark ? BuilderTheme.fg : BuilderTheme.fg;
    final muted = isDark ? BuilderTheme.fgMuted : BuilderTheme.fgMuted;

    return Container(
      width: 320,
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Showcase',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: fg)),
                const SizedBox(height: 4),
                Text('Composition engine output · Scandinavian design system',
                    style: TextStyle(fontSize: 12, color: muted)),
              ],
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Design variant selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text('DESIGN SYSTEM',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: muted)),
          ),
          const SizedBox(height: 8),
          for (final v in DesignVariant.values)
            _variantTile(v, fg, muted),

          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Device frame selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text('DEVICE',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: muted)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                for (final d in DeviceFrame.values)
                  Expanded(child: _deviceChip(d, fg, muted)),
              ],
            ),
          ),

          const Spacer(),

          // Info card
          Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? BuilderTheme.panelRaised.withValues(alpha: 0.3)
                    : const Color(0xFFF7F7F8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: isDark ? BuilderTheme.border : const Color(0xFFE5E5E8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How it works',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: fg)),
                  const SizedBox(height: 8),
                  Text(
                      'The composition engine encodes design knowledge as code. '
                      'The same IR renders differently based on the active design '
                      'system — intent is separate from aesthetic.',
                      style: TextStyle(fontSize: 12, color: muted, height: 1.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _variantTile(DesignVariant v, Color fg, Color muted) {
    final selected = _variant == v;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _variant = v),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF5C7CFF).withValues(alpha: 0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: selected
                  ? Border.all(color: const Color(0xFF5C7CFF), width: 1)
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: selected ? const Color(0xFF5C7CFF) : muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.label,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w400,
                              color: fg)),
                      Text(v.description,
                          style: TextStyle(fontSize: 11, color: muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _deviceChip(DeviceFrame d, Color fg, Color muted) {
    final selected = _device == d;
    final label = switch (d) {
      DeviceFrame.mobile => 'Mobile',
      DeviceFrame.tablet => 'Tablet',
      DeviceFrame.desktop => 'Desktop',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _device = d),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF5C7CFF)
                  : fg.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? Colors.white : muted)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _previewArea(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return Container(
      color: isDark ? const Color(0xFF0E0E10) : const Color(0xFFF7F7F8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Variant label
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                    '${_variant.label} · ${_device.name}',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.7)
                            : Colors.black.withValues(alpha: 0.6))),
              ),
            ),

            // Device frame with the rendered app
            _DeviceFrame(
              device: _device,
              child: EmitterDesignScope(
                designSystem: _variant.system,
                child: ValoricApp(
                  app: _app,
                  brightness: brightness,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Device frame — wraps the preview in a phone/tablet/desktop bezel.
class _DeviceFrame extends StatelessWidget {
  final DeviceFrame device;
  final Widget child;

  const _DeviceFrame({required this.device, required this.child});

  @override
  Widget build(BuildContext context) {
    final config = switch (device) {
      DeviceFrame.mobile => (390.0, 12.0, 24.0),
      DeviceFrame.tablet => (768.0, 16.0, 20.0),
      DeviceFrame.desktop => (1280.0, 0.0, 12.0),
    };
    final (width, radius, padding) = config;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: const Color(0xFF111118),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 40,
              offset: const Offset(0, 20)),
        ],
      ),
      padding: EdgeInsets.all(padding),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 4),
        child: SizedBox(
          height: device == DeviceFrame.desktop ? 700 : 700,
          child: child,
        ),
      ),
    );
  }
}
