// The Flutter Emit target — the live projection. Where the JS Emit is a string
// emitter, this is a separate build: it walks the IR (the folded App) into a
// live widget tree holding an Rt. Values are read from the runtime; buttons wire
// to Eval.press, inputs to Eval.edit, and every interaction folds back into a new
// Rt that re-renders. The walk is exhaustive over the 9 NodeKind — adding a kind
// breaks this file at compile time, so the projection can never silently drop a
// node.
//
// Faithful to the one-walk architecture of kernel/emit/Emit.hx, parameterized by
// Target; here the "target" is a Flutter widget tree.

import 'package:flutter/material.dart' hide Align;

import '../eval/eval.dart';
import '../ir/ir.dart';
import '../scale/style.dart';

/// The generated app's own theme — a cohesive light palette seeded from the paint
/// algebra's blue-deep. Every generated app wraps its [Scaffold] in this so ripples,
/// focus rings, input borders and button states inherit one palette instead of the
/// default Material blue. Seeded (not hand-tuned) so it can't drift from the paints the
/// mock documents already use for their accent.
class GeneratedAppTheme {
  const GeneratedAppTheme();

  static const _blueDeep = Color(0xFF2563EB); // PBlue.blueDeep — the accent seed.

  ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _blueDeep,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF9FAFB), // paper-soft.
      );
}

/// Root widget: holds the live runtime and re-folds + re-renders on every step.
/// An interaction is never a crash — Eval returns a Stepped, and only SOk
/// advances the runtime; a Refusal leaves the last good state standing.
class ValoricApp extends StatefulWidget {
  final App app;
  const ValoricApp({super.key, required this.app});

  @override
  State<ValoricApp> createState() => _ValoricAppState();
}

class _ValoricAppState extends State<ValoricApp> {
  late Rt rt;

  @override
  void initState() {
    super.initState();
    rt = Eval.init(widget.app);
  }

  void _onStepped(Stepped stepped) {
    switch (stepped) {
      case SOk(rt: final next):
        setState(() => rt = next);
      case SRefusal():
        // Surfaces are honest: a refused interaction is a no-op, not a crash.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = Eval.fold(rt, {});
    return Theme(
      data: const GeneratedAppTheme().light,
      child: Scaffold(
        backgroundColor: _bgColor(doc.root.style),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Emit.node(rt, doc.root, _onStepped),
          ),
        ),
      ),
    );
  }
}

/// The exhaustive IR→widget walk. Each case renders one NodeKind; the sealed
// switch guarantees none are silently skipped.
class Emit {
  static Widget node(Rt rt, Node n, void Function(Stepped) step) {
    switch (n.k) {
      case NStack(dir: final d, gap: final g, kids: final kids):
        return _stack(rt, kids, d, g, n.style, step);
      case NText(content: final c):
        return Padding(
          padding: _pad(n.style),
          child: Text(c,
              textAlign: _textAlign(n.style),
              style: TextStyle(
                  color: _fgColor(n.style),
                  fontSize: _fontSize(n.style),
                  fontWeight: _fontWeight(n.style),
                  fontFamily: _fontFamily(n.style),
                  letterSpacing: _letterSpacing(n.style))),
        );
      case NButton(label: final l, act: _):
        return _button(rt, n.id, l, n.style, step);
      case NInput(cell: final cell, placeholder: final p):
        return _Input(
            rt: rt, id: n.id, cell: cell, placeholder: p, style: n.style, step: step);
      case NEach(src: final src, kids: final kids):
        return _each(rt, src, kids, step);
      case NImg(src: final s, alt: final a):
        return _img(s, a);
      case NGrid(cols: final c, gap: final g, kids: final kids):
        return _grid(rt, kids, c, g, step);
      case NScreen(at: final at, kids: final kids):
        return _screen(rt, at, kids, step);
    }
  }

  static Widget _stack(Rt rt, List<ChildEntry> kids, Dir d, SpaceRank g,
      Style style, void Function(Stepped) step) {
    final children = kids.map((e) => node(rt, Node(e.id, e.k, style: e.style, role: e.role), step)).toList();
    final gap = _gap(g);
    final axis = d == Dir.dh ? Axis.horizontal : Axis.vertical;
    final content = axis == Axis.vertical
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _gapBetween(children, gap))
        : Row(children: _gapBetween(children, gap));
    final deco = _decoration(style);
    final hasSurface = deco != null || style.bg != null;
    return Container(
      padding: style.pad != null ? _pad(style) : null,
      decoration: deco,
      color: hasSurface ? null : _bgColor(style),
      clipBehavior: deco != null ? Clip.antiAlias : Clip.none,
      child: content,
    );
  }

  static Widget _each(
      Rt rt, String src, List<ChildEntry> kids, void Function(Stepped) step) {
    final items = switch (rt.cells[src]) {
      VList(items: final its) => its,
      _ => const <Val>[],
    };
    final rows = <Widget>[];
    for (final item in items) {
      final key = switch (Ir.resolve(item, [PField('key')])) {
        VStr(value: final k) => k,
        _ => '',
      };
      for (final e in kids) {
        rows.add(node(
            rt,
            Node(Ir.scopeId(e.id, key), e.k, style: e.style, role: e.role),
            step));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }

  static Widget _grid(Rt rt, List<ChildEntry> kids, Cols cols, SpaceRank g,
      void Function(Stepped) step) {
    final n = switch (cols) {
      Cols.c2 => 2,
      Cols.c3 => 3,
      Cols.c4 => 4,
      Cols.c6 => 6,
    };
    final gap = _gap(g);
    return LayoutBuilder(
      builder: (context, constraints) {
        final childWidth =
            (constraints.maxWidth - gap * (n - 1)) / n;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: kids
              .map((e) => SizedBox(
                  width: childWidth,
                  child: node(
                      rt, Node(e.id, e.k, style: e.style, role: e.role), step)))
              .toList(),
        );
      },
    );
  }

  static Widget _screen(
      Rt rt, String at, List<ChildEntry> kids, void Function(Stepped) step) {
    final cur = switch (rt.cells[at]) {
      VStr(value: final s) => s,
      _ => '',
    };
    for (final e in kids) {
      if (e.id == cur) {
        return node(rt, Node(e.id, e.k, style: e.style, role: e.role), step);
      }
    }
    return const SizedBox.shrink();
  }

  static Widget _img(String src, String alt) {
    // A soft paper-tone placeholder with the alt text — reads as intentional
    // media reserved for the slot, not a broken image. The subtle inset border
    // echoes the document's own hairline strokes.
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6), // paper-mid.
        border: Border.all(color: const Color(0x1A000000)),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_outlined,
              size: 24, color: const Color(0xFF9CA3AF).withValues(alpha: 0.7)),
          if (alt.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(alt,
                style: const TextStyle(
                    color: Color(0xFF9CA3AF), fontSize: 12)),
          ],
        ],
      ),
    );
  }

  /// A button renders as one of two intentional variants driven by the style
  /// algebra — the LLM picks the variant by styling the node, no new IR:
  ///  - filled: a `bg` paint is set → bg fill + white text, no border.
  ///  - ghost:  no `bg` → transparent + declared border (if any) + fg text.
  /// Both clip their InkWell ripple to the node's radius.
  static Widget _button(
      Rt rt, String id, String label, Style bs, void Function(Stepped) step) {
    final filled = bs.bg != null;
    return Padding(
      padding: _pad(bs),
      child: Container(
        decoration: _decoration(bs),
        clipBehavior: bs.radius != null ? Clip.antiAlias : Clip.none,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => step(Eval.press(rt, id)),
            borderRadius: bs.radius != null
                ? BorderRadius.circular(_radius(bs.radius!))
                : null,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Text(label,
                  style: TextStyle(
                      color: filled ? const Color(0xFFFFFFFF) : _fgColor(bs),
                      fontWeight: _fontWeight(bs),
                      fontSize: _fontSize(bs),
                      letterSpacing: _letterSpacing(bs))),
            ),
          ),
        ),
      ),
    );
  }

  static List<Widget> _gapBetween(List<Widget> children, double gap) {
    if (gap <= 0 || children.length <= 1) return children;
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      out.add(children[i]);
      if (i != children.length - 1) out.add(SizedBox(height: gap, width: gap));
    }
    return out;
  }
}

/// One input cell. Seeds its controller from the live cell value and writes back
/// through Eval.edit. The controller persists across the re-renders that follow
/// each interaction; didUpdateWidget syncs it when the cell changes *externally*
/// (i.e. while the field is not focused) so typing is never clobbered.
class _Input extends StatefulWidget {
  final Rt rt;
  final String id;
  final String cell;
  final String placeholder;
  final Style style;
  final void Function(Stepped) step;

  const _Input(
      {required this.rt,
      required this.id,
      required this.cell,
      required this.placeholder,
      required this.style,
      required this.step});

  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: _cellText);
  }

  String get _cellText => switch (widget.rt.cells[widget.cell]) {
        VStr(value: final s) => s,
        _ => '',
      };

  @override
  void didUpdateWidget(_Input old) {
    super.didUpdateWidget(old);
    // Sync the controller to an external cell change only when the user is not
    // typing — otherwise every keystroke would reset the cursor.
    if (!_focus.hasFocus && _c.text != _cellText) _c.text = _cellText;
  }

  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.style;
    final radius = s.radius;
    // The node's border drives the field's border; a borderless node falls back to
    // a subtle underline so it never reads as a bare default OutlineInputBorder.
    final border = s.border != null
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(_radius(radius ?? Radius.RaM)),
            borderSide: BorderSide(
                color: _strokeColor(s.border!), width: _strokeWidth(s.border!)),
          )
        : const UnderlineInputBorder();
    return Padding(
      padding: _pad(s),
      child: TextField(
        controller: _c,
        focusNode: _focus,
        decoration: InputDecoration(
          hintText: widget.placeholder,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          isDense: true,
        ),
        onChanged: (t) => widget.step(Eval.edit(widget.rt, widget.id, t)),
      ),
    );
  }
}

// --- Minimal style→render mapping. The full cssOf/token-table algebra is the
// emission-side concern (deferred); this is the read surface that makes a styled
// document visibly render: bg/fg paints, spacing ranks, type weight/size. ---

Color _bgColor(Style s) => _paintColor(s.bg, const Color(0xFFFFFFFF));
Color _fgColor(Style s) => _paintColor(s.fg, const Color(0xFF111827));

Color _paintColor(Paint? p, Color fallback) => p == null ? fallback : _paintToColor(p);

Color _paintToColor(Paint p) => switch (p) {
      PInk(t: final t) => const [
          Color(0xFF374151),
          Color(0xFF6B7280),
          Color(0xFF9CA3AF),
          Color(0xFF111827),
          Color(0xFF000000)
        ][t.index.clamp(0, 4)],
      PPaper(t: final t) => const [
          Color(0xFFF9FAFB),
          Color(0xFFF3F4F6),
          Color(0xFFE5E7EB)
        ][t.index.clamp(0, 2)],
      PBlue(t: final t) =>
        const [Color(0xFFDBEAFE), Color(0xFF60A5FA), Color(0xFF2563EB)][t.index.clamp(0, 2)],
      PAmber(t: final t) =>
        const [Color(0xFFFEF3C7), Color(0xFFFBBF24), Color(0xFFD97706)][t.index.clamp(0, 2)],
      PGreen(t: final t) =>
        const [Color(0xFFD1FAE5), Color(0xFF34D399), Color(0xFF059669)][t.index.clamp(0, 2)],
      PRed(t: final t) =>
        const [Color(0xFFFEE2E2), Color(0xFFF87171), Color(0xFFDC2626)][t.index.clamp(0, 2)],
      PRole() => const Color(0xFFFFFFFF),
    };

double _gap(SpaceRank g) => switch (g) {
      SpaceRank.micro => 4,
      SpaceRank.inline => 6,
      SpaceRank.within => 8,
      SpaceRank.groupPad => 12,
      SpaceRank.between => 20,
      SpaceRank.sections => 32,
      SpaceRank.page => 48,
    };

EdgeInsets _pad(Style s) {
  final m = switch (s.pad) {
    Measure.MsTight => 2.0,
    Measure.MsSnug => 4.0,
    Measure.MsComfy => 8.0,
    Measure.MsOpen => 12.0,
    Measure.MsWide => 20.0,
    null => 4.0,
  };
  return EdgeInsets.all(m);
}

FontWeight _fontWeight(Style s) => switch (s.weight) {
      Weight.WtThin => FontWeight.w100,
      Weight.WtLight => FontWeight.w300,
      Weight.WtRegular => FontWeight.w400,
      Weight.WtMedium => FontWeight.w500,
      Weight.WtBold => FontWeight.w700,
      Weight.WtHeavy => FontWeight.w900,
      null => FontWeight.w400,
    };

double _fontSize(Style s) => switch (s.step) {
      TypeStep.TsM2 => 10,
      TypeStep.TsM1 => 12,
      TypeStep.Ts0 => 14,
      TypeStep.Ts1 => 16,
      TypeStep.Ts2 => 18,
      TypeStep.Ts3 => 20,
      TypeStep.Ts4 => 24,
      TypeStep.Ts5 => 30,
      TypeStep.Ts6 => 36,
      TypeStep.Ts7 => 48,
      TypeStep.TsMono => 13,
      null => 14,
    };

String? _fontFamily(Style s) => switch (s.family) {
      Family.FmSans => null,
      Family.FmSerif => 'serif',
      Family.FmMono => 'monospace',
      null => null,
    };

  // --- Surface, type, and control refinements. These close the gap between the
  // closed Style algebra and what actually paints: card depth (border + shadow +
  // radius), stack padding, styled buttons, and letter-spacing. ---

  /// A decorated surface for any node that declares one (bg, border, shadow, or
  /// radius). Returns null when there's nothing to decorate, so callers keep their
  /// flat default. The bg paint fills the box; border/shadow/radius layer on top.
  BoxDecoration? _decoration(Style s) {
    final radius = s.radius;
    final border = s.border;
    final shadow = s.shadow;
    if (radius == null && border == null && shadow == null && s.bg == null) {
      return null;
    }
    return BoxDecoration(
      color: s.bg != null ? _paintToColor(s.bg!) : null,
      borderRadius:
          radius != null ? BorderRadius.circular(_radius(radius)) : null,
      border: border != null
          ? Border.all(color: _strokeColor(border), width: _strokeWidth(border))
          : null,
      boxShadow: shadow != null
          ? [
              BoxShadow(
                  color: _shadowColor(shadow),
                  blurRadius: _shadowBlur(shadow),
                  offset: Offset(0, _shadowOffset(shadow)))
            ]
          : null,
    );
  }

  double _radius(Radius r) => switch (r) {
        Radius.RaS => 4,
        Radius.RaM => 8,
        Radius.RaL => 12,
        Radius.RaFull => 999,
      };

  Color _strokeColor(Stroke s) => switch (s) {
        Stroke.SkHair => const Color(0x1A000000),
        Stroke.SkThin => const Color(0x26000000),
        Stroke.SkThick => const Color(0x33000000),
      };

  double _strokeWidth(Stroke s) => switch (s) {
        Stroke.SkHair => 0.5,
        Stroke.SkThin => 1,
        Stroke.SkThick => 2,
      };

  Color _shadowColor(Elev e) => switch (e) {
        Elev.ElSoft => const Color(0x0A000000),
        Elev.ElMid => const Color(0x14000000),
        Elev.ElDeep => const Color(0x1F000000),
        Elev.ElHard => const Color(0x2A000000),
      };

  double _shadowBlur(Elev e) => switch (e) {
        Elev.ElSoft => 8,
        Elev.ElMid => 16,
        Elev.ElDeep => 24,
        Elev.ElHard => 40,
      };

  double _shadowOffset(Elev e) => switch (e) {
        Elev.ElSoft => 1,
        Elev.ElMid => 4,
        Elev.ElDeep => 8,
        Elev.ElHard => 12,
      };

  TextAlign? _textAlign(Style s) => switch (s.align) {
        Align.AlStart => TextAlign.start,
        Align.AlCenter => TextAlign.center,
        Align.AlEnd => TextAlign.end,
        Align.AlStretch => TextAlign.start,
        null => null,
      };

  double? _letterSpacing(Style s) => switch (s.track) {
        Track.TrTight => -0.5,
        Track.TrSnug => -0.2,
        Track.TrNormal => 0,
        Track.TrLoose => 0.5,
        null => null,
      };

