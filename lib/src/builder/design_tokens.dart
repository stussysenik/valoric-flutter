// Valoric Design Tokens — the single source of truth for the builder chrome.
//
// A cohesive design language that unifies Projects, Files, Generate, and
// History into one premium B2B surface. Every measurement, color, and motion
// value lives here so screens never drift.
//
// Principles:
//   • 60/30/10 color rule — 60% surface, 30% text/structure, 10% accent
//   • 8px grid — every spacing value is a multiple of 4, blocks multiples of 8
//   • Razor-thin borders (1px) — structure without weight
//   • Purposeful motion — brief, eased, never decorative
//   • Information density — show what matters, hide what doesn't

import 'package:flutter/material.dart';

// ── Color System ────────────────────────────────────────────────────────────

/// The complete color vocabulary. Light and dark are full mirrors — every role
/// resolves at both brightnesses so screens never need per-theme branches.
abstract final class ValoricColors {
  // ── Dark theme ──
  static const darkBg = Color(0xFF0A0A0C);
  static const darkPanel = Color(0xFF121216);
  static const darkPanelRaised = Color(0xFF1A1A20);
  static const darkPanelSunken = Color(0xFF0E0E12);
  static const darkBorder = Color(0xFF252529);
  static const darkBorderStrong = Color(0xFF3A3A42);
  static const darkFg = Color(0xFFEDEDF2);
  static const darkFgMuted = Color(0xFF9898A8);
  static const darkFgFaint = Color(0xFF5C5C6A);
  static const darkAccent = Color(0xFF5C7CFF);
  static const darkAccentMuted = Color(0xFF4665E0);
  static const darkAccentSubtle = Color(0x1A5C7CFF);
  static const darkSuccess = Color(0xFF34D399);
  static const darkWarning = Color(0xFFFBBF24);
  static const darkError = Color(0xFFFF5C5C);
  static const darkErrorSubtle = Color(0x1AFF5C5C);

  // ── Light theme ──
  static const lightBg = Color(0xFFFAFAFB);
  static const lightPanel = Color(0xFFFFFFFF);
  static const lightPanelRaised = Color(0xFFF4F4F7);
  static const lightPanelSunken = Color(0xFFECECF0);
  static const lightBorder = Color(0xFFE0E0E6);
  static const lightBorderStrong = Color(0xFFC8C8D2);
  static const lightFg = Color(0xFF111118);
  static const lightFgMuted = Color(0xFF5A5A6A);
  static const lightFgFaint = Color(0xFF8E8E9E);
  static const lightAccent = Color(0xFF5C7CFF);
  static const lightAccentMuted = Color(0xFF4665E0);
  static const lightAccentSubtle = Color(0x1A5C7CFF);
  static const lightSuccess = Color(0xFF059669);
  static const lightWarning = Color(0xFFD97706);
  static const lightError = Color(0xFFDC2626);
  static const lightErrorSubtle = Color(0x1ADC2626);

  // ── Semantic colors (brightness-aware) ──
  static Color bg(Brightness b) => b == Brightness.dark ? darkBg : lightBg;
  static Color panel(Brightness b) =>
      b == Brightness.dark ? darkPanel : lightPanel;
  static Color panelRaised(Brightness b) =>
      b == Brightness.dark ? darkPanelRaised : lightPanelRaised;
  static Color panelSunken(Brightness b) =>
      b == Brightness.dark ? darkPanelSunken : lightPanelSunken;
  static Color border(Brightness b) =>
      b == Brightness.dark ? darkBorder : lightBorder;
  static Color borderStrong(Brightness b) =>
      b == Brightness.dark ? darkBorderStrong : lightBorderStrong;
  static Color fg(Brightness b) => b == Brightness.dark ? darkFg : lightFg;
  static Color fgMuted(Brightness b) =>
      b == Brightness.dark ? darkFgMuted : lightFgMuted;
  static Color fgFaint(Brightness b) =>
      b == Brightness.dark ? darkFgFaint : lightFgFaint;
  static Color accent(Brightness b) =>
      b == Brightness.dark ? darkAccent : lightAccent;
  static Color accentMuted(Brightness b) =>
      b == Brightness.dark ? darkAccentMuted : lightAccentMuted;
  static Color accentSubtle(Brightness b) =>
      b == Brightness.dark ? darkAccentSubtle : lightAccentSubtle;
  static Color success(Brightness b) =>
      b == Brightness.dark ? darkSuccess : lightSuccess;
  static Color warning(Brightness b) =>
      b == Brightness.dark ? darkWarning : lightWarning;
  static Color error(Brightness b) =>
      b == Brightness.dark ? darkError : lightError;
  static Color errorSubtle(Brightness b) =>
      b == Brightness.dark ? darkErrorSubtle : lightErrorSubtle;

  // ── Context-aware resolution ──
  static Color bgOf(BuildContext context) => bg(_brightness(context));
  static Color panelOf(BuildContext context) => panel(_brightness(context));
  static Color panelRaisedOf(BuildContext context) =>
      panelRaised(_brightness(context));
  static Color panelSunkenOf(BuildContext context) =>
      panelSunken(_brightness(context));
  static Color borderOf(BuildContext context) => border(_brightness(context));
  static Color borderStrongOf(BuildContext context) =>
      borderStrong(_brightness(context));
  static Color fgOf(BuildContext context) => fg(_brightness(context));
  static Color fgMutedOf(BuildContext context) => fgMuted(_brightness(context));
  static Color fgFaintOf(BuildContext context) =>
      fgFaint(_brightness(context));
  static Color accentOf(BuildContext context) => accent(_brightness(context));
  static Color accentMutedOf(BuildContext context) =>
      accentMuted(_brightness(context));
  static Color accentSubtleOf(BuildContext context) =>
      accentSubtle(_brightness(context));
  static Color successOf(BuildContext context) => success(_brightness(context));
  static Color warningOf(BuildContext context) => warning(_brightness(context));
  static Color errorOf(BuildContext context) => error(_brightness(context));
  static Color errorSubtleOf(BuildContext context) =>
      errorSubtle(_brightness(context));

  static Brightness _brightness(BuildContext context) =>
      Theme.of(context).brightness;
}

// ── Spacing System ──────────────────────────────────────────────────────────

/// 4px base grid. Every value is a multiple of 4; block values (card heights,
/// row heights) are multiples of 8.
abstract final class ValoricSpacing {
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s10 = 10;
  static const double s12 = 12;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s56 = 56;
  static const double s64 = 64;

  // Semantic aliases
  static const double xs = s4;
  static const double sm = s8;
  static const double md = s12;
  static const double lg = s16;
  static const double xl = s24;
  static const double xxl = s32;
}

// ── Radius Scale ────────────────────────────────────────────────────────────

abstract final class ValoricRadius {
  static const double none = 0;
  static const double xs = 2;
  static const double sm = 4;
  static const double md = 6;
  static const double lg = 8;
  static const double xl = 12;
  static const double xxl = 16;
  static const double pill = 999;
}

// ── Typography ──────────────────────────────────────────────────────────────

/// Type scale — productive, dense, B2B-appropriate. Based on IBM Carbon's
/// productive type ramp. All sizes in logical pixels.
abstract final class ValoricType {
  static const double display = 32;
  static const double headline = 24;
  static const double title = 20;
  static const double subtitle = 16;
  static const double body = 14;
  static const double caption = 12;
  static const double micro = 10;

  // Line heights (multipliers)
  static const double tight = 1.2;
  static const double normal = 1.4;
  static const double relaxed = 1.6;

  // Letter spacing
  static const double tracked = 0.5;
  static const double normalTracking = 0;
  static const double tightTracking = -0.3;
}

// ── Motion ──────────────────────────────────────────────────────────────────

/// Motion tokens — brief, purposeful, never decorative.
abstract final class ValoricMotion {
  static const instant = Duration(milliseconds: 70);
  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 300);
  static const emphasis = Duration(milliseconds: 400);

  static const standard = Curves.easeInOutCubic;
  static const entrance = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;
  static const spring = Curves.easeOutBack;
}

// ── Elevation ───────────────────────────────────────────────────────────────

/// Shadow system — subtle depth that never shouts.
abstract final class ValoricElevation {
  static List<BoxShadow> none = [];

  static List<BoxShadow> card(Brightness b) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: b == Brightness.dark ? 0.3 : 0.06),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> raised(Brightness b) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: b == Brightness.dark ? 0.4 : 0.08),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: b == Brightness.dark ? 0.2 : 0.04),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> floating(Brightness b) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: b == Brightness.dark ? 0.5 : 0.12),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: b == Brightness.dark ? 0.2 : 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];
}
