// The design-system abstraction — the spine of the switchable design modes.
//
// The builder chrome and the interview wizard never consume a UI library directly.
// They consume a [BuilderDesignSystem], which exposes (1) a set of design tokens
// (colors + radii, resolved against light/dark) and (2) a small set of component
// builders (primary button, text input, card, text, status pill). Three concrete
// implementations map those builders to three different libraries:
//
//   * Native  -> Flutter built-in Cupertino
//   * Minimal -> shadcn_ui
//   * Token   -> mix
//
// Each implementation is free to use its library's distinctive idioms (Cupertino
// bounce + cursors, shadcn focus rings + slate surfaces, mix squircle + gradient
// variants) inside the shared builder signatures — so the *tokens* stay shared but
// the *rendering* stays native to each philosophy. The toggle in the top bar swaps
// the [BuilderDesignSystem] under a [DesignModeScope]; the chrome and wizard restyle.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../builder/app_theme.dart';
import 'carbon_design_system.dart';
import 'minimal_design_system.dart';
import 'native_design_system.dart';
import 'token_design_system.dart';

/// The three design philosophies the builder can render in. Toggled live from the
/// top bar; each is a complete, separable design system.
enum DesignMode { native, minimal, token, carbon }

/// The design tokens the builders consume. Resolved against [brightness] so a single
/// struct carries both the light and dark values an implementation needs. Mirrors the
/// palette already defined in [BuilderTheme] so the modes can't drift from the brand.
class DesignTokens {
  final Brightness brightness;

  final Color background;
  final Color panelBg;
  final Color panelRaised;
  final Color border;
  final Color foreground;
  final Color foregroundMuted;
  final Color foregroundFaint;
  final Color accent;
  final Color accentMuted;
  final Color success;
  final Color danger;

  final double radiusControl;
  final double radiusCard;
  final double radiusPanel;

  const DesignTokens({
    required this.brightness,
    required this.background,
    required this.panelBg,
    required this.panelRaised,
    required this.border,
    required this.foreground,
    required this.foregroundMuted,
    required this.foregroundFaint,
    required this.accent,
    required this.accentMuted,
    required this.success,
    required this.danger,
    required this.radiusControl,
    required this.radiusCard,
    required this.radiusPanel,
  });

  /// Builds the canonical Valoric token set for the given brightness. Every mode
  /// seeds from the same electric accent (#5C7CFF) so the brand stays constant while
  /// the design *language* changes.
  factory DesignTokens.valoric(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return DesignTokens(
      brightness: brightness,
      background: isDark ? BuilderTheme.bgDeep : const Color(0xFFFFFFFF),
      panelBg: isDark ? BuilderTheme.panelBg : const Color(0xFFF7F7F8),
      panelRaised:
          isDark ? BuilderTheme.panelRaised : const Color(0xFFE5E5E8),
      border: isDark ? BuilderTheme.border : const Color(0xFFD4D4D9),
      foreground: isDark ? BuilderTheme.fg : const Color(0xFF111118),
      foregroundMuted: isDark ? BuilderTheme.fgMuted : const Color(0xFF575766),
      foregroundFaint: isDark ? BuilderTheme.fgFaint : const Color(0xFF8E8E99),
      accent: BuilderTheme.accent,
      accentMuted: BuilderTheme.accentMuted,
      success: BuilderTheme.green,
      danger: BuilderTheme.red,
      radiusControl: BuilderTheme.radiusControl,
      radiusCard: BuilderTheme.radiusCard,
      radiusPanel: BuilderTheme.radiusPanel,
    );
  }
}

/// The abstraction. Builders return widgets built from [tokens]; each concrete impl
/// renders them with its own library. Keeping the surface small (only what the
/// wizard + chrome actually use) stops it from becoming a lowest-common-denominator
/// that flattens the three philosophies into one look.
abstract class BuilderDesignSystem {
  final DesignTokens tokens;
  const BuilderDesignSystem(this.tokens);

  Widget buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  });

  Widget buildSecondaryButton({
    required String label,
    required VoidCallback? onPressed,
  });

  Widget buildTextInput({
    required TextEditingController controller,
    required String hint,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
    TextInputType? keyboardType,
  });

  Widget buildCard({required Widget child});

  Widget buildStatusPill({required String label, required Color color});

  Widget buildHeading(String text);

  Widget buildBody(String text);

  Widget buildFaint(String text);

  /// Wraps [child] in whatever root theming this mode needs (CupertinoTheme /
  /// ShadApp / MixScope). MaterialApp stays the app root; each mode is a subtree.
  Widget buildRoot({required Widget child});
}

/// Holds the selected [DesignMode] + brightness and resolves the concrete
/// [BuilderDesignSystem]. Provided through the tree so the chrome and wizard can
/// read the current design system with [DesignModeScope.of]. The mode toggle in the
/// top bar calls [DesignModeScope.update] on the ancestor, which rebuilds this scope
/// and restyles the subtree under an AnimatedSwitcher.
class DesignModeScope extends InheritedWidget {
  final DesignMode mode;
  final Brightness brightness;
  final ValueChanged<DesignMode> onModeChanged;

  const DesignModeScope({
    super.key,
    required this.mode,
    required this.brightness,
    required this.onModeChanged,
    required super.child,
  });

  /// Resolves the concrete design system for the current mode + brightness.
  BuilderDesignSystem get designSystem => designSystemFor(mode, brightness);

  static BuilderDesignSystem designSystemFor(
      DesignMode mode, Brightness brightness) {
    final tokens = DesignTokens.valoric(brightness);
    return switch (mode) {
      DesignMode.native => NativeDesignSystem(tokens),
      DesignMode.minimal => MinimalDesignSystem(tokens),
      DesignMode.token => TokenDesignSystem(tokens),
      DesignMode.carbon => CarbonDesignSystem(tokens),
    };
  }

  static DesignModeScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<DesignModeScope>();
    assert(scope != null, 'DesignModeScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(DesignModeScope oldWidget) =>
      mode != oldWidget.mode || brightness != oldWidget.brightness;
}
