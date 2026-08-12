// Native design system — Flutter's built-in Cupertino, the cross-platform Apple
// language. Bounce physics, iOS system fonts, Cupertino focus rings and cursors.
// Renders faithfully on web (unlike macos_ui, which is macOS-only), so this is the
// consistent Native surface everywhere. Seeded from the same Valoric accent as the
// other modes — the brand stays constant, the *language* goes full Apple.

import 'package:flutter/cupertino.dart';

import 'design_system.dart';

class NativeDesignSystem extends BuilderDesignSystem {
  const NativeDesignSystem(super.tokens);

  @override
  Widget buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return CupertinoButton.filled(
      onPressed: loading ? null : onPressed,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      borderRadius: BorderRadius.circular(tokens.radiusCard),
      child: loading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CupertinoActivityIndicator(
                radius: 8,
                color: CupertinoColors.white.withValues(alpha: 0.9),
              ),
            )
          : Text(label),
    );
  }

  @override
  Widget buildSecondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return CupertinoButton(
      onPressed: onPressed,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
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
    return CupertinoTextField(
      controller: controller,
      onChanged: onChanged,
      maxLines: maxLines,
      keyboardType: keyboardType,
      placeholder: hint,
      placeholderStyle:
          TextStyle(color: tokens.foregroundFaint),
      style: TextStyle(color: tokens.foreground),
      decoration: BoxDecoration(
        color: tokens.panelRaised,
        borderRadius: BorderRadius.circular(tokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  @override
  Widget buildCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.panelRaised,
        borderRadius: BorderRadius.circular(tokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: child,
    );
  }

  @override
  Widget buildStatusPill({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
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
    // CupertinoTheme is the subtree theming layer — no second app root. Seeds the
    // theme from the Valoric accent so native controls inherit the brand.
    return CupertinoTheme(
      data: CupertinoThemeData(
        brightness: tokens.brightness,
        primaryColor: tokens.accent,
        textTheme: CupertinoTextThemeData(
          primaryColor: tokens.accent,
        ),
      ),
      child: child,
    );
  }
}
