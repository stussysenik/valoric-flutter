// The builder chrome's own dark theme — distinct from whatever the generated
// app renders. Deep neutral surfaces, a thin border rhythm, an indigo accent,
// and the IR's Sans/Mono families for prose vs. the code panels. The generated
// app paints itself; this is only the frame around it.

import 'package:flutter/material.dart';

class BuilderTheme {
  BuilderTheme._();

  static const _bgDeep = Color(0xFF0B0D12);
  static const _bg = Color(0xFF11141B);
  static const _bgRaised = Color(0xFF161A23);
  static const _border = Color(0xFF232838);
  static const _borderFaint = Color(0xFF1B2030);
  static const _fg = Color(0xFFE6E9F0);
  static const _fgMuted = Color(0xFF9AA3B8);
  static const _fgFaint = Color(0xFF5C6478);
  static const _accent = Color(0xFF6366F1);
  static const _accentMuted = Color(0xFF4F46E5);
  static const _green = Color(0xFF34D399);
  static const _red = Color(0xFFF87171);

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final scheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: Brightness.dark,
    ).copyWith(
      surface: _bg,
      primary: _accent,
    );

    return base.copyWith(
      scaffoldBackgroundColor: _bgDeep,
      colorScheme: scheme,
      splashFactory: InkSparkle.splashFactory,
      dividerColor: _borderFaint,
      inputDecorationTheme: _inputTheme,
      textButtonTheme: TextButtonThemeData(style: _buttonStyle),
      filledButtonTheme: FilledButtonThemeData(style: _buttonStyle),
      textTheme: base.textTheme.apply(
        bodyColor: _fg,
        displayColor: _fg,
        decorationColor: _fgMuted,
      ),
    );
  }

  static const _inputTheme = InputDecorationTheme(
    filled: true,
    fillColor: _bgRaised,
    border: OutlineInputBorder(
      borderSide: BorderSide(color: _border),
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: _border),
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(color: _accent, width: 1.5),
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    isDense: true,
  );

  static final _buttonStyle = ButtonStyle(
    padding: WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
    ),
  );

  // Surface fills for panels and cards.
  static const Color bgDeep = _bgDeep;
  static const Color panelBg = _bg;
  static const Color panelRaised = _bgRaised;
  static const Color border = _border;
  static const Color borderFaint = _borderFaint;
  static const Color fg = _fg;
  static const Color fgMuted = _fgMuted;
  static const Color fgFaint = _fgFaint;
  static const Color accent = _accent;
  static const Color accentMuted = _accentMuted;
  static const Color green = _green;
  static const Color red = _red;
}
