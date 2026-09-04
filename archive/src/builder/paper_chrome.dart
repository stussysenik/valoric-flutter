// Paper chrome — the origami "paper panel" vocabulary shared across the
// surface. Three primitives:
//   • CornerFold  – the top-right folded triangle (origami signature)
//   • PaperPanel   – white card + soft shadow + optional fold + unfold entrance
//   • Unfold       – scale-in-from-top entrance (the "paper unfolds" moment)
//
// They read BuilderTheme for tokens so they track the active brightness.

import 'dart:async';

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// The origami corner fold — a small triangle tucked into the top-right corner
/// of a paper panel. Pure decoration, drawn with CustomPaint so it scales
/// crisply and needs no asset. Sits above content (z-order via Stack).
class CornerFold extends StatelessWidget {
  final double size;
  const CornerFold({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      right: 0,
      child: IgnorePointer(
        child: CustomPaint(
          size: Size.square(size),
          painter: _CornerFoldPainter(
            color: BuilderTheme.borderOf(context),
          ),
        ),
      ),
    );
  }
}

class _CornerFoldPainter extends CustomPainter {
  final Color color;
  _CornerFoldPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.05);
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, paint);

    // The crease line — a soft diagonal separating the fold.
    final crease = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), crease);
  }

  @override
  bool shouldRepaint(covariant _CornerFoldPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// A paper panel: a white (or dark-surface) card with the soft shadow stack and
/// an optional corner fold. The bread-and-butter surface — every content panel,
/// the login card, the preview stage. Rounded, bordered, optionally animated
/// in with an unfold entrance.
class PaperPanel extends StatelessWidget {
  final Widget child;
  final bool showFold;
  final EdgeInsets padding;
  final double radius;
  final bool unfold;

  const PaperPanel({
    super.key,
    required this.child,
    this.showFold = true,
    this.padding = const EdgeInsets.all(24),
    this.radius = 8,
    this.unfold = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = BuilderTheme.isDarkOf(context);
    final bg = isDark ? BuilderTheme.panelBgOf(context) : Colors.white;
    final border = BuilderTheme.borderOf(context);

    final card = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.06),
            blurRadius: isDark ? 28 : 18,
            spreadRadius: isDark ? 2 : -4,
            offset: Offset(0, isDark ? 10 : 6),
          ),
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            if (showFold) CornerFold(size: 28),
          ],
        ),
      ),
    );

    return unfold ? Unfold(child: card) : card;
  }
}

/// The "paper unfolds" entrance — scales in from slightly above with a faint
/// simulated perspective tilt (top origin), easing out back. Mirrors fulala's
/// paper-unfold keyframe. Cancellable, test-safe (timer is cancelled on
/// dispose so the test framework's invariants never trip).
class Unfold extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  const Unfold({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 500),
    this.delay = Duration.zero,
  });

  @override
  State<Unfold> createState() => _UnfoldState();
}

class _UnfoldState extends State<Unfold> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
    );
    final opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
    );
    final lift = Tween<Offset>(
      begin: const Offset(0, -0.02),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));

    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: opacity.value,
        child: Transform.translate(
          offset: Offset(0, lift.value.dy * 40),
          child: Transform.scale(scale: scale.value, child: child),
        ),
      ),
      child: widget.child,
    );
  }
}