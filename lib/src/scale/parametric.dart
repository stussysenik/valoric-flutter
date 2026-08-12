// Parametric Spacing & Scale System for Valoric IR & Emitter.
//
// Allows dynamic, continuous and discrete parametric scaling over the closed
// algebra's layout tokens (gaps, padding, radii, font sizes).

import 'package:flutter/material.dart';

/// Holds global parametric design factors for real-time visual tuning.
class ParametricConfig {
  final double gapScale;
  final double paddingScale;
  final double radiusScale;
  final double textScale;

  const ParametricConfig({
    this.gapScale = 1.0,
    this.paddingScale = 1.0,
    this.radiusScale = 1.0,
    this.textScale = 1.0,
  });

  ParametricConfig copyWith({
    double? gapScale,
    double? paddingScale,
    double? radiusScale,
    double? textScale,
  }) {
    return ParametricConfig(
      gapScale: gapScale ?? this.gapScale,
      paddingScale: paddingScale ?? this.paddingScale,
      radiusScale: radiusScale ?? this.radiusScale,
      textScale: textScale ?? this.textScale,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ParametricConfig &&
      gapScale == other.gapScale &&
      paddingScale == other.paddingScale &&
      radiusScale == other.radiusScale &&
      textScale == other.textScale;

  @override
  int get hashCode => Object.hash(gapScale, paddingScale, radiusScale, textScale);
}

/// InheritedWidget providing [ParametricConfig] down the widget tree.
class ParametricScope extends InheritedWidget {
  final ParametricConfig config;
  final String? selectedNodeId;
  final void Function(String nodeId)? onSelectNode;

  const ParametricScope({
    super.key,
    required this.config,
    this.selectedNodeId,
    this.onSelectNode,
    required super.child,
  });

  static ParametricScope? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ParametricScope>();
  }

  static ParametricConfig configOf(BuildContext context) {
    return of(context)?.config ?? const ParametricConfig();
  }

  @override
  bool updateShouldNotify(ParametricScope oldWidget) {
    return config != oldWidget.config ||
        selectedNodeId != oldWidget.selectedNodeId ||
        onSelectNode != oldWidget.onSelectNode;
  }
}
