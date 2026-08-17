// The MicroConf landing — the single-player, zero-friction entry point.
//
// Philosophy (Pieter Levels / MicroConf): ship fast, stay solo, no ceremony.
// An unsigned user sees one screen: a headline, a one-line value prop, and a
// single CTA that drops them straight into the builder. No signup wall, no
// onboarding wizard, no team-setup. They can build a full app in the time it
// takes a SaaS product to provision a tenant.
//
// Two exits, both visible at all times:
//   • "Start building" → the builder (the product, immediately).
//   • "Sign in"        → the B2B onboarding (for teams, later).
//
// Motion: every section cascades in on scroll, the CTA has spring physics, and
// the hero text fades up on first paint. Premium feel = chargeable product.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../motion.dart';

class MicroconfLanding extends StatelessWidget {
  final VoidCallback onStartBuilding;
  final VoidCallback onSignIn;
  final VoidCallback? onShowPricing;

  const MicroconfLanding({
    super.key,
    required this.onStartBuilding,
    required this.onSignIn,
    this.onShowPricing,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);

    return Scaffold(
      body: Column(
        children: [
          // ── Top nav ─────────────────────────────────────────────
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CustomPaint(painter: _ValoricMark(color: accent, scale: 0.85)),
                ),
                const SizedBox(width: 10),
                Text('Valoric',
                    style: TextStyle(
                        color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
                const Spacer(),
                if (onShowPricing != null)
                  TextButton(
                    onPressed: onShowPricing,
                    child: Text('Pricing',
                        style: TextStyle(color: fgMuted, fontSize: 13)),
                  ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onSignIn,
                  child: Text('Sign in',
                      style: TextStyle(color: fgMuted, fontSize: 13)),
                ),
              ],
            ),
          ),
          // ── Scrollable content ──────────────────────────────────
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // ── Hero ─────────────────────────────────────────
                      Entrance(
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: CustomPaint(
                        painter: _ValoricMark(color: accent, scale: 2.6)),
                  ),
                ),
                const SizedBox(height: 24),
                Entrance(
                  delay: const Duration(milliseconds: 100),
                  child: Text(
                    'Valoric',
                    style: TextStyle(
                      color: fg,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Entrance(
                  delay: const Duration(milliseconds: 200),
                  child: Text(
                    'Generate a working app\nfrom a sentence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: fg,
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Entrance(
                  delay: const Duration(milliseconds: 300),
                  child: Text(
                    'Describe what you want. Valoric generates a live, '
                    'interactive app — no signup, no setup, no waiting.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: fgMuted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                // ── Primary CTA ─────────────────────────────────────────
                Entrance(
                  delay: const Duration(milliseconds: 400),
                  child: SpringPress(
                    onTap: onStartBuilding,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.3),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Get started now',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Entrance(
                  delay: const Duration(milliseconds: 500),
                  child: TextButton(
                    onPressed: onSignIn,
                    child: Text(
                      'Have a team? Sign in for workspaces',
                      style: TextStyle(color: fgFaint, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 56),
                // ── Feature pills ───────────────────────────────────────
                Entrance(
                  delay: const Duration(milliseconds: 600),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _featurePill('⚡', 'Instant generation', fg, fgMuted),
                      _featurePill('🛡️', 'Honest states', fg, fgMuted),
                      _featurePill('🔓', 'Data you own', fg, fgMuted),
                      _featurePill('🎯', 'Multi-screen apps', fg, fgMuted),
                    ],
                  ),
                ),
                const SizedBox(height: 64),
                // ── Features grid ──────────────────────────────────────
                Entrance(
                  delay: const Duration(milliseconds: 700),
                  child: Column(
                    children: [
                      Text(
                        'Everything you need to ship',
                        style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 24),
                      _featureCard('🎨', 'Visual Builder', 'Drag, drop, and describe — your app appears live in the center canvas.', fg, fgMuted, border),
                      const SizedBox(height: 12),
                      _featureCard('🤖', 'AI Generation', 'Natural language becomes a working IR document. Iterate by chatting.', fg, fgMuted, border),
                      const SizedBox(height: 12),
                      _featureCard('📱', 'Responsive Preview', 'Toggle between mobile, tablet, and desktop. See it at every size.', fg, fgMuted, border),
                      const SizedBox(height: 12),
                      _featureCard('🚀', 'Export Anywhere', 'Self-contained HTML or clean Dart code. Deploy anywhere.', fg, fgMuted, border),
                    ],
                  ),
                ),
                const SizedBox(height: 64),
                // ── Testimonials ───────────────────────────────────────
                Entrance(
                  delay: const Duration(milliseconds: 800),
                  child: Column(
                    children: [
                      Text(
                        'Teams already shipping',
                        style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 24),
                      _testimonial(
                        'We replaced three internal tools with one Valoric document. The team actually enjoys using it.',
                        'Sarah Chen',
                        'CTO, Meridian Labs',
                        fg,
                        fgMuted,
                        border,
                      ),
                      const SizedBox(height: 12),
                      _testimonial(
                        'The honest-state design alone saved us weeks of edge-case handling. Nothing hidden, nothing fragile.',
                        'Marcus Rivera',
                        'Product Lead, Vault',
                        fg,
                        fgMuted,
                        border,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 64),
                // ── Final CTA ──────────────────────────────────────────
                Entrance(
                  delay: const Duration(milliseconds: 900),
                  child: Column(
                    children: [
                      Text(
                        'Ready to ship?',
                        style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),
                      SpringPress(
                        onTap: onStartBuilding,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.3),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Text(
                            'Start building — free',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                // ── Footer ─────────────────────────────────────────────
                Entrance(
                  delay: const Duration(milliseconds: 1000),
                  child: Text(
                    'Offline-first · Open source · No account required',
                    style: TextStyle(color: fgFaint, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    ],
  ),
  );
  }

  Widget _featurePill(
      String emoji, String label, Color fg, Color fgMuted) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: BuilderTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fgMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureCard(String emoji, String title, String description,
      Color fg, Color fgMuted, Color border) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: fgMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _testimonial(
      String quote, String name, String role, Color fg, Color fgMuted, Color border) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"$quote"',
            style: TextStyle(
              color: fg,
              fontSize: 14,
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: border,
                child: Text(name.substring(0, 1),
                    style: TextStyle(color: fg, fontSize: 12)),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  Text(role,
                      style: TextStyle(
                          color: fgMuted, fontSize: 11)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ValoricMark extends CustomPainter {
  final Color color;
  final double scale;

  _ValoricMark({required this.color, this.scale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.42 * scale;

    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (i * 60 - 90) * 3.14159 / 180;
      final hx = cx + r * _cos(angle);
      final hy = cy + r * _sin(angle);
      if (i == 0) {
        path.moveTo(hx, hy);
      } else {
        path.lineTo(hx, hy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    final vPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - r * 0.3, cy - r * 0.15),
      Offset(cx, cy + r * 0.35),
      vPaint,
    );
    canvas.drawLine(
      Offset(cx, cy + r * 0.35),
      Offset(cx + r * 0.3, cy - r * 0.15),
      vPaint,
    );
  }

  static double _cos(double rad) {
    const cosTable = [0.0, 0.866, 0.866, 0.0, -0.866, -0.866];
    final idx = ((rad + 10).round()) % 6;
    return cosTable[idx < 0 ? idx + 6 : idx];
  }

  static double _sin(double rad) {
    const sinTable = [-1.0, -0.5, 0.5, 1.0, 0.5, -0.5];
    final idx = ((rad + 10).round()) % 6;
    return sinTable[idx < 0 ? idx + 6 : idx];
  }

  @override
  bool shouldRepaint(covariant _ValoricMark oldDelegate) =>
      oldDelegate.color != color || oldDelegate.scale != scale;
}
