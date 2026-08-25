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
import 'dart:ui' as ui;

import '../builder/app_theme.dart';
import '../builder/content_edit_scope.dart';
import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart';
import '../scale/parametric.dart';
import '../scale/style.dart';
import '../semantics/semantic_tree.dart';

/// The unit an interaction reports: a structured [DevEvent] (what happened —
/// the pressed button+label, the typed text, the teleport target) paired with
/// the [Stepped] result. Threading the event through the walk is what makes the
/// ledger data-first: the history records *what the user did*, not just the
/// state that resulted.
typedef StepFn = void Function(DevEvent event, Stepped result);

/// The generated app's own theme — a cohesive light palette seeded from the paint
/// algebra's blue-deep. Every generated app wraps its [Scaffold] in this so ripples,
/// focus rings, input borders and button states inherit one palette instead of the
/// default Material blue. Seeded (not hand-tuned) so it can't drift from the paints the
/// mock documents already use for their accent.
class GeneratedAppTheme {
  const GeneratedAppTheme();

  // Scandinavian palette: electric blue accent, paper-white surface, ink text.
  static const _accent = Color(0xFF5C7CFF); // Valoric electric accent
  static const _surface = Color(0xFFFFFFFF); // paper-soft
  static const _surfaceDark = Color(0xFF0E0E10); // ink-heavy
  static const _ink = Color(0xFF111118); // ink-mid

  /// Scandinavian minimalist light theme. White backgrounds, ink-black text,
  /// one blue accent, muted surfaces. Material 3 configured — not replaced.
  ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accent,
          brightness: Brightness.light,
          surface: _surface,
          onSurface: _ink,
          primary: _accent,
        ).copyWith(
          surface: _surface,
        ),
        scaffoldBackgroundColor: _surface,
        cardTheme: const CardThemeData(
          elevation: 1,
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF7F7F8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD4D4D9)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD4D4D9)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _accent, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          isDense: true,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: _accent,
          ),
        ),
      );

  /// The dark twin of [light] — same electric accent, dark surfaces. The
  /// generated app switches between the two so it never shows a white rectangle
  /// floating in a dark chrome (the light/dark discoloration).
  ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accent,
          brightness: Brightness.dark,
          surface: _surfaceDark,
        ),
        scaffoldBackgroundColor: _surfaceDark,
        cardTheme: const CardThemeData(
          elevation: 2,
          margin: EdgeInsets.zero,
        ),
      );

  ThemeData theme(Brightness b) =>
      b == Brightness.dark ? dark : light;
}

/// Carries the live [SemanticTree] down the emit walk so each node can attach
/// real Semantics. Provided once at [ValoricApp.build]; the walk reads it with
/// [SemanticScope.of]. Without it (isolated widget tests), [of] returns null and
/// the walk renders as before — semantics are additive, never required.
class SemanticScope extends InheritedWidget {
  final SemanticTree tree;

  const SemanticScope({super.key, required this.tree, required super.child});

  static SemanticTree? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SemanticScope>()?.tree;

  @override
  bool updateShouldNotify(SemanticScope oldWidget) => oldWidget.tree != tree;
}

/// Root widget: holds the live runtime and re-folds + re-renders on every step.
/// An interaction is never a crash — Eval returns a Stepped, and only SOk
/// advances the runtime; a Refusal leaves the last good state standing.
class ValoricApp extends StatefulWidget {
  final App app;

  /// When supplied, the app is *controlled*: the parent owns the live [Rt] and
  /// re-renders this widget with a fresh [rt] after every step. This is the
  /// seam that lets the builder's data-first ledger record every interaction —
  /// without it, the canvas holds its own runtime and the ledger never sees a
  /// press/edit. In uncontrolled mode (no rt/onStepped) the widget drives its
  /// own runtime, which is what the isolated widget tests rely on.
  final Rt? rt;

  /// Receives the structured [DevEvent] + [Stepped] for every interaction.
  /// Ignored in uncontrolled mode.
  final StepFn? onStepped;

  /// Which theme the rendered app uses. Defaults to light (the isolated widget
  /// tests rely on an uncontrolled, light-defaulting app); the builder passes
  /// the current chrome brightness so the preview never discolors against it.
  final Brightness brightness;

  /// Content-mode seam. When [contentEditEnabled] is true, [Emit] renders each
  /// [NText] as an inline editable field seeded from [contentOverrides]
  /// (nodeId → text, falling back to the IR content). Edits route back through
  /// [onContentTextChanged]; the real IR is never mutated. Both null in the
  /// isolated widget tests, which keep their uncontrolled, read-only walk.
  final bool contentEditEnabled;
  final Map<String, String>? contentOverrides;
  final void Function(String nodeId, String text)? onContentTextChanged;

  const ValoricApp({
    super.key,
    required this.app,
    this.rt,
    this.onStepped,
    this.brightness = Brightness.light,
    this.contentEditEnabled = false,
    this.contentOverrides,
    this.onContentTextChanged,
  });

  @override
  State<ValoricApp> createState() => _ValoricAppState();
}

class _ValoricAppState extends State<ValoricApp> {
  /// Uncontrolled runtime — only used when [ValoricApp.rt] is null.
  Rt? _owned;

  /// The runtime to render from: the parent's when controlled, otherwise the
  /// widget's own. A controlled parent passes the same logical runtime the
  /// whole walk reads from, so buttons/inputs evaluate against live state.
  Rt get _rt => widget.rt ?? (_owned ??= Eval.init(widget.app));

  @override
  void initState() {
    super.initState();
    if (widget.rt == null) _owned = Eval.init(widget.app);
  }

  void _onStepped(DevEvent event, Stepped stepped) {
    // Controlled: the parent records the event into its ledger and re-renders
    // us with the resulting rt. We must NOT setState — the parent owns state.
    if (widget.onStepped != null) {
      widget.onStepped!(event, stepped);
      return;
    }
    // Uncontrolled (isolated tests): advance our own runtime.
    switch (stepped) {
      case SOk(rt: final next):
        setState(() => _owned = next);
      case SRefusal():
        // Surfaces are honest: a refused interaction is a no-op, not a crash.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = _rt;
    final doc = Eval.fold(live, {});
    // The semantic tree is built once per render from the live runtime and
    // provided to the walk through [SemanticScope]; the emitter reads it to
    // attach real Semantics to each node. Rebuilt on every step so live values
    // (input text, current screen) stay current.
    final tree = SemanticTree.of(live);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Theme(
        data: const GeneratedAppTheme().theme(widget.brightness),
        child: EmitterDesignScope(
          designSystem: DesignSystem.scandinavian,
          child: Scaffold(
            backgroundColor: _bgColor(doc.root.style),
            body: SafeArea(
              child: SemanticScope(
                tree: tree,
                child: SingleChildScrollView(
                  child: Emit.node(live, doc.root, _onStepped),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The exhaustive IR→widget walk. Each case renders one NodeKind; the sealed
// switch guarantees none are silently skipped.
class Emit {
  static Widget node(Rt rt, Node n, StepFn step) {
    return Builder(
      builder: (context) {
        final scope = ParametricScope.of(context);
        final cfg = scope?.config ?? const ParametricConfig();
        final selectedId = scope?.selectedNodeId;
        final isSelected = selectedId == n.id;

        // Content mode: an override map + callback live above the walk in a
        // [ContentEditScope]. When enabled, [NText] renders as an inline
        // editable field seeded from the override (falling back to the IR
        // content); edits route back through [onContentTextChanged].
        final ce = ContentEditScope.of(context);
        final ceEnabled = ce?.enabled ?? false;
        final ceOverrides = ce?.overrides;
        final ceChanged = ce?.onTextChanged;
        String? effectiveText(NodeKind k) => switch (k) {
          NText(content: final c) =>
            (ceEnabled && ceOverrides?.containsKey(n.id) == true)
                ? ceOverrides![n.id]
                : c,
          _ => null,
        };

        final raw = _nodeRaw(
          rt,
          n,
          step,
          cfg,
          contentEditEnabled: ceEnabled,
          effectiveText: effectiveText(n.k),
          onContentTextChanged: ceEnabled ? ceChanged : null,
        );

        // Real Semantics: the a11y/content tree becomes navigable. The matching
        // SemanticNode is looked up from the SemanticScope provided once at
        // ValoricApp.build; without the scope (isolated tests) we render as before.
        final withSemantics = _semantics(raw, SemanticScope.of(context), n.id, rt, step);

        if (scope?.onSelectNode == null) return withSemantics;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => scope?.onSelectNode!(n.id),
            child: Container(
              decoration: isSelected
                  ? BoxDecoration(
                      border: Border.all(color: const Color(0xFF5C7CFF), width: 2),
                      borderRadius: BorderRadius.circular(4),
                    )
                  : null,
              child: withSemantics,
            ),
          ),
        );
      },
    );
  }

  /// Wraps [raw] in a real [Semantics] widget derived from the matching
  /// [SemanticNode] (looked up by id). Without a [SemanticTree] in scope, [raw]
  /// passes through untouched. Each navigable node becomes its own semantics
  /// boundary (container: true) carrying its role, label, live value and — for
  /// interactive nodes — an onTap that fires the same [Eval.press] the pointer
  /// path does, so a screen-reader activation matches a tap.
  static Widget _semantics(
      Widget raw, SemanticTree? tree, String id, Rt rt, StepFn step) {
    final sn = tree?.nodeById(id);
    if (sn == null) return raw;
    return Semantics(
      container: true,
      label: sn.label,
      value: sn.value,
      button: sn.role == SemanticRole.button || sn.role == SemanticRole.link,
      textField: sn.role == SemanticRole.input,
      image: sn.role == SemanticRole.image,
      header: sn.role == SemanticRole.heading || sn.role == SemanticRole.subheading,
      enabled: sn.interactive,
      onTap: sn.interactive ? () => step(DevPressed(id, sn.label ?? ''), Eval.press(rt, id)) : null,
      child: raw,
    );
  }

  static Widget _nodeRaw(
    Rt rt,
    Node n,
    StepFn step,
    ParametricConfig cfg, {
    bool contentEditEnabled = false,
    String? effectiveText,
    void Function(String nodeId, String text)? onContentTextChanged,
  }) {
    switch (n.k) {
      case NStack(dir: final d, gap: final g, kids: final kids):
        return _stack(rt, kids, d, g, n.style, step, cfg);
      case NText(content: final c):
        final text = effectiveText ?? c;
        final style = TextStyle(
            color: _fgColor(n.style),
            fontSize: _fontSize(n.style, cfg),
            fontWeight: _fontWeight(n.style),
            fontFamily: _fontFamily(n.style),
            letterSpacing: _letterSpacing(n.style));
        // Content mode: the same text, but inline-editable — wording changes,
        // layout untouched. A borderless TextField reads as body text until
        // focused, matching the property inspector's editable fields.
        if (contentEditEnabled) {
          // Same padding as the static branch so the editable field occupies the
          // exact same space — layout untouched, only the wording is live.
          return Padding(
            padding: _pad(n.style, cfg),
            child: _InlineEditableText(
              nodeId: n.id,
              text: text,
              textAlign: _textAlign(n.style),
              style: style,
              onContentTextChanged: onContentTextChanged,
            ),
          );
        }
        return Padding(
          padding: _pad(n.style, cfg),
          child: Text(text, textAlign: _textAlign(n.style), style: style),
        );
      case NButton(label: final l, act: _):
        return _button(rt, n.id, l, n.style, step, cfg);
      case NInput(cell: final cell, placeholder: final p):
        return _Input(
            rt: rt, id: n.id, cell: cell, placeholder: p, style: n.style, step: step, cfg: cfg);
      case NEach(src: final src, kids: final kids, offset: final off, limit: final lim):
        return _each(rt, src, kids, step, offset: off, limit: lim);
      case NImg(src: final s, alt: final a):
        return _img(s, a, cfg);
      case NPath(:final cmds):
        return _path(cmds, n.style, cfg);
      case NGrid(cols: final c, gap: final g, kids: final kids):
        return _grid(rt, kids, c, g, step, cfg);
      case NScreen(at: final at, kids: final kids):
        return _screen(rt, at, kids, step);
      case NIf(predicate: final pred, kids: final kids):
        return _nif(rt, pred, kids, step, cfg);
    }
  }

  static Widget _nif(
      Rt rt, String pred, List<ChildEntry> kids, StepFn step, ParametricConfig cfg) {
    final cond = switch (rt.cells[pred]) {
      VBool(value: final b) => b,
      _ => false,
    };
    if (!cond) return const SizedBox.shrink();
    final children = kids
        .map((e) => node(rt, Node(e.id, e.k, style: e.style, role: e.role), step))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  static Widget _stack(Rt rt, List<ChildEntry> kids, Dir d, SpaceRank g,
      Style style, StepFn step, ParametricConfig cfg) {
    final children = kids.map((e) => node(rt, Node(e.id, e.k, style: e.style, role: e.role), step)).toList();
    final gap = _gap(g, cfg);
    final axis = d == Dir.dh ? Axis.horizontal : Axis.vertical;
    final content = axis == Axis.vertical
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _gapBetween(children, gap))
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(children: _gapBetween(children, gap)),
          );
    final hasSurface = style.bg != null || style.radius != null || style.border != null || style.shadow != null;

    // Scandinavian principle: a stack *with* surface properties is a Card.
    // A stack *without* them is just layout — a plain Column/Row.
    if (hasSurface) {
      return Card(
        elevation: style.shadow != null ? _cardElevation(style.shadow!) : 0.5,
        color: style.bg != null ? _paintToColor(style.bg!) : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius(style.radius ?? Radius.RaM, cfg)),
          side: style.border != null
              ? BorderSide(color: _strokeColor(style.border!), width: _strokeWidth(style.border!))
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: style.pad != null ? _pad(style, cfg) : EdgeInsets.zero,
          child: content,
        ),
      );
    }

    final deco = _decoration(style, cfg);
    return Container(
      padding: style.pad != null ? _pad(style, cfg) : null,
      decoration: deco,
      color: hasSurface ? null : _bgColor(style),
      clipBehavior: deco != null ? Clip.antiAlias : Clip.none,
      child: content,
    );
  }

  /// Maps [Elev] to Material 3 card elevation values.
  static double _cardElevation(Elev e) => switch (e) {
        Elev.ElSoft => 1.0,
        Elev.ElMid => 2.0,
        Elev.ElDeep => 4.0,
        Elev.ElHard => 8.0,
      };

  static Widget _each(Rt rt, String src, List<ChildEntry> kids, StepFn step,
      {Expr? offset, Expr? limit}) {
    final allItems = switch (rt.cells[src]) {
      VList(items: final its) => its,
      _ => const <Val>[],
    };
    // Resolve window from offset/limit expressions (null = full list).
    final start = _resolveWindowInt(rt, offset, 0);
    final end = limit == null
        ? allItems.length
        : start + _resolveWindowInt(rt, limit, allItems.length);
    final slice = allItems.sublist(
        start.clamp(0, allItems.length), end.clamp(0, allItems.length));
    final rows = <Widget>[];
    for (final item in slice) {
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
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }

  static Widget _grid(Rt rt, List<ChildEntry> kids, Cols cols, SpaceRank g,
      StepFn step, ParametricConfig cfg) {
    final n = switch (cols) {
      Cols.c2 => 2,
      Cols.c3 => 3,
      Cols.c4 => 4,
      Cols.c6 => 6,
    };
    final gap = _gap(g, cfg);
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
      Rt rt, String at, List<ChildEntry> kids, StepFn step) {
    final cur = switch (rt.cells[at]) {
      VStr(value: final s) => s,
      _ => '',
    };
    for (final e in kids) {
      if (e.id == cur) {
        return _AnimatedScreen(
          screenId: cur,
          child: node(rt, Node(e.id, e.k, style: e.style, role: e.role), step),
        );
      }
    }
    return const SizedBox.shrink();
  }

  static Widget _img(String src, String alt, [ParametricConfig cfg = const ParametricConfig()]) {
    final isNetworkUrl = src.startsWith('http://') || src.startsWith('https://');
    final radius = cfg != const ParametricConfig() ? 8.0 * cfg.radiusScale : 8.0;

    if (isNetworkUrl) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(
          src,
          height: 160,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _imgPlaceholder(alt, radius),
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : _imgPlaceholder(alt, radius),
        ),
      );
    }
    return _imgPlaceholder(alt, radius);
  }

  static Widget _imgPlaceholder(String alt, double radius) {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        border: Border.all(color: const Color(0x1A000000)),
        borderRadius: BorderRadius.circular(radius),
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

  /// Renders a vector path using a CustomPainter. Supports moveTo, lineTo,
  /// cubic/quadratic Bézier, and NURBS curves (De Boor evaluation). The path
  /// is auto-scaled to fill its container while preserving aspect ratio.
  static Widget _path(List<PathCmd> cmds, Style style, ParametricConfig cfg) {
    return Padding(
      padding: _pad(style, cfg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest.shortestSide;
          return SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _PathPainter(cmds, style),
            ),
          );
        },
      ),
    );
  }

  static Widget _button(
      Rt rt, String id, String label, Style bs, StepFn step, ParametricConfig cfg) {
    final hasFill = bs.bg != null;
    final hasBorder = bs.border != null;
    final radius = bs.radius != null
        ? BorderRadius.circular(_radius(bs.radius!, cfg))
        : null;

    final textColor = hasFill
        ? const Color(0xFFFFFFFF)
        : (_paintColor(bs.fg, _activeAccentColor()));
    final buttonTextStyle = TextStyle(
        color: textColor,
        fontWeight: _fontWeight(bs),
        fontSize: _fontSize(bs, cfg),
        letterSpacing: _letterSpacing(bs));

    final VoidCallback onPressed = () => step(DevPressed(id, label), Eval.press(rt, id));
    final padH = 18.0 * cfg.paddingScale;
    final padV = 12.0 * cfg.paddingScale;

    final Widget button;
    if (hasFill) {
      // Primary action: FilledButton — the accent-colored workhorse.
      button = FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _paintColor(bs.bg, _activeAccentColor()),
          foregroundColor: const Color(0xFFFFFFFF),
          shape: radius != null
              ? RoundedRectangleBorder(borderRadius: radius)
              : null,
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
        ),
        child: Text(label, style: buttonTextStyle),
      );
    } else if (hasBorder) {
      // Secondary action: OutlinedButton — bordered, no fill.
      button = OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _paintColor(bs.fg, _activeAccentColor()),
          side: BorderSide(
              color: _strokeColor(bs.border!), width: _strokeWidth(bs.border!)),
          shape: radius != null
              ? RoundedRectangleBorder(borderRadius: radius)
              : null,
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
        ),
        child: Text(label, style: buttonTextStyle),
      );
    } else {
      // Tertiary action: TextButton — no border, no fill.
      button = TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: _paintColor(bs.fg, _activeAccentColor()),
          shape: radius != null
              ? RoundedRectangleBorder(borderRadius: radius)
              : null,
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
        ),
        child: Text(label, style: buttonTextStyle),
      );
    }

    return Padding(
      padding: _pad(bs, cfg),
      child: button,
    );
  }

  /// The active accent color from the design system. Falls back to the
  /// Valoric electric accent when no DesignModeScope is in context.
  static Color _activeAccentColor() => DesignSystem.scandinavian.accent == const PBlue(BlueTone.blueDeep)
      ? const Color(0xFF5C7CFF)
      : const Color(0xFF5C7CFF);

  static List<Widget> _gapBetween(List<Widget> children, double gap) {
    if (gap <= 0 || children.length <= 1) return children;
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      out.add(children[i]);
      if (i != children.length - 1) out.add(SizedBox(height: gap, width: gap));
    }
    return out;
  }

  /// Resolves a window expression (offset/limit) to an int. Null → default.
  static int _resolveWindowInt(Rt rt, Expr? expr, int defaultValue) {
    if (expr == null) return defaultValue;
    final val = Ir.eval(
        expr, (c) => rt.cells[c] ?? Ir.zero(rt.cellTy[c]!), (_) => const VStr(''));
    return switch (val) {
      VInt(value: final i) => i,
      _ => defaultValue,
    };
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
  final StepFn step;
  final ParametricConfig cfg;

  const _Input(
      {required this.rt,
      required this.id,
      required this.cell,
      required this.placeholder,
      required this.style,
      required this.step,
      this.cfg = const ParametricConfig()});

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
    final rad = _radius(s.radius ?? Radius.RaM, widget.cfg);
    final borderRadius = BorderRadius.circular(rad);
    final strokeColor = s.border != null
        ? _strokeColor(s.border!)
        : const Color(0xFFD4D4D9);
    final strokeWidth = s.border != null ? _strokeWidth(s.border!) : 1.0;
    final border = OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: strokeColor, width: strokeWidth),
    );
    return Padding(
      padding: _pad(s, widget.cfg),
      child: TextField(
        controller: _c,
        focusNode: _focus,
        style: TextStyle(color: _fgColor(s)),
        decoration: InputDecoration(
          hintText: widget.placeholder,
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
                color: const Color(0xFF5C7CFF), width: 1.5),
          ),
          isDense: true,
        ),
        onChanged: (t) => widget.step(DevEdited(widget.id, t), Eval.edit(widget.rt, widget.id, t)),
      ),
    );
  }
}

/// One inline-editable text node — content mode's projection of [NText]. It
/// looks like body text until focused (borderless, same style), then accepts
/// edits that route back through [onContentTextChanged]. The controller is
/// seeded from the resolved text and only synced on external change while the
/// field is *un*focused, so typing is never clobbered mid-keystroke — the same
/// contract [_Input] honors for input cells.
class _InlineEditableText extends StatefulWidget {
  final String nodeId;
  final String text;
  final TextAlign? textAlign;
  final TextStyle style;
  final void Function(String nodeId, String text)? onContentTextChanged;

  const _InlineEditableText({
    required this.nodeId,
    required this.text,
    required this.textAlign,
    required this.style,
    this.onContentTextChanged,
  });

  @override
  State<_InlineEditableText> createState() => _InlineEditableTextState();
}

class _InlineEditableTextState extends State<_InlineEditableText> {
  late final TextEditingController _c;
  final FocusNode _focus = FocusNode();
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.text);
    _seeded = true;
  }

  @override
  void didUpdateWidget(_InlineEditableText old) {
    super.didUpdateWidget(old);
    // Sync an external override (e.g. reverting to IR text) only while the user
    // is not actively editing this field — otherwise keystrokes get clobbered.
    if (_seeded &&
        !_focus.hasFocus &&
        widget.text != old.text &&
        _c.text != widget.text) {
      _c.text = widget.text;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // IntrinsicWidth: a TextField's InputDecorator cannot take an unbounded
    // width (it asserts maxWidth < infinity), but a text node can live inside a
    // horizontal scroll row. Sizing to the text's intrinsic width keeps the
    // field the exact width of the wording it replaces — invisible until edited.
    return IntrinsicWidth(
      child: TextField(
        controller: _c,
        focusNode: _focus,
        textAlign: widget.textAlign ?? TextAlign.start,
        maxLines: null,
        style: widget.style,
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (t) => widget.onContentTextChanged?.call(widget.nodeId, t),
      ),
    );
  }
}

// --- Minimal style→render mapping. ---

Color _bgColor(Style s) => _paintColor(s.bg, const Color(0xFFFFFFFF));
Color _fgColor(Style s) => _paintColor(s.fg, const Color(0xFF111118));

Color _paintColor(Paint? p, Color fallback) => p == null ? fallback : _paintToColor(p);

Color _paintToColor(Paint p) => switch (p) {
      PInk(t: final t) => const [
          Color(0xFF575766),
          Color(0xFF8E8E99),
          Color(0xFF111118),
          Color(0xFF000000),
          Color(0xFF17171C)
        ][t.index.clamp(0, 4)],
      PPaper(t: final t) => const [
          Color(0xFFFFFFFF),
          Color(0xFFF7F7F8),
          Color(0xFFE5E5E8)
        ][t.index.clamp(0, 2)],
      PBlue(t: final t) => const [
          Color(0xFFE0E7FF),
          Color(0xFF818CF8),
          Color(0xFF5C7CFF)
        ][t.index.clamp(0, 2)],
      PAmber(t: final t) =>
        const [Color(0xFFFEF3C7), Color(0xFFFBBF24), Color(0xFFD97706)][t.index.clamp(0, 2)],
      PGreen(t: final t) =>
        const [Color(0xFFD1FAE5), Color(0xFF34D399), Color(0xFF059669)][t.index.clamp(0, 2)],
      PRed(t: final t) =>
        const [Color(0xFFFEE2E2), Color(0xFFF87171), Color(0xFFDC2626)][t.index.clamp(0, 2)],
      PRole() => const Color(0xFFFFFFFF),
    };

double _gap(SpaceRank g, [ParametricConfig cfg = const ParametricConfig()]) =>
    (switch (g) {
      SpaceRank.micro => 4.0,
      SpaceRank.inline => 6.0,
      SpaceRank.within => 8.0,
      SpaceRank.groupPad => 12.0,
      SpaceRank.between => 20.0,
      SpaceRank.sections => 32.0,
      SpaceRank.page => 48.0,
    }) *
    cfg.gapScale;

EdgeInsets _pad(Style s, [ParametricConfig cfg = const ParametricConfig()]) {
  final m = switch (s.pad) {
    Measure.MsTight => 2.0,
    Measure.MsSnug => 4.0,
    Measure.MsComfy => 8.0,
    Measure.MsOpen => 12.0,
    Measure.MsWide => 20.0,
    null => 4.0,
  };
  return EdgeInsets.all(m * cfg.paddingScale);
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

double _fontSize(Style s, [ParametricConfig cfg = const ParametricConfig()]) =>
    (switch (s.step) {
      TypeStep.TsM2 => 10.0,
      TypeStep.TsM1 => 12.0,
      TypeStep.Ts0 => 14.0,
      TypeStep.Ts1 => 16.0,
      TypeStep.Ts2 => 18.0,
      TypeStep.Ts3 => 20.0,
      TypeStep.Ts4 => 24.0,
      TypeStep.Ts5 => 30.0,
      TypeStep.Ts6 => 36.0,
      TypeStep.Ts7 => 48.0,
      TypeStep.TsMono => 13.0,
      null => 14.0,
    }) *
    cfg.textScale;

String? _fontFamily(Style s) => switch (s.family) {
      Family.FmSans => null,
      Family.FmSerif => 'serif',
      Family.FmMono => 'monospace',
      null => null,
    };

BoxDecoration? _decoration(Style s, [ParametricConfig cfg = const ParametricConfig()]) {
  final radius = s.radius;
  final border = s.border;
  final shadow = s.shadow;
  if (radius == null && border == null && shadow == null && s.bg == null) {
    return null;
  }
  return BoxDecoration(
    color: s.bg != null ? _paintToColor(s.bg!) : null,
    borderRadius:
        radius != null ? BorderRadius.circular(_radius(radius, cfg)) : null,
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

double _radius(Radius r, [ParametricConfig cfg = const ParametricConfig()]) =>
    (switch (r) {
      Radius.RaS => 4.0,
      Radius.RaM => 8.0,
      Radius.RaL => 12.0,
      Radius.RaFull => 999.0,
    }) *
    cfg.radiusScale;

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

/// Custom painter for NPath — evaluates NURBS curves via De Boor and renders
/// the full path (moveTo, lineTo, Bézier, NURBS) into a Flutter [Path].
class _PathPainter extends CustomPainter {
  final List<PathCmd> cmds;
  final Style style;
  _PathPainter(this.cmds, this.style);

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildPath(cmds, size);
    final fillPaint = ui.Paint()
      ..style = ui.PaintingStyle.fill
      ..color = _paintColor(style.bg, const Color(0x1A000000));
    if (style.bg != null) canvas.drawPath(path, fillPaint);
    final strokePaint = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..color = _paintColor(style.fg, const Color(0xFF111118))
      ..strokeWidth = 2.0
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _PathPainter oldDelegate) =>
      oldDelegate.cmds != cmds || oldDelegate.style != style;
}

/// Builds a Flutter [Path] from IR path commands, auto-scaled to [size].
ui.Path _buildPath(List<PathCmd> cmds, Size size) {
  final path = ui.Path();
  // Compute bounding box for auto-scale.
  var minX = double.infinity, minY = double.infinity;
  var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
  for (final c in cmds) {
    switch (c) {
      case PMoveTo(x: final x, y: final y):
        final dx = x.toDouble(), dy = y.toDouble();
        if (dx < minX) minX = dx; if (dx > maxX) maxX = dx;
        if (dy < minY) minY = dy; if (dy > maxY) maxY = dy;
      case PLineTo(x: final x, y: final y):
        final dx = x.toDouble(), dy = y.toDouble();
        if (dx < minX) minX = dx; if (dx > maxX) maxX = dx;
        if (dy < minY) minY = dy; if (dy > maxY) maxY = dy;
      case PCurveTo(x1: final x1, y1: final y1, x2: final x2, y2: final y2, x: final x, y: final y):
        for (final p in [x1.toDouble(), x2.toDouble(), x.toDouble()]) {
          if (p < minX) minX = p; if (p > maxX) maxX = p;
        }
        for (final p in [y1.toDouble(), y2.toDouble(), y.toDouble()]) {
          if (p < minY) minY = p; if (p > maxY) maxY = p;
        }
      case PQuadTo(x1: final x1, y1: final y1, x: final x, y: final y):
        for (final p in [x1.toDouble(), x.toDouble()]) {
          if (p < minX) minX = p; if (p > maxX) maxX = p;
        }
        for (final p in [y1.toDouble(), y.toDouble()]) {
          if (p < minY) minY = p; if (p > maxY) maxY = p;
        }
      case PNurbs(pts: final pts):
        for (var i = 0; i < pts.length; i += 2) {
          final px = pts[i].toDouble(), py = pts[i + 1].toDouble();
          if (px < minX) minX = px; if (px > maxX) maxX = px;
          if (py < minY) minY = py; if (py > maxY) maxY = py;
        }
      case PClose():
    }
  }
  if (minX == double.infinity) { minX = 0; minY = 0; maxX = 100; maxY = 100; }
  final w = (maxX - minX).abs() < 1 ? 1.0 : maxX - minX;
  final h = (maxY - minY).abs() < 1 ? 1.0 : maxY - minY;
  final scale = size.width < size.height
      ? size.width / w : size.height / h;
  final ox = -minX * scale;
  final oy = -minY * scale;
  double sx(double x) => ox + x * scale;
  double sy(double y) => oy + y * scale;

  for (final c in cmds) {
    switch (c) {
      case PMoveTo(x: final x, y: final y):
        path.moveTo(sx(x.toDouble()), sy(y.toDouble()));
      case PLineTo(x: final x, y: final y):
        path.lineTo(sx(x.toDouble()), sy(y.toDouble()));
      case PCurveTo(x1: final x1, y1: final y1, x2: final x2, y2: final y2, x: final x, y: final y):
        path.cubicTo(
          sx(x1.toDouble()), sy(y1.toDouble()),
          sx(x2.toDouble()), sy(y2.toDouble()),
          sx(x.toDouble()), sy(y.toDouble()),
        );
      case PQuadTo(x1: final x1, y1: final y1, x: final x, y: final y):
        path.quadraticBezierTo(
          sx(x1.toDouble()), sy(y1.toDouble()),
          sx(x.toDouble()), sy(y.toDouble()),
        );
      case PNurbs(pts: final pts, degree: final degree, knots: final knots):
        _appendNurbs(path, pts, degree, knots, sx, sy);
      case PClose():
        path.close();
    }
  }
  return path;
}

/// De Boor's algorithm: evaluates a NURBS curve at parameter t (0..1) and
/// appends segments to the path. Knots are integer-scaled by 1000.
void _appendNurbs(ui.Path path, List<int> pts, int degree, List<int> knots,
    double Function(double) sx, double Function(double) sy) {
  final n = pts.length ~/ 2;
  if (n < degree + 1 || knots.length < n + degree + 1) return;
  final lastKnot = knots.last.toDouble() / 1000.0;
  const steps = 20;
  for (var i = 0; i <= steps; i++) {
    final t = (i / steps) * lastKnot;
    final x = _deBoor(pts, degree, knots, t, 0);
    final y = _deBoor(pts, degree, knots, t, 1);
    if (i == 0) {
      path.moveTo(sx(x), sy(y));
    } else {
      path.lineTo(sx(x), sy(y));
    }
  }
}

double _deBoor(List<int> pts, int degree, List<int> knots, double t, int coord) {
  final n = pts.length ~/ 2;
  // Find the knot span.
  var span = degree;
  for (var i = degree; i < n; i++) {
    if (t >= knots[i] / 1000.0) span = i;
  }
  // Initialize d.
  final d = <double>[];
  for (var j = 0; j <= degree; j++) {
    final idx = (span - degree + j);
    if (idx >= 0 && idx < n) {
      d.add(pts[idx * 2 + coord].toDouble());
    } else {
      d.add(0);
    }
  }
  // De Boor recursion.
  for (var r = 1; r <= degree; r++) {
    for (var j = degree; j >= r; j--) {
      final i = span - degree + j;
      final denom = (knots[i + degree - r + 1] - knots[i]);
      final alpha = denom == 0 ? 0.0 :
          (t - knots[i] / 1000.0) / (denom / 1000.0);
      d[j] = (1.0 - alpha) * d[j - 1] + alpha * d[j];
    }
  }
  return d[degree];
}

/// Page transition animation for [NScreen]. When the selected screen changes,
/// the old content fades out and the new content fades in with a subtle slide —
/// the smooth navigation that makes multi-screen generated apps feel polished.
class _AnimatedScreen extends StatefulWidget {
  final String screenId;
  final Widget child;

  const _AnimatedScreen({required this.screenId, required this.child});

  @override
  State<_AnimatedScreen> createState() => _AnimatedScreenState();
}

class _AnimatedScreenState extends State<_AnimatedScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  String _prevScreenId = '';

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
    );
    _offset = Tween<Offset>(
      begin: const Offset(0.025, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
    );
    _prevScreenId = widget.screenId;
    _c.forward();
  }

  @override
  void didUpdateWidget(_AnimatedScreen old) {
    super.didUpdateWidget(old);
    if (old.screenId != widget.screenId) {
      _prevScreenId = widget.screenId;
      _c.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}

