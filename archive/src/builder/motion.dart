// Motion system — the animation vocabulary for Valoric.
//
// Provides entrance animations (fade-in-up, scale-in, staggered list reveals)
// and interactive motion (spring-like presses, hover lifts) that give the
// product its premium, "chargeable" feel. Inspired by motion.dev and GSAP:
// purposeful motion that guides attention and rewards interaction.
//
// Every animation here is:
//  • Brief (150–450ms) — motion that lingers is motion that annoys.
//  • Eased (easeOutCubic, easeOutBack) — natural deceleration, never linear.
//  • Staggered — list items cascade, not march in lockstep.
//
// Every delayed animation uses a cancellable [Timer] so widget disposal never
// leaves a pending timer (which would trip the test framework's invariants).

import 'dart:async';

import 'package:flutter/material.dart';

/// Easing curves that feel natural.
const _entranceCurve = Curves.easeOutCubic;
const _revealCurve = Curves.easeOutBack;

/// A single child entrance animation: fades in while translating up from
/// [offsetY]. The bread-and-butter of "polished" — every card, row, and
/// section uses this on first paint.
class Entrance extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;
  final Curve curve;

  const Entrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 350),
    this.offsetY = 16,
    this.curve = _entranceCurve,
  });

  /// A staggered entrance for list items — each child's delay is
  /// [staggerDelay] * its index, so items cascade into place.
  static List<Widget> staggered({
    required List<Widget> children,
    Duration staggerDelay = const Duration(milliseconds: 50),
    Duration duration = const Duration(milliseconds: 350),
    double offsetY = 12,
  }) {
    return [
      for (var i = 0; i < children.length; i++)
        Entrance(
          delay: staggerDelay * i,
          duration: duration,
          offsetY: offsetY,
          child: children[i],
        ),
    ];
  }

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _c, curve: widget.curve),
    );
    _offset = Tween<Offset>(
      begin: Offset(0, widget.offsetY / 100),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _c, curve: widget.curve),
    );
    final delay = widget.delay;
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(delay, () {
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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: _offset.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// A scale-in reveal: the element grows from [beginScale] to 1.0 while fading
/// in. Used for the "pop" moment when a generated app first appears on canvas.
class ScaleIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double beginScale;
  final Curve curve;

  const ScaleIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 400),
    this.beginScale = 0.92,
    this.curve = _revealCurve,
  });

  @override
  State<ScaleIn> createState() => _ScaleInState();
}

class _ScaleInState extends State<ScaleIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _scale = Tween<double>(begin: widget.beginScale, end: 1.0).animate(
      CurvedAnimation(parent: _c, curve: widget.curve),
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
          parent: _c, curve: const Interval(0, 0.5, curve: Curves.easeOut)),
    );
    final delay = widget.delay;
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(delay, () {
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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.scale(scale: _scale.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// A pressable wrapper that adds a spring-like scale-down on tap and scale-up
/// on release — the "button physics" that makes every interaction feel tactile.
class SpringPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final Duration duration;

  const SpringPress({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.96,
    this.duration = const Duration(milliseconds: 120),
  });

  @override
  State<SpringPress> createState() => _SpringPressState();
}

class _SpringPressState extends State<SpringPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: widget.duration,
      upperBound: 1.0,
      lowerBound: widget.pressedScale,
    )..value = 1.0;
    _scale = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _c.reverse(),
      onTapUp: (_) {
        _c.forward();
        widget.onTap?.call();
      },
      onTapCancel: () => _c.forward(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// A horizontal slide-in entrance: slides from [beginX] to 0 while fading in.
/// Used for side panels and the chat rail appearing on first paint.
class SlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double beginX;
  final Curve curve;

  const SlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 350),
    this.beginX = 20,
    this.curve = _entranceCurve,
  });

  @override
  State<SlideIn> createState() => _SlideInState();
}

class _SlideInState extends State<SlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _c, curve: widget.curve),
    );
    _offset = Tween<Offset>(
      begin: Offset(widget.beginX / 100, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _c, curve: widget.curve),
    );
    final delay = widget.delay;
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(delay, () {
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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: _offset.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// A count-up number animation — animates from 0 to [end] over [duration].
/// Used for KPI counters and stats that tick up on entrance.
class CountUp extends StatefulWidget {
  final num end;
  final Duration duration;
  final TextStyle? style;
  final String? prefix;
  final String? suffix;

  const CountUp({
    super.key,
    required this.end,
    this.duration = const Duration(milliseconds: 800),
    this.style,
    this.prefix,
    this.suffix,
  });

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _value;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _value = Tween<double>(begin: 0, end: widget.end.toDouble()).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
    );
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _value,
      builder: (context, _) {
        final v = _value.value;
        final text = widget.end is int
            ? '${widget.prefix ?? ''}${v.round()}${widget.suffix ?? ''}'
            : '${widget.prefix ?? ''}${v.toStringAsFixed(1)}${widget.suffix ?? ''}';
        return Text(text, style: widget.style);
      },
    );
  }
}

/// A shimmer-highlight sweep — a single diagonal band of light sweeps across
/// [child] once. Used for loading states and attention-drawing accents.
class ShimmerSweep extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;

  const ShimmerSweep({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1200),
    this.delay = const Duration(milliseconds: 300),
  });

  @override
  State<ShimmerSweep> createState() => _ShimmerSweepState();
}

class _ShimmerSweepState extends State<ShimmerSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    final delay = widget.delay;
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(delay, () {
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
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        return ShaderMask(
          shaderCallback: (bounds) {
            final width = bounds.width;
            final start = width * (t * 1.5 - 0.25);
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                0.0,
                (start / width).clamp(0.0, 1.0),
                ((start + width * 0.3) / width).clamp(0.0, 1.0),
                1.0,
              ],
              colors: const [
                Colors.transparent,
                Colors.transparent,
                Color(0x33FFFFFF),
                Colors.transparent,
              ],
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcATop,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// A hover micro-interaction: the child scales up slightly on hover and the
/// cursor becomes a pointer. The "button lift" that makes every interactive
/// element feel responsive. Only active on platforms with a mouse.
class HoverLift extends StatefulWidget {
  final Widget child;
  final double scale;
  final Duration duration;

  const HoverLift({
    super.key,
    required this.child,
    this.scale = 1.03,
    this.duration = const Duration(milliseconds: 150),
  });

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: widget.duration,
      upperBound: 1.0,
      lowerBound: 0.0,
    )..value = 0.0;
    _scale = Tween<double>(begin: 1.0, end: widget.scale).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _c.forward(),
      onExit: (_) => _c.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: _scale.value,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}


/// A pulsing glow effect — the child scales and glows rhythmically, drawing
/// the eye without demanding attention. Used for CTAs, notification badges,
/// and "live" indicators. The pulse is subtle (0.95–1.05 scale) and continuous,
/// creating a sense of aliveness.
class PulseGlow extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double minScale;
  final double maxScale;
  final Color? glowColor;

  const PulseGlow({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1800),
    this.minScale = 0.95,
    this.maxScale = 1.05,
    this.glowColor,
  });

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.duration);
    _scale = Tween<double>(begin: widget.minScale, end: widget.maxScale)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
    _glow = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
    _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return Transform.scale(
          scale: _scale.value,
          child: Container(
            decoration: BoxDecoration(
              boxShadow: widget.glowColor != null
                  ? [
                      BoxShadow(
                        color: widget.glowColor!
                            .withValues(alpha: _glow.value * 0.4),
                        blurRadius: 16 * _glow.value,
                        spreadRadius: 2 * _glow.value,
                      ),
                    ]
                  : null,
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
