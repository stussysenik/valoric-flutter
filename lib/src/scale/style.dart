// ignore_for_file: constant_identifier_names
// Style data surface — the struct the IR carries on every node and child, plus
// the small enums its fields name. The style ALGEBRA (token tables, composition,
// cssOf, refusal rendering) lives in scale.dart; this file is the reading/writing
// surface so the IR and the parser have a seat for it. Faithful port of the
// Option<…> fields in kernel/scale/Scale.hx — every field is nullable and
// default-null, so a document written before a field existed carries the bytes
// it carried then (the closed algebra is unchanged by adding an optional seat).

enum ColorRole { crFg, crBg, crBorder, crAccent, crInk, crPaper, crShadow, crTint, crMark, crLine }

enum InkTone { inkSubtle, inkSoft, inkMid, inkBold, inkHeavy }
enum PaperTone { paperSoft, paperMid, paperDeep }
enum BlueTone { blueSoft, blueMid, blueDeep }
enum AmberTone { amberSoft, amberMid, amberDeep }
enum GreenTone { greenSoft, greenMid, greenDeep }
enum RedTone { redSoft, redMid, redDeep }

// A closed paint value, each variant carrying its own tone. A sealed class, not
// an enhanced enum: the variants carry different payload types, which a single
// enum constructor cannot state. Modeled to match Ty/Val/NodeKind in the IR so
// every switch over Paint is exhaustive at compile time.
sealed class Paint {
  const Paint();
}

class PRole extends Paint {
  final ColorRole r;
  const PRole(this.r);
}

class PInk extends Paint {
  final InkTone t;
  const PInk(this.t);
}

class PPaper extends Paint {
  final PaperTone t;
  const PPaper(this.t);
}

class PBlue extends Paint {
  final BlueTone t;
  const PBlue(this.t);
}

class PAmber extends Paint {
  final AmberTone t;
  const PAmber(this.t);
}

class PGreen extends Paint {
  final GreenTone t;
  const PGreen(this.t);
}

class PRed extends Paint {
  final RedTone t;
  const PRed(this.t);
}

enum TypeStep { TsM2, TsM1, Ts0, Ts1, Ts2, Ts3, Ts4, Ts5, Ts6, Ts7, TsMono }

enum Radius { RaS, RaM, RaL, RaFull }

enum Motion { MoFast, MoBase, MoSlow }

enum Stroke { SkHair, SkThin, SkThick }

enum Elev { ElSoft, ElMid, ElDeep, ElHard }

enum Measure { MsTight, MsSnug, MsComfy, MsOpen, MsWide }

enum Align { AlStart, AlCenter, AlEnd, AlStretch }

enum Family { FmSans, FmSerif, FmMono }

enum Weight { WtThin, WtLight, WtRegular, WtMedium, WtBold, WtHeavy }

enum Track { TrTight, TrSnug, TrNormal, TrLoose }

class Style {
  final Align? align;
  final Paint? bg;
  final Stroke? border;
  final Family? family;
  final Paint? fg;
  final Measure? measure;
  final Motion? motion;
  final Measure? pad;
  final Radius? radius;
  final Elev? shadow;
  final TypeStep? step;
  final Track? track;
  final Weight? weight;

  const Style({
    this.align,
    this.bg,
    this.border,
    this.family,
    this.fg,
    this.measure,
    this.motion,
    this.pad,
    this.radius,
    this.shadow,
    this.step,
    this.track,
    this.weight,
  });

  @override
  bool operator ==(Object other) =>
      other is Style &&
      align == other.align &&
      bg == other.bg &&
      border == other.border &&
      family == other.family &&
      fg == other.fg &&
      measure == other.measure &&
      motion == other.motion &&
      pad == other.pad &&
      radius == other.radius &&
      shadow == other.shadow &&
      step == other.step &&
      track == other.track &&
      weight == other.weight;

  @override
  int get hashCode => Object.hash(align, bg, border, family, fg, measure, motion, pad, radius, shadow, step, track, weight);
}
