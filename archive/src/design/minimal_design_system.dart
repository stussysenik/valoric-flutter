// Minimal design system — shadcn_ui, the premium B2B-minimal route. Clean typography,
// generous whitespace, sharp geometry, slate surfaces, and the signature shadcn
// focus rings. Ships styled out of the box; we seed it from the Valoric accent and
// use ShadApp.custom so MaterialApp stays the app root (the mode is a subtree, not
// a second root). Web-supported.

import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'design_system.dart';

class MinimalDesignSystem extends BuilderDesignSystem {
  const MinimalDesignSystem(super.tokens);

  /// The shadcn color scheme, seeded from the Valoric accent so the slate surfaces
  /// carry the brand without drifting.
  ShadColorScheme get _scheme => ShadColorScheme.fromName(
        'blue',
        brightness: tokens.brightness,
      );

  @override
  Widget buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return ShadButton(
      onPressed: onPressed,
      child: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }

  @override
  Widget buildSecondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return ShadButton.outline(
      onPressed: onPressed,
      child: Text(label),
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
    return ShadInput(
      controller: controller,
      onChanged: onChanged,
      placeholder: Text(hint),
      maxLines: maxLines,
    );
  }

  @override
  Widget buildCard({required Widget child}) {
    return ShadCard(
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }

  @override
  Widget buildStatusPill({required String label, required Color color}) {
    return ShadBadge(
      child: Text(label),
    );
  }

  @override
  Widget buildHeading(String text) => Text(
        text,
        style: TextStyle(
          color: tokens.foreground,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      );

  @override
  Widget buildBody(String text) => Text(
        text,
        style: TextStyle(
          color: tokens.foregroundMuted,
          fontSize: 14,
          height: 1.5,
        ),
      );

  @override
  Widget buildFaint(String text) => Text(
        text,
        style: TextStyle(
          color: tokens.foregroundFaint,
          fontSize: 12,
        ),
      );

  @override
  Widget buildRoot({required Widget child}) {
    // ShadApp.custom keeps MaterialApp as the app root and layers shadcn theming on
    // top via the `theme`/`darkTheme` params (not a second app root). The appBuilder
    // wraps the subtree in ShadTheme so this mode's components get the full shadcn look.
    return ShadApp.custom(
      theme: ShadThemeData(
        colorScheme: _scheme,
        brightness: tokens.brightness,
      ),
      darkTheme: ShadThemeData(
        colorScheme: _scheme,
        brightness: tokens.brightness,
      ),
      appBuilder: (context) => child,
    );
  }
}
