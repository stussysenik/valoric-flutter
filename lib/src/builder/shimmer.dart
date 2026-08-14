// Shimmer skeletons — the honest "something is coming" surface. A [Shimmer]
// sweeps a diagonal highlight band across monochrome placeholder shapes; the
// band is drawn with [BlendMode.srcATop] so it only shows where the shapes paint
// opaque pixels. Use it in place of a bare spinner: it previews the *shape* of
// the content about to arrive, so the wait feels shorter and the app never lies
// about its state.

import 'package:flutter/material.dart';

/// A diagonal shimmer highlight sweeping across [child]. The moving band of
/// [highlightColor] is composited with [BlendMode.srcATop], so it appears only
/// where [child] paints opaque pixels — paint [child] in any opaque monochrome
/// and the shader tints it to [baseColor] with a travelling band of
/// [highlightColor].
class Shimmer extends StatefulWidget {
  final Widget child;
  final Color baseColor;
  final Color highlightColor;
  final Duration period;

  const Shimmer({
    super.key,
    required this.child,
    required this.baseColor,
    required this.highlightColor,
    this.period = const Duration(milliseconds: 1200),
  });

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period)..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(-1.0 + _c.value * 2, 0.0),
          end: Alignment(0.0 + _c.value * 2, 0.0),
          colors: <Color>[
            widget.baseColor,
            widget.baseColor,
            widget.highlightColor,
            widget.baseColor,
            widget.baseColor,
          ],
          stops: const <double>[0.0, 0.4, 0.5, 0.6, 1.0],
        ).createShader(bounds),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// A single rounded-rectangle placeholder block — the building block of a
/// skeleton. Paint it in any opaque colour; a wrapping [Shimmer] tints it.
class ShimmerBlock extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final Color color;

  const ShimmerBlock({
    super.key,
    required this.width,
    required this.height,
    required this.color,
    this.radius = 4,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}
