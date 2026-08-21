// The builder chrome's design system tokens — strict 1:1 match with `~/Desktop/valoric/DESIGN.md`.
// Supports both dark and light themes with electric blue (#5C7CFF) accent, razor-thin borders,
// and exact radius scale (control: 2, card: 4, panel: 6, pill: 999).

import 'package:flutter/material.dart';

class BuilderTheme {
  BuilderTheme._();

  // Dark Mode Tokens (DESIGN.md)
  static const _darkBgDeep = Color(0xFF0E0E10);
  static const _darkPanelBg = Color(0xFF17171C);
  static const _darkPanelRaised = Color(0xFF1F1F26);
  static const _darkBorder = Color(0xFF2C2C35);
  static const _darkBorderStrong = Color(0xFF3A3A45);
  static const _darkFg = Color(0xFFEDEDF0);
  static const _darkFgMuted = Color(0xFF9A9AA6);
  static const _darkFgFaint = Color(0xFF63636E);

  // Light Mode Tokens (DESIGN.md)
  static const _lightBgDeep = Color(0xFFFFFFFF);
  static const _lightPanelBg = Color(0xFFF7F7F8);
  static const _lightPanelRaised = Color(0xFFE5E5E8);
  static const _lightBorder = Color(0xFFD4D4D9);
  static const _lightBorderStrong = Color(0xFFC2C2CC);
  static const _lightFg = Color(0xFF111118);
  static const _lightFgMuted = Color(0xFF575766);
  static const _lightFgFaint = Color(0xFF8E8E99);

  // Shared Accent & Action Tokens (DESIGN.md)
  static const _accent = Color(0xFF5C7CFF);
  static const _accentMuted = Color(0xFF4665E0);
  static const _green = Color(0xFF34D399);
  static const _red = Color(0xFFFF5C5C);

  // Radii Scale (DESIGN.md)
  static const double radiusControl = 2.0;
  static const double radiusCard = 4.0;
  static const double radiusPanel = 6.0;
  static const double radiusDialog = 8.0;
  static const double radiusPill = 999.0;

  static ThemeData get dark => _buildTheme(
        brightness: Brightness.dark,
        bgDeep: _darkBgDeep,
        panelBg: _darkPanelBg,
        panelRaised: _darkPanelRaised,
        border: _darkBorder,
        fg: _darkFg,
        fgMuted: _darkFgMuted,
      );

  static ThemeData get light => _buildTheme(
        brightness: Brightness.light,
        bgDeep: _lightBgDeep,
        panelBg: _lightPanelBg,
        panelRaised: _lightPanelRaised,
        border: _lightBorder,
        fg: _lightFg,
        fgMuted: _lightFgMuted,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color bgDeep,
    required Color panelBg,
    required Color panelRaised,
    required Color border,
    required Color fg,
    required Color fgMuted,
  }) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    final scheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: brightness,
    ).copyWith(
      surface: panelBg,
      primary: _accent,
      outline: border,
    );

    return base.copyWith(
      scaffoldBackgroundColor: bgDeep,
      colorScheme: scheme,
      dividerColor: border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panelRaised,
        border: OutlineInputBorder(
          borderSide: BorderSide(color: border),
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: border),
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: _accent, width: 1.5),
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: fg,
        displayColor: fg,
        decorationColor: fgMuted,
      ),
    );
  }

  // Dynamic Context-Aware Token Resolution
  static bool isDarkOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgDeepOf(BuildContext context) =>
      isDarkOf(context) ? _darkBgDeep : _lightBgDeep;
  static Color panelBgOf(BuildContext context) =>
      isDarkOf(context) ? _darkPanelBg : _lightPanelBg;
  static Color panelRaisedOf(BuildContext context) =>
      isDarkOf(context) ? _darkPanelRaised : _lightPanelRaised;
  static Color borderOf(BuildContext context) =>
      isDarkOf(context) ? _darkBorder : _lightBorder;
  static Color borderStrongOf(BuildContext context) =>
      isDarkOf(context) ? _darkBorderStrong : _lightBorderStrong;
  static Color fgOf(BuildContext context) =>
      isDarkOf(context) ? _darkFg : _lightFg;
  static Color fgMutedOf(BuildContext context) =>
      isDarkOf(context) ? _darkFgMuted : _lightFgMuted;
  static Color fgFaintOf(BuildContext context) =>
      isDarkOf(context) ? _darkFgFaint : _lightFgFaint;
  // Accent (interactive/highlight) tone. Stateless helper over the token so
  // widgets that lack a theme-binding context (e.g. filter pills) can read it.
  static Color accentOf(BuildContext context) => _accent;

  // Surface fills for panels and cards (defaults for static dark contexts)
  static const Color bgDeep = _darkBgDeep;
  static const Color panelBg = _darkPanelBg;
  static const Color panelRaised = _darkPanelRaised;
  static const Color border = _darkBorder;
  static const Color borderFaint = _darkBorder;
  static const Color fg = _darkFg;
  static const Color fgMuted = _darkFgMuted;
  static const Color fgFaint = _darkFgFaint;
  static const Color accent = _accent;
  static const Color accentMuted = _accentMuted;
  static const Color green = _green;
  static const Color red = _red;
}
