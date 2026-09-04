// Style-token readback — the inspector's teaching surface.
//
// Walks the parsed App node tree and reports the distinct, non-default style
// tokens it actually uses, grouped by category. This is derived from the parsed
// tree (the source of truth the kernel already validated), never by re-parsing
// the raw JSON, so it can only ever report tokens that passed both gates.
//
// Token names come from the Scale algebra (scale.dart), so the readback can never
// drift from the wire vocabulary the parser accepts.

import '../ir/ir.dart';
import '../scale/scale.dart';
import '../scale/style.dart';

/// The distinct non-default style tokens used by a document, grouped by category.
/// Each category maps to the ordered, human-readable token names actually present
/// (e.g. {'paint': ['blue-mid', 'ink-bold']}). Categories with no tokens are
/// omitted, so an all-default document yields an empty [StyleReadback].
class StyleReadback {
  /// category -> ordered token labels.
  final Map<String, List<String>> tokens;

  const StyleReadback(this.tokens);

  bool get isEmpty => tokens.isEmpty;
}

StyleReadback collectStyleTokens(App app) {
  final paints = <String>{};
  final radii = <String>{};
  final weights = <String>{};
  final tracks = <String>{};
  final steps = <String>{};
  final families = <String>{};
  final shadows = <String>{};
  final strokes = <String>{};

  void visitStyle(Style s) {
    final bg = s.bg;
    if (bg != null) paints.add(Scale.paintName(bg));
    final fg = s.fg;
    if (fg != null) paints.add(Scale.paintName(fg));
    final radius = s.radius;
    if (radius != null) radii.add(Scale.radiusName(radius));
    final weight = s.weight;
    if (weight != null) weights.add(Scale.weightName(weight));
    final track = s.track;
    if (track != null) tracks.add(Scale.trackName(track));
    final step = s.step;
    if (step != null) steps.add(Scale.stepName(step));
    final family = s.family;
    if (family != null) families.add(Scale.familyName(family));
    final shadow = s.shadow;
    if (shadow != null) shadows.add(Scale.elevName(shadow));
    final border = s.border;
    if (border != null) strokes.add(Scale.strokeName(border));
  }

  void visitKind(NodeKind kind) {
    final kids = switch (kind) {
      NStack(kids: final k) => k,
      NEach(kids: final k) => k,
      NGrid(kids: final k) => k,
      NScreen(kids: final k) => k,
      NIf(kids: final k) => k,
      NText() || NButton() || NInput() || NImg() || NPath() => const <ChildEntry>[],
    };
    for (final child in kids) {
      visitStyle(child.style);
      visitKind(child.k);
    }
  }

  visitStyle(app.root.style);
  visitKind(app.root.k);

  final tokens = <String, List<String>>{};
  if (paints.isNotEmpty) tokens['paint'] = paints.toList()..sort();
  if (radii.isNotEmpty) tokens['radius'] = radii.toList()..sort();
  if (weights.isNotEmpty) tokens['weight'] = weights.toList()..sort();
  if (tracks.isNotEmpty) tokens['track'] = tracks.toList()..sort();
  if (steps.isNotEmpty) tokens['step'] = steps.toList()..sort();
  if (families.isNotEmpty) tokens['family'] = families.toList()..sort();
  if (shadows.isNotEmpty) tokens['shadow'] = shadows.toList()..sort();
  if (strokes.isNotEmpty) tokens['border'] = strokes.toList()..sort();
  return StyleReadback(tokens);
}
