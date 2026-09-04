// Carbon design system — IBM Carbon, the enterprise-neutral language. This is the
// "as neutral as possible, almost native" mode: flat white/gray surfaces, zero
// border radius, 1px hairline borders, the Carbon blue accent (#0F62FE), and the
// structured type scale. It is rendered with plain Material — no third-party UI
// library — so it is the most dependency-free, platform-native surface of the four
// modes and ships the Carbon look on every runtime without extra weight.
//
// The whole point of the [BuilderDesignSystem] seam: adding a fourth philosophy is
// a single new file + one enum case. The tokens, the toggle, the scope, and every
// other mode are untouched — expandability is proven by how little this touches.

import 'package:flutter/material.dart';

import 'design_system.dart';

class CarbonDesignSystem extends BuilderDesignSystem {
  const CarbonDesignSystem(super.tokens);

  // Carbon's interaction blue, layered over the shared Valoric accent so the brand
  // stays constant while the *language* goes full enterprise-neutral.
  static const _carbonBlue = Color(0xFF0F62FE);

  @override
  Widget buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _carbonBlue,
          disabledBackgroundColor: _carbonBlue.withValues(alpha: 0.4),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.16,
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }

  @override
  Widget buildSecondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _carbonBlue,
          side: const BorderSide(color: _carbonBlue, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.16,
          ),
        ),
        child: Text(label),
      ),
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
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(color: tokens.foreground, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: tokens.foregroundFaint, fontSize: 14),
          filled: true,
          fillColor: tokens.panelRaised,
          border: const OutlineInputBorder(borderSide: BorderSide.none),
          enabledBorder: const OutlineInputBorder(borderSide: BorderSide.none),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: _carbonBlue, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          isDense: true,
        ),
      ),
    );
  }

  @override
  Widget buildCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.panelRaised,
        border: Border.all(color: tokens.border, width: 1),
      ),
      child: child,
    );
  }

  @override
  Widget buildStatusPill({required String label, required Color color}) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.16,
        ),
      ),
    );
  }

  @override
  Widget buildHeading(String text) => Text(
        text,
        style: TextStyle(
          color: tokens.foreground,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.25,
          letterSpacing: 0,
        ),
      );

  @override
  Widget buildBody(String text) => Text(
        text,
        style: TextStyle(
          color: tokens.foregroundMuted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.43,
          letterSpacing: 0.16,
        ),
      );

  @override
  Widget buildFaint(String text) => Text(
        text,
        style: TextStyle(
          color: tokens.foregroundFaint,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.33,
          letterSpacing: 0.32,
        ),
      );

  @override
  Widget buildRoot({required Widget child}) {
    // Carbon needs no subtree theming layer — every widget above is plain Material
    // already styled from the shared tokens. No extra scope, no extra dependency.
    return child;
  }
}
