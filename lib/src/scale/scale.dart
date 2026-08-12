// The style algebra's read-surface and its gate-1 refusal rendering. Every
// style word the wire carries is a member of a closed enum; readX refuses any
// word that is not, by name, with the valid choices named. This is the kernel's
// "invalid software is unrepresentable" gate for style: a document that spells
// a scale word wrong does not silently degrade — it is refused at parse time
// with the valid choices named. The emission-side algebra (token tables, cssOf,
// composition) lives in the Flutter target, not here.
//
// Wire vocabulary is the Dart design system's own: family-prefixed tones to
// avoid collision (ink-subtle vs paper-soft vs blue-soft) and bare role words.
// It is intentionally not a byte-for-byte match for the Haxe palette's
// vocabulary — the two are different design systems, and faking a match would
// make the closed-set member check a lie.
import 'style.dart';

class Scale {
  // -- Paint -----------------------------------------------------------------
  // Roles are bare words; tones are "<family>-<value>" so the tone ramps
  // (which share value words like "soft") never collide.

  static String paintName(Paint p) => switch (p) {
        PRole(r: final r) => roleName(r),
        PInk(t: final t) => 'ink-${inkVal(t)}',
        PPaper(t: final t) => 'paper-${paperVal(t)}',
        PBlue(t: final t) => 'blue-${blueVal(t)}',
        PAmber(t: final t) => 'amber-${amberVal(t)}',
        PGreen(t: final t) => 'green-${greenVal(t)}',
        PRed(t: final t) => 'red-${redVal(t)}',
      };

  static String roleName(ColorRole r) => switch (r) {
        ColorRole.crFg => 'fg',
        ColorRole.crBg => 'bg',
        ColorRole.crBorder => 'border',
        ColorRole.crAccent => 'accent',
        ColorRole.crInk => 'ink',
        ColorRole.crPaper => 'paper',
        ColorRole.crShadow => 'shadow',
        ColorRole.crTint => 'tint',
        ColorRole.crMark => 'mark',
        ColorRole.crLine => 'line',
      };

  static String inkVal(InkTone t) => switch (t) {
        InkTone.inkSubtle => 'subtle',
        InkTone.inkSoft => 'soft',
        InkTone.inkMid => 'mid',
        InkTone.inkBold => 'bold',
        InkTone.inkHeavy => 'heavy',
      };

  static String paperVal(PaperTone t) => switch (t) {
        PaperTone.paperSoft => 'soft',
        PaperTone.paperMid => 'mid',
        PaperTone.paperDeep => 'deep',
      };

  static String blueVal(BlueTone t) => switch (t) {
        BlueTone.blueSoft => 'soft',
        BlueTone.blueMid => 'mid',
        BlueTone.blueDeep => 'deep',
      };

  static String amberVal(AmberTone t) => switch (t) {
        AmberTone.amberSoft => 'soft',
        AmberTone.amberMid => 'mid',
        AmberTone.amberDeep => 'deep',
      };

  static String greenVal(GreenTone t) => switch (t) {
        GreenTone.greenSoft => 'soft',
        GreenTone.greenMid => 'mid',
        GreenTone.greenDeep => 'deep',
      };

  static String redVal(RedTone t) => switch (t) {
        RedTone.redSoft => 'soft',
        RedTone.redMid => 'mid',
        RedTone.redDeep => 'deep',
      };

  /// All valid paint wire words, roles first then the tone ramps. Used by the
  /// refusal message to name the whole closed set.
  static List<String> get paints => [
        for (final r in ColorRole.values) roleName(r),
        for (final t in InkTone.values) 'ink-${inkVal(t)}',
        for (final t in PaperTone.values) 'paper-${paperVal(t)}',
        for (final t in BlueTone.values) 'blue-${blueVal(t)}',
        for (final t in AmberTone.values) 'amber-${amberVal(t)}',
        for (final t in GreenTone.values) 'green-${greenVal(t)}',
        for (final t in RedTone.values) 'red-${redVal(t)}',
      ];

  /// Parse one paint word, or refuse with the full valid set named.
  static Paint readPaint(String s, String path) {
    for (final r in ColorRole.values) {
      if (roleName(r) == s) return PRole(r);
    }
    final ink = _tone(s, 'ink', InkTone.values, inkVal);
    if (ink != null) return PInk(ink);
    final paper = _tone(s, 'paper', PaperTone.values, paperVal);
    if (paper != null) return PPaper(paper);
    final blue = _tone(s, 'blue', BlueTone.values, blueVal);
    if (blue != null) return PBlue(blue);
    final amber = _tone(s, 'amber', AmberTone.values, amberVal);
    if (amber != null) return PAmber(amber);
    final green = _tone(s, 'green', GreenTone.values, greenVal);
    if (green != null) return PGreen(green);
    final red = _tone(s, 'red', RedTone.values, redVal);
    if (red != null) return PRed(red);
    throw ScaleError(path, badPaint(s));
  }

  static T? _tone<T>(
      String s, String family, List<T> values, String Function(T) value) {
    final prefix = '$family-';
    if (!s.startsWith(prefix)) return null;
    final v = s.substring(prefix.length);
    for (final t in values) {
      if (value(t) == v) return t;
    }
    return null;
  }

  static String badPaint(String s) =>
      'paint "$s" is not one of: ${paints.join(", ")}';

  // -- Step -------------------------------------------------------------------

  static String stepName(TypeStep t) => switch (t) {
        TypeStep.TsM2 => 'm2',
        TypeStep.TsM1 => 'm1',
        TypeStep.Ts0 => '0',
        TypeStep.Ts1 => '1',
        TypeStep.Ts2 => '2',
        TypeStep.Ts3 => '3',
        TypeStep.Ts4 => '4',
        TypeStep.Ts5 => '5',
        TypeStep.Ts6 => '6',
        TypeStep.Ts7 => '7',
        TypeStep.TsMono => 'mono',
      };

  static final Map<String, TypeStep> _stepByName = {
    for (final t in TypeStep.values) stepName(t): t,
  };

  static TypeStep readStep(String s, String path) {
    final t = _stepByName[s];
    if (t != null) return t;
    throw ScaleError(path, badStep(s));
  }

  static String badStep(String s) =>
      'step "$s" is not one of: ${TypeStep.values.map(stepName).join(", ")}';

  // -- Radius -----------------------------------------------------------------

  static String radiusName(Radius r) => switch (r) {
        Radius.RaS => 's',
        Radius.RaM => 'm',
        Radius.RaL => 'l',
        Radius.RaFull => 'full',
      };

  static final Map<String, Radius> _radiusByName = {
    for (final r in Radius.values) radiusName(r): r,
  };

  static Radius readRadius(String s, String path) {
    final r = _radiusByName[s];
    if (r != null) return r;
    throw ScaleError(path, badRadius(s));
  }

  static String badRadius(String s) =>
      'radius "$s" is not one of: ${Radius.values.map(radiusName).join(", ")}';

  // -- Motion -----------------------------------------------------------------

  static String motionName(Motion m) => switch (m) {
        Motion.MoFast => 'fast',
        Motion.MoBase => 'base',
        Motion.MoSlow => 'slow',
      };

  static final Map<String, Motion> _motionByName = {
    for (final m in Motion.values) motionName(m): m,
  };

  static Motion readMotion(String s, String path) {
    final m = _motionByName[s];
    if (m != null) return m;
    throw ScaleError(path, badMotion(s));
  }

  static String badMotion(String s) =>
      'motion "$s" is not one of: ${Motion.values.map(motionName).join(", ")}';

  // -- Stroke -----------------------------------------------------------------

  static String strokeName(Stroke s) => switch (s) {
        Stroke.SkHair => 'hair',
        Stroke.SkThin => 'thin',
        Stroke.SkThick => 'thick',
      };

  static final Map<String, Stroke> _strokeByName = {
    for (final s in Stroke.values) strokeName(s): s,
  };

  static Stroke readStroke(String s, String path) {
    final st = _strokeByName[s];
    if (st != null) return st;
    throw ScaleError(path, badStroke(s));
  }

  static String badStroke(String s) =>
      'stroke "$s" is not one of: ${Stroke.values.map(strokeName).join(", ")}';

  // -- Elevation --------------------------------------------------------------

  static String elevName(Elev e) => switch (e) {
        Elev.ElSoft => 'soft',
        Elev.ElMid => 'mid',
        Elev.ElDeep => 'deep',
        Elev.ElHard => 'hard',
      };

  static final Map<String, Elev> _elevByName = {
    for (final e in Elev.values) elevName(e): e,
  };

  static Elev readElev(String s, String path) {
    final e = _elevByName[s];
    if (e != null) return e;
    throw ScaleError(path, badElev(s));
  }

  static String badElev(String s) =>
      'elevation "$s" is not one of: ${Elev.values.map(elevName).join(", ")}';

  // -- Measure ----------------------------------------------------------------

  static String measureName(Measure m) => switch (m) {
        Measure.MsTight => 'tight',
        Measure.MsSnug => 'snug',
        Measure.MsComfy => 'comfy',
        Measure.MsOpen => 'open',
        Measure.MsWide => 'wide',
      };

  static final Map<String, Measure> _measureByName = {
    for (final m in Measure.values) measureName(m): m,
  };

  static Measure readMeasure(String s, String path) {
    final m = _measureByName[s];
    if (m != null) return m;
    throw ScaleError(path, badMeasure(s));
  }

  static String badMeasure(String s) =>
      'measure "$s" is not one of: ${Measure.values.map(measureName).join(", ")}';

  // -- Align ------------------------------------------------------------------

  static String alignName(Align a) => switch (a) {
        Align.AlStart => 'start',
        Align.AlCenter => 'center',
        Align.AlEnd => 'end',
        Align.AlStretch => 'stretch',
      };

  static final Map<String, Align> _alignByName = {
    for (final a in Align.values) alignName(a): a,
  };

  static Align readAlign(String s, String path) {
    final a = _alignByName[s];
    if (a != null) return a;
    throw ScaleError(path, badAlign(s));
  }

  static String badAlign(String s) =>
      'align "$s" is not one of: ${Align.values.map(alignName).join(", ")}';

  // -- Family -----------------------------------------------------------------

  static String familyName(Family f) => switch (f) {
        Family.FmSans => 'sans',
        Family.FmSerif => 'serif',
        Family.FmMono => 'mono',
      };

  static final Map<String, Family> _familyByName = {
    for (final f in Family.values) familyName(f): f,
  };

  static Family readFamily(String s, String path) {
    final f = _familyByName[s];
    if (f != null) return f;
    throw ScaleError(path, badFamily(s));
  }

  static String badFamily(String s) =>
      'family "$s" is not one of: ${Family.values.map(familyName).join(", ")}';

  // -- Weight -----------------------------------------------------------------

  static String weightName(Weight w) => switch (w) {
        Weight.WtThin => 'thin',
        Weight.WtLight => 'light',
        Weight.WtRegular => 'regular',
        Weight.WtMedium => 'medium',
        Weight.WtBold => 'bold',
        Weight.WtHeavy => 'heavy',
      };

  static final Map<String, Weight> _weightByName = {
    for (final w in Weight.values) weightName(w): w,
  };

  static Weight readWeight(String s, String path) {
    final w = _weightByName[s];
    if (w != null) return w;
    throw ScaleError(path, badWeight(s));
  }

  static String badWeight(String s) =>
      'weight "$s" is not one of: ${Weight.values.map(weightName).join(", ")}';

  // -- Track ------------------------------------------------------------------

  static String trackName(Track t) => switch (t) {
        Track.TrTight => 'tight',
        Track.TrSnug => 'snug',
        Track.TrNormal => 'normal',
        Track.TrLoose => 'loose',
      };

  static final Map<String, Track> _trackByName = {
    for (final t in Track.values) trackName(t): t,
  };

  static Track readTrack(String s, String path) {
    final t = _trackByName[s];
    if (t != null) return t;
    throw ScaleError(path, badTrack(s));
  }

  static String badTrack(String s) =>
      'track "$s" is not one of: ${Track.values.map(trackName).join(", ")}';

  // -- "number where a word belongs" refusals -------------------------------
  // A number supplied where a closed word belongs is refused with its two
  // nearest tokens by absolute distance (ties toward the smaller), printed in
  // ascending value order — never coerced, never rounded, never defaulted.

  static const _radiusPx = [2, 4, 6, 999]; // radii order: s,m,l,full
  static const _motionMs = [80, 150, 240]; // motions order: fast,base,slow
  // Dart TypeStep ladder order: M2,M1,0,1,2,3,4,5,6,7,mono.
  static const _stepSize = [9, 11, 13, 12, 14, 18, 24, 32, 48, 72, 12];
  static const _stepLine = [12, 16, 20, 16, 20, 24, 32, 40, 56, 76, 20];

  static String offRadius(int n) =>
      '$n is not a radius; nearest: ${_nearRadius(n)}';

  static String offMotion(int n) =>
      '$n is not a motion; nearest: ${_nearMotion(n)}';

  static String offStep(int n) => '$n is not a type step; nearest: ${_nearStep(n)}';

  static String _nearRadius(int n) {
    final names = Radius.values.map(radiusName).toList();
    return _near(_radiusPx, names, (e) => e, n);
  }

  static String _nearMotion(int n) {
    final names = Motion.values.map(motionName).toList();
    return _near(_motionMs, names, (e) => e, n);
  }

  static String _nearStep(int n) {
    final names = TypeStep.values.map(stepName).toList();
    final rows = <_NearEntry>[];
    for (var i = 0; i < names.length; i++) {
      rows.add(_NearEntry(names[i], _stepSize[i], '(size ${_stepSize[i]}/line ${_stepLine[i]})'));
    }
    return _nearStepLike(rows, n);
  }

  static String _near(List<int> values, List<String> names, String Function(String) fmt, int n) {
    final rows = <_NearEntry>[];
    for (var i = 0; i < values.length; i++) {
      rows.add(_NearEntry(names[i], values[i], '(${values[i]})'));
    }
    return _nearest(rows, n);
  }

  static String _nearStepLike(List<_NearEntry> rows, int n) => _nearest(rows, n);

  static String _nearest(List<_NearEntry> rows, int n) {
    final scored = rows
        .map((e) => (e, (e.v - n).abs()))
        .toList()
      ..sort((a, b) {
        if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
        return a.$1.v.compareTo(b.$1.v);
      });
    final two = [scored[0].$1, scored[1].$1]
      ..sort((a, b) => a.v.compareTo(b.v));
    return two.map((e) => '${e.name}${e.suffix}').join(', ');
  }
}

class _NearEntry {
  final String name;
  final int v;
  final String suffix;
  const _NearEntry(this.name, this.v, this.suffix);
}

/// A refusal located in document order, naming the invalid scale word and the
/// closed set it failed to join. The parser throws these at gate 1 so a misspelt
/// style word never silently becomes "close enough".
class ScaleError implements Exception {
  final String path;
  final String msg;
  const ScaleError(this.path, this.msg);
  @override
  String toString() => 'at $path: $msg';
}
