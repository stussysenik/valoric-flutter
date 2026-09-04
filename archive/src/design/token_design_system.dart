// Token design system — mix, the utility-first / token-driven route. Design tokens
// (colors, spacing) are declared once at the root via MixScope and consumed anywhere
// through fluent BoxStyler / TextStyler calls. The philosophy: styling is fully
// decoupled from widget architecture; a centralized token map is the single source
// of truth and every widget reads from it. Seeds the same Valoric accent so the
// brand is constant; the *language* is atomic and composable.
//
// mix 2.1.0 API: Box(style: BoxStyler()..., child:) and
// StyledText(text, style: TextStyler()...). Tokens override `call()` to return typed
// refs (ColorRef implements Color, DoubleRef implements double), so passing `_accent()`
// or `_spaceSm()` anywhere its base type is expected resolves against MixScope.

import 'package:flutter/material.dart';
import 'package:mix/mix.dart';

import 'design_system.dart';

class TokenDesignSystem extends BuilderDesignSystem {
  TokenDesignSystem(super.tokens);

  // Token handles — the atomic names stylers reference.
  final _accent = ColorToken('accent');
  final _panelRaised = ColorToken('panelRaised');
  final _border = ColorToken('border');
  final _foreground = ColorToken('foreground');
  final _muted = ColorToken('muted');
  final _faint = ColorToken('faint');
  final _success = ColorToken('success');
  final _danger = ColorToken('danger');

  final _spaceSm = SpaceToken('sm');
  final _spaceMd = SpaceToken('md');

  /// The token map provided at the root — the "centralized stylesheet". ColorToken /
  /// SpaceToken refs resolve against it at build time.
  Map<ColorToken, Color> get _colors => {
        _accent: tokens.accent,
        _panelRaised: tokens.panelRaised,
        _border: tokens.border,
        _foreground: tokens.foreground,
        _muted: tokens.foregroundMuted,
        _faint: tokens.foregroundFaint,
        _success: tokens.success,
        _danger: tokens.danger,
      };

  Map<SpaceToken, double> get _spaces => {
        _spaceSm: 8,
        _spaceMd: 16,
      };

  @override
  Widget buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return PressableBox(
      onPress: loading ? null : onPressed,
      style: BoxStyler()
          .color(_accent())
          .borderRadius(BorderRadiusMix.circular(tokens.radiusCard))
          .padding(EdgeInsetsGeometryMix.all(_spaceMd())),
      child: loading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: tokens.foreground,
              ),
            )
          : StyledText(label, style: TextStyler().color(tokens.background)),
    );
  }

  @override
  Widget buildSecondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return PressableBox(
      onPress: onPressed,
      style: BoxStyler()
          .border(BoxBorderMix.color(_border()))
          .borderRadius(BorderRadiusMix.circular(tokens.radiusCard))
          .padding(EdgeInsetsGeometryMix.all(_spaceMd())),
      child: StyledText(label, style: TextStyler().color(_foreground())),
    );
  }

  @override
  Widget buildTextInput({
    required TextEditingController controller,
    required String hint,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Box(
      style: BoxStyler()
          .color(_panelRaised())
          .border(BoxBorderMix.color(_border()))
          .borderRadius(BorderRadiusMix.circular(tokens.radiusCard))
          .padding(EdgeInsetsGeometryMix.all(_spaceMd())),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(color: tokens.foreground),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: tokens.foregroundFaint),
          border: InputBorder.none,
          isDense: true,
        ),
      ),
    );
  }

  @override
  Widget buildCard({required Widget child}) {
    return Box(
      style: BoxStyler()
          .color(_panelRaised())
          .border(BoxBorderMix.color(_border()))
          .borderRadius(BorderRadiusMix.circular(tokens.radiusCard))
          .padding(EdgeInsetsGeometryMix.all(_spaceMd())),
      child: child,
    );
  }

  @override
  Widget buildStatusPill({required String label, required Color color}) {
    return Box(
      style: BoxStyler()
          .color(color.withValues(alpha: 0.12))
          .borderRadius(BorderRadiusMix.circular(999))
          .padding(EdgeInsetsGeometryMix.all(_spaceSm())),
      child: StyledText(label, style: TextStyler().color(color)),
    );
  }

  @override
  Widget buildHeading(String text) => StyledText(
        text,
        style: TextStyler()
            .color(_foreground())
            .fontSize(22)
            .fontWeight(FontWeight.w700),
      );

  @override
  Widget buildBody(String text) => StyledText(
        text,
        style: TextStyler().color(_muted()).fontSize(14),
      );

  @override
  Widget buildFaint(String text) => StyledText(
        text,
        style: TextStyler().color(_faint()).fontSize(12),
      );

  @override
  Widget buildRoot({required Widget child}) {
    // MixScope is an InheritedWidget — provides the token map to the whole subtree.
    // Composes cleanly under MaterialApp (no second app root).
    return MixScope(
      colors: _colors,
      spaces: _spaces,
      child: child,
    );
  }
}
