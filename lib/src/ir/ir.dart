// The Valoric IR — a closed algebra. Every enum here is either a fixed set of
// words (Dir, Cols, …) or a sealed sum whose cases carry a payload (Ty, Val,
// Expr, Fn, ActionData, NodeKind, …). The cases are closed: a document cannot
// name a kind the compiler does not know, and a switch that forgets a case fails
// to compile. That exhaustiveness IS the kernel — it is the difference between
// a compiler and a generator. Faithful port of kernel/ir/Ir.hx.
//
// Core formula: state = fold(ledger). An App is immutable data; a runtime folds
// expression evaluation over it. No object holds hidden state.

import '../canonical/json_value.dart';
import '../scale/style.dart';

// [a-z][a-z0-9-]{0,63}; unique per tree. A distinct type would only ever be
// compared for equality with its own kind, so a typedef keeps the surface lean.
typedef NodeId = String;

// same charset, separate namespace, unique per app
typedef CellId = String;

enum Dir { dh, dv }

// Closed column count: the grid's only integer comes from the enum, never from
// the document.
enum Cols { c2, c3, c4, c6 }

// names ARE the ds tokens.json space ranks
enum SpaceRank { micro, inline, within, groupPad, between, sections, page }

enum Ord { up, down }

enum Bin { bAdd, bSub, bMul, bDiv, bMod }

enum Slot { sText, sLabel }

// What a node is, as one parameter over a closed nine-word domain. The kind
// says how a node behaves; the role says what part it plays, which is what a
// target reads to answer a semantic element instead of a bare div. rNone is the
// default and Ser omits it.
enum Role { rHead, rSub, rBody, rNote, rNav, rItem, rMedia, rVal, rNone }

enum Gate { g1Shape, g2Graph }

// ---------------------------------------------------------------------------
// Sealed algebras (payload-carrying sums). Each is a sealed class so every
// switch over it is exhaustive at compile time.
// ---------------------------------------------------------------------------

sealed class Ty {
  const Ty();
}

class TInt extends Ty {
  const TInt();
}

class TStr extends Ty {
  const TStr();
}

class TBool extends Ty {
  const TBool();
}

class TList extends Ty {
  final Ty of;
  const TList(this.of);
}

class TRec extends Ty {
  final List<Field> fields;
  const TRec(this.fields);
}

class Field {
  final String name;
  final Ty ty;
  const Field(this.name, this.ty);

  @override
  bool operator ==(Object other) =>
      other is Field && name == other.name && Ir.eqTy(ty, other.ty);

  @override
  int get hashCode => Object.hash(name, ty);
}

// One place in a value, addressed by identity: an item by its key, a field by
// its name. There is no positional step — a position is not an identity, so an
// address cannot survive a reorder if it is allowed to name one. PRow is
// identity, not position: it names the item the press came from, and is bound
// to that item's key before resolution. Unbound it resolves to none.
sealed class Step {
  const Step();
}

class PKey extends Step {
  final String key;
  const PKey(this.key);
}

class PField extends Step {
  final String name;
  const PField(this.name);
}

class PRow extends Step {
  const PRow();
}

// An expression is closed and recursive: a literal written into the document, a
// cell read at evaluation time, a field of the enclosing repeater's item, an
// operator over two expressions, or a λ applied to one.
sealed class Expr {
  const Expr();
}

class XLit extends Expr {
  final Val value;
  const XLit(this.value);
}

class XCell extends Expr {
  final String cell;
  const XCell(this.cell);
}

class XField extends Expr {
  final String name;
  const XField(this.name);
}

class XBin extends Expr {
  final Bin op;
  final Expr left;
  final Expr right;
  const XBin(this.op, this.left, this.right);
}

class XFn extends Expr {
  final Fn fn;
  final Expr of;
  const XFn(this.fn, this.of);
}

// field == to. One comparator: a filter tests identity of a field against an
// expression, and the field's type decides what equality means.
class Pred {
  final String field;
  final Expr to;
  const Pred(this.field, this.to);
}

// The λs. The collection λs (FSort, FFilter, FProject) carry a payload, so they
// have no single-word wire form: readFn refuses them. filter is reachable from a
// parsed document via its {fn,of,field,to} payload form (parse._readExpr); sort and
// project remain reachable only from a built App, which is what the typing rules
// are stated over.
sealed class Fn {
  const Fn();
}

class FIdStr extends Fn {
  const FIdStr();
}

class FUpper extends Fn {
  const FUpper();
}

class FShowInt extends Fn {
  const FShowInt();
}

class FShowBool extends Fn {
  const FShowBool();
}

class FReadInt extends Fn {
  const FReadInt();
}

class FCount extends Fn {
  const FCount();
}

class FProject extends Fn {
  final String field;
  const FProject(this.field);
}

class FSort extends Fn {
  final String field;
  final Ord dir;
  const FSort(this.field, this.dir);
}

class FFilter extends Fn {
  final Pred pred;
  const FFilter(this.pred);
}

class FSum extends Fn {
  final String field;
  const FSum(this.field);
}

class FIsEmpty extends Fn {
  const FIsEmpty();
}

// payload carries its own type: a mismatched Val is unrepresentable
sealed class Val {
  const Val();
}

class VInt extends Val {
  final int value;
  const VInt(this.value);

  @override
  bool operator ==(Object other) => other is VInt && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

class VStr extends Val {
  final String value;
  const VStr(this.value);

  @override
  bool operator ==(Object other) => other is VStr && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

class VBool extends Val {
  final bool value;
  const VBool(this.value);

  @override
  bool operator ==(Object other) => other is VBool && value == other.value;

  @override
  int get hashCode => value.hashCode;
}

class VList extends Val {
  final Ty of;
  final List<Val> items;
  const VList(this.of, this.items);

  @override
  bool operator ==(Object other) =>
      other is VList && of == other.of && _listEquals(items, other.items);

  @override
  int get hashCode => Object.hash(of, Object.hashAll(items));
}

class VRec extends Val {
  final Map<String, Val> fields;
  const VRec(this.fields);

  @override
  bool operator ==(Object other) =>
      other is VRec && _mapEquals(fields, other.fields);

  @override
  int get hashCode => Object.hashAll(fields.entries.map((e) => Object.hash(e.key, e.value)));
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}

class Path {
  final String root;
  final List<Step> steps;
  const Path(this.root, this.steps);
}

sealed class Source {
  const Source();
}

class SCell extends Source {
  final String id;
  const SCell(this.id);
}

class SField extends Source {
  final String name;
  const SField(this.name);
}

// One built field of an appended record: its name, and where its value comes
// from at press time.
class AField {
  final String name;
  final Expr from;
  const AField(this.name, this.from);
}

// A payload is a literal only where nothing else could be meant. Append builds
// its record from operands, drop names its row by one, and toggle flips a bool
// at a path — so "add what was typed" and "drop this row" are sayable.
sealed class ActionData {
  const ActionData();
}

class ASet extends ActionData {
  final String cell;
  final Val to;
  const ASet(this.cell, this.to);
}

class AToggle extends ActionData {
  final Path path;
  const AToggle(this.path);
}

class AIncr extends ActionData {
  final String cell;
  const AIncr(this.cell);
}

class AAppend extends ActionData {
  final String list;
  final String seq;
  final List<AField> fields;
  const AAppend(this.list, this.seq, this.fields);
}

class ADrop extends ActionData {
  final String list;
  final Expr key;
  const ADrop(this.list, this.key);
}

class APatch extends ActionData {
  final Path path;
  final Val to;
  const APatch(this.path, this.to);
}

class AMove extends ActionData {
  final String from;
  final String to;
  final String key;
  final String? before;
  const AMove(this.from, this.to, this.key, this.before);
}

/// Optimistic retry: wraps [inner] and retries up to [maxAttempts] times with
/// exponential backoff on SRefusal. Backoff delay = baseDelayMs * 2^attempt.
/// Composes with any action (set, append, patch, move) without modifying it.
class ARetry extends ActionData {
  final ActionData inner;
  final int maxAttempts;
  final int baseDelayMs;
  const ARetry(this.inner, this.maxAttempts, this.baseDelayMs);
}

// A child with a stable identity, a fractional position for ordering, and a node
// kind. pos is a base-62 fraction between neighbours — only the moved child's
// pos changes on reorder. role lives here as well as on Node: a stack's kids are
// ChildEntry, so a role on Node alone could not reach a list item. x/y are
// optional absolute coordinates (lattice-quantised); when both are set the child
// is placed at parentOrigin + (x,y) and removed from flex flow (Figma
// absolute-placement semantics); when either is null the child lays out by pos.
class ChildEntry {
  final String id;
  final String pos;
  final NodeKind k;
  final Style style;
  final Role role;
  final int? x;
  final int? y;

  const ChildEntry(this.id, this.pos, this.k,
      {this.style = const Style(), this.role = Role.rNone, this.x, this.y});
}

sealed class NodeKind {
  const NodeKind();
}

class NStack extends NodeKind {
  final Dir dir;
  final SpaceRank gap;
  final List<ChildEntry> kids;
  const NStack(this.dir, this.gap, this.kids);
}

class NText extends NodeKind {
  final String content;
  const NText(this.content);
}

class NButton extends NodeKind {
  final String label;
  final ActionData act;
  const NButton(this.label, this.act);
}

class NInput extends NodeKind {
  final String cell;
  final String placeholder;
  const NInput(this.cell, this.placeholder);
}

class NEach extends NodeKind {
  final String src;
  final List<ChildEntry> kids;
  /// Optional offset (start index) for windowed rendering. Null = 0.
  final Expr? offset;
  /// Optional limit (max items) for windowed rendering. Null = all items.
  final Expr? limit;
  const NEach(this.src, this.kids, {this.offset, this.limit});
}

class NImg extends NodeKind {
  final String src;
  final String alt;
  const NImg(this.src, this.alt);
}

class NGrid extends NodeKind {
  final Cols cols;
  final SpaceRank gap;
  final List<ChildEntry> kids;
  const NGrid(this.cols, this.gap, this.kids);
}

// Router. kids are the screens in fractional order; a screen's route name is its
// ChildEntry.id. at names a TStr cell holding the id of the screen shown.
class NScreen extends NodeKind {
  final String at;
  final List<ChildEntry> kids;
  const NScreen(this.at, this.kids);
}

/// A vector path — the geometry primitive for precision design. Built from a
/// sequence of path commands (moveTo, lineTo, curveTo, NURBS) that reference
/// integer lattice coordinates. NURBS curves are stored as control points +
/// degree + integer-scaled knot vector; evaluation (De Boor) happens at render
/// time in the emit target. This is the substrate for linear interpolation and
/// NURBS geometry: a path can animate its control points via cells, and the
/// emit target evaluates the curve at any precision.
class NPath extends NodeKind {
  final List<PathCmd> cmds;
  const NPath(this.cmds);
}

/// Conditional rendering: renders [kids] when [predicate] evaluates to true,
/// renders [SizedBox.shrink()] (nothing) when false. The predicate must be
/// a cell reference holding VBool — gate 1 enforces this. Composes with
/// every parent (Stack, Grid, Each, Screen) because it's just another child
/// whose visibility is data-driven.
class NIf extends NodeKind {
  final String predicate;
  final List<ChildEntry> kids;
  const NIf(this.predicate, this.kids);
}

/// One command in a vector path. Coordinates are lattice-quantised integers;
/// the emit target scales them to device space. Closed-algebra: every switch
/// over PathCmd is exhaustive at compile time.
sealed class PathCmd {
  const PathCmd();
}

class PMoveTo extends PathCmd {
  final int x;
  final int y;
  const PMoveTo(this.x, this.y);
}

class PLineTo extends PathCmd {
  final int x;
  final int y;
  const PLineTo(this.x, this.y);
}

/// Cubic Bézier curve: two control points + end point.
class PCurveTo extends PathCmd {
  final int x1;
  final int y1;
  final int x2;
  final int y2;
  final int x;
  final int y;
  const PCurveTo(this.x1, this.y1, this.x2, this.y2, this.x, this.y);
}

/// Quadratic Bézier curve: one control point + end point.
class PQuadTo extends PathCmd {
  final int x1;
  final int y1;
  final int x;
  final int y;
  const PQuadTo(this.x1, this.y1, this.x, this.y);
}

/// NURBS curve segment. Control points are (x, y) integer pairs; [degree] is
/// the curve degree (2 = quadratic, 3 = cubic); [knots] is the knot vector
/// scaled by 1000 (so 0–1000 represents the 0.0–1.0 parameter range). De Boor's
/// algorithm evaluates at render time.
class PNurbs extends PathCmd {
  final List<int> pts; // flat: [x0,y0, x1,y1, ...]
  final int degree;
  final List<int> knots; // scaled by 1000
  const PNurbs(this.pts, this.degree, this.knots);
}

/// Close the current sub-path.
class PClose extends PathCmd {
  const PClose();
}

// Configuration for a live cell: an external stream binding. The evaluator
// never subscribes — the caller owns the subscription and pulses with a Write
// when data arrives. [parser] is an optional expression to transform incoming
// data before the write (defaults to identity for str cells, or VInt(0) for int).
class LiveConfig {
  final String uri;
  final Expr? parser;
  const LiveConfig(this.uri, this.parser);
}

// A cell states exactly one origin: an init value written into the document, an
// expression it is derived from, or a live stream binding. All three seats are
// nullable and gate 1 refuses any combination that is not exactly one.
class Cell {
  final String id;
  final Ty ty;
  final Val? init;
  final Expr? from;
  final LiveConfig? live;

  const Cell(this.id, this.ty, {this.init, this.from, this.live});
}

class EdgeData {
  final Source src;
  final Fn fn;
  final String dst;
  final Slot slot;
  const EdgeData(this.src, this.fn, this.dst, this.slot);
}

class Node {
  final String id;
  final NodeKind k;
  final Style style;
  final Role role;

  const Node(this.id, this.k, {this.style = const Style(), this.role = Role.rNone});
}

class App {
  final int v; // schema version; exactly 0
  final List<Cell> cells;
  final List<EdgeData> edges;
  final Node root;
  // Time is a value the document names, never a service the runtime owns: one
  // TInt cell holds elapsed milliseconds and the caller supplies every delta.
  final String? clock;
  // Architecture metadata for project export. The canvas renderer ignores it;
  // the project emitter reads it. Optional + default-null so old documents with
  // no annotation keep their existing meaning.
  final Architecture? architecture;

  const App(this.v, this.cells, this.edges, this.root, {this.clock, this.architecture});
}

/// A single architecture decision for one feature within the generated app —
/// which state pattern backs it and why. Part of the optional [Architecture]
/// annotation the project emitter consumes (see project_emitter.dart).
class PatternRef {
  final String feature;
  final String pattern;
  final String reason;
  const PatternRef({required this.feature, required this.pattern, required this.reason});

  JsonObject toJsonValue() => JsonObject({
        'feature': JString(feature),
        'pattern': JString(pattern),
        'reason': JString(reason),
      });
}

/// The optional architecture annotation on an [App]. Carries the primary state
/// pattern, the per-feature [PatternRef] decisions, and the resulting package
/// list. Default-null on [App]; when null the project emitter defaults every
/// feature to Riverpod (the composition algorithm's default).
class Architecture {
  final String primary;
  final List<PatternRef> patterns;
  final List<String> packages;
  const Architecture({required this.primary, required this.patterns, required this.packages});

  JsonObject toJsonValue() => JsonObject({
        'primary': JString(primary),
        'patterns': JArray([for (final p in patterns) p.toJsonValue()]),
        'packages': JArray([for (final s in packages) JString(s)]),
      });
}

class Refusal {
  final Gate gate;
  final String path;
  final String msg;
  const Refusal(this.gate, this.path, this.msg);
  String render() => '$path: $msg';
}

sealed class Parsed {
  const Parsed();
}

class PApp extends Parsed {
  final App app;
  const PApp(this.app);
}

class PRefusal extends Parsed {
  final Refusal refusal;
  const PRefusal(this.refusal);
}

// A λ typed against one input: an output type, or the reason it cannot apply.
sealed class Checked {
  const Checked();
}

class COk extends Checked {
  final Ty ty;
  const COk(this.ty);
}

class CRefusal extends Checked {
  final String msg;
  const CRefusal(this.msg);
}

typedef Proposer = String Function(String, Refusal);

sealed class Repaired {
  const Repaired();
}

class RApp extends Repaired {
  final App app;
  final int attempts;
  const RApp(this.app, this.attempts);
}

class RTrail extends Repaired {
  final List<Refusal> trail;
  const RTrail(this.trail);
}

// The repair loop's carried state.
class Mend {
  final String cur;
  final List<Refusal> trail;
  final int tries;
  const Mend(this.cur, this.trail, this.tries);
}

sealed class Turn {
  const Turn();
}

class TDone extends Turn {
  final Repaired r;
  const TDone(this.r);
}

class TAsk extends Turn {
  final String bytes;
  final Refusal why;
  final Mend at;
  const TAsk(this.bytes, this.why, this.at);
}

sealed class Answer {
  const Answer();
}

class ABytes extends Answer {
  final String bytes;
  const ABytes(this.bytes);
}

class ANo extends Answer {
  final Refusal why;
  const ANo(this.why);
}

typedef Asker = void Function(String, Refusal, void Function(Answer));

// ---------------------------------------------------------------------------
// The Ir class: the closed λ-set (check/apply/bin/eval) and the read/copy/resolve
// machinery. Every method is static and total; none mutates, none throws except
// to name a gate-2 refusal that a well-typed document can never reach.
// ---------------------------------------------------------------------------
class Ir {
  // A λ's output type is a function of its input type, so a fixed signature
  // cannot state it. check answers for every Fn against every Ty and never
  // throws. A refusal names the shape wanted; the gate that calls it appends the
  // source cell and the type found there.
  static Checked check(Fn f, Ty inn) => switch (f) {
        FIdStr() || FUpper() =>
          Ir.eqTy(inn, const TStr()) ? const COk(TStr()) : wants(f, const TStr()),
        FShowInt() =>
          Ir.eqTy(inn, const TInt()) ? const COk(TStr()) : wants(f, const TInt()),
        FShowBool() =>
          Ir.eqTy(inn, const TBool()) ? const COk(TStr()) : wants(f, const TBool()),
        FReadInt() =>
          Ir.eqTy(inn, const TStr()) ? const COk(TInt()) : wants(f, const TStr()),
        FCount() => switch (inn) {
          TList() => const COk(TInt()),
          TInt() || TStr() || TBool() || TRec() =>
            const CRefusal('count wants a list source'),
        },
        FProject(:final field) => switch (elemFields(inn)) {
          null => const CRefusal('project wants a list of records source'),
          final fs => switch (fieldTy(fs, field)) {
            null => CRefusal(
                'project "$field" is absent, the record carries ${fieldNames(fs)}'),
            final t => COk(TList(t)),
          },
        },
        FSort(field: final field) => switch (elemFields(inn)) {
          null => const CRefusal('sort wants a list of records source'),
          final fs => switch (fieldTy(fs, field)) {
            null => CRefusal(
                'sort "$field" is absent, the record carries ${fieldNames(fs)}'),
            final t => scalar(t)
                ? COk(inn)
                : CRefusal(
                    'sort "$field" is ${tyName(t)}, sort wants a scalar field'),
          },
        },
        FFilter(:final pred) => switch (elemFields(inn)) {
          null => const CRefusal('filter wants a list of records source'),
          final fs => switch (fieldTy(fs, pred.field)) {
            null => CRefusal(
                'filter "${pred.field}" is absent, the record carries ${fieldNames(fs)}'),
            final t => switch (pred.to) {
              XCell() || XField() || XBin() || XFn() => COk(inn),
              XLit(:final value) => Ir.eqTy(tyOf(value), t)
                  ? COk(inn)
                  : CRefusal(
                      'filter "${pred.field}" is ${tyName(t)}, the literal holds ${tyName(tyOf(value))}'),
            },
          },
        },
        FSum(:final field) => switch (elemFields(inn)) {
          null => const CRefusal('sum wants a list of records source'),
          final fs => switch (fieldTy(fs, field)) {
            null => CRefusal(
                'sum "$field" is absent, the record carries ${fieldNames(fs)}'),
            final t => Ir.eqTy(t, const TInt())
                ? const COk(TInt())
                : CRefusal('sum "$field" is ${tyName(t)}, sum wants an int field'),
          },
        },
        FIsEmpty() => switch (inn) {
          TList() => const COk(TBool()),
          TInt() || TStr() || TBool() || TRec() =>
            const CRefusal('is-empty wants a list source'),
        },
      };

  static Checked wants(Fn f, Ty t) =>
      CRefusal('${fnName(f)} wants ${aTy(t)} source');

  // What a λ computes, stated once. Total over every wire-form λ: count is named
  // by fns/readFn and typed by check, so a derived cell can hold one and apply
  // must compute it. sort/project have no wire word but a built document reaches
  // them the same way. filter alone is answered by eval one layer out, so no
  // well-typed document ever reaches its branch.
  static Val apply(Fn f, Val v) => switch ((f, v)) {
        (FIdStr(), VStr(value: final s)) => VStr(s),
        (FUpper(), VStr(value: final s)) => VStr(s.toUpperCase()),
        (FShowInt(), VInt(value: final i)) => VStr(i.toString()),
        (FShowBool(), VBool(value: final b)) => VStr(b ? 'true' : 'false'),
        (FReadInt(), VStr(value: final s)) => VInt(readInt(s)),
        (FCount(), VList(items: final items)) => VInt(items.length),
        (FIsEmpty(), VList(items: final items)) => VBool(items.isEmpty),
        (FSort(field: final field, dir: final dir), VList(of: final of, items: final items)) =>
          VList(of, sortItems(items, field, dir)),
        (FProject(field: final field), VList(of: TRec(fields: final fs), items: final items)) =>
          switch (fieldTy(fs, field)) {
            null =>
              throw 'gate 2 admitted project "$field" on a record without it',
            final t => VList(
                t, [for (final it in items) fieldOf(it, field) ?? zero(t)]),
          },
        (FSum(field: final field), VList(of: TRec(), items: final items)) => VInt(
            items.fold<int>(0, (acc, it) => acc + ((fieldOf(it, field) as VInt?)?.value ?? 0))),
        (FIdStr() ||
                FUpper() ||
                FShowInt() ||
                FShowBool() ||
                FReadInt() ||
                FCount() ||
                FSort() ||
                FProject() ||
                FSum() ||
                FIsEmpty(),
            _) =>
          throw 'gate 2 admitted an ill-typed edge: ${fnName(f)} on ${tyName(tyOf(v))}',
        (FFilter(), _) => throw 'gate 2 admitted ${fnName(f)} into a slot',
      };

  // Written by hand: Std.parseInt's accepted forms differ across targets (0x
  // prefixes, leading whitespace), and a boundary that reads differently is a
  // byte-parity defect. Accepted: one optional leading "-" then one or more
  // ASCII digits and nothing else. Every other str is 0.
  static int readInt(String s) {
    final neg = s.isNotEmpty && s.codeUnitAt(0) == 0x2D;
    var i = neg ? 1 : 0;
    if (i >= s.length) return 0;
    var n = 0.0;
    while (i < s.length) {
      final c = s.codeUnitAt(i);
      if (c < 48 || c > 57) return 0;
      // Capped past the int range so the mantissa stays exact on both targets;
      // clamp saturates from here.
      if (n < 4294967296.0) n = n * 10 + (c - 48);
      i++;
    }
    return clamp(neg ? -n : n);
  }

  // ignore: constant_identifier_names
  static const int INT_MAX = 2147483647;
  // ignore: constant_identifier_names
  static const int INT_MIN = -2147483647 - 1;

  // Arithmetic is computed in double and clamped here: a 31x31-bit product is
  // exact in a 53-bit mantissa on both targets, which makes the clamp the same
  // arithmetic everywhere.
  static int clamp(double n) {
    if (n >= INT_MAX) return INT_MAX;
    if (n <= INT_MIN) return INT_MIN;
    return n.toInt();
  }

  // Every cell an expression reads, in encounter order. Stated once because a
  // dependency set that disagrees with eval is a stale frame: a filter's
  // predicate reads cells too, so it belongs to the set that decides both the
  // topological order and the cycle refusal.
  static List<String> exprCells(Expr x) => switch (x) {
        XLit() || XField() => const [],
        XCell(:final cell) => [cell],
        XBin(:final left, :final right) =>
          [...exprCells(left), ...exprCells(right)],
        XFn(:final fn, :final of) => switch (fn) {
          FFilter(:final pred) => [...exprCells(of), ...exprCells(pred.to)],
          _ => exprCells(of),
        },
      };

  // An expression is read against the caller's world: the two lookups belong to
  // whoever holds the cell table and knows the enclosing row, so the derived
  // pass and the press path share one evaluator.
  static Val eval(
          Expr x, Val Function(String) cellLookup, Val Function(String) fieldLookup) =>
      switch (x) {
        XLit(:final value) => value,
        XCell(:final cell) => cellLookup(cell),
        XField(:final name) => fieldLookup(name),
        XBin(:final op, :final left, :final right) =>
          bin(op, eval(left, cellLookup, fieldLookup),
              eval(right, cellLookup, fieldLookup)),
        XFn(:final fn, :final of) => switch (fn) {
          FFilter(:final pred) => switch (eval(of, cellLookup, fieldLookup)) {
            VList(of: final of, items: final items) => VList(
                of,
                keepItems(
                    items, pred.field, eval(pred.to, cellLookup, fieldLookup))),
            final v => throw 'gate 2 admitted filter on ${tyName(tyOf(v))}',
          },
          _ => apply(fn, eval(of, cellLookup, fieldLookup)),
        },
      };

  // Total over every int pair: / truncates toward zero, % takes the sign of its
  // left operand, and a zero right operand answers 0 in both rather than
  // reaching a target's trap. + alone also concatenates, left then right.
  // Bin values are constant patterns (no parens): a simple enum.
  static Val bin(Bin op, Val l, Val r) => switch ((op, l, r)) {
        (Bin.bAdd, VStr(value: final a), VStr(value: final b)) => VStr(a + b),
        (Bin.bAdd, VInt(value: final a), VInt(value: final b)) =>
          VInt(clamp(wide(a) + b)),
        (Bin.bSub, VInt(value: final a), VInt(value: final b)) =>
          VInt(clamp(wide(a) - b)),
        (Bin.bMul, VInt(value: final a), VInt(value: final b)) =>
          VInt(clamp(wide(a) * b)),
        (Bin.bDiv, VInt(value: final a), VInt(value: final b)) =>
          VInt(b == 0 ? 0 : clamp(wide(a) / b)),
        (Bin.bMod, VInt(value: final a), VInt(value: final b)) =>
          VInt(b == 0 ? 0 : clamp(rem(wide(a), wide(b)))),
        (Bin.bAdd || Bin.bSub || Bin.bMul || Bin.bDiv || Bin.bMod, _, _) =>
          throw 'gate 2 admitted ${binName(op)} on ${tyName(tyOf(l))} and ${tyName(tyOf(r))}',
      };

  // Widening must be an arithmetic one: multiplying by 1.0 promotes on every
  // target without converting the Int representation.
  static double wide(int i) => i * 1.0;

  // The remainder of a division truncated toward zero, so the sign follows the
  // left operand. Float end to end: INT_MIN / -1 overflows an Int quotient on
  // the way to the remainder.
  static double rem(double a, double b) {
    final q = a / b;
    return a - b * (q < 0 ? q.ceilToDouble() : q.floorToDouble());
  }

  static String aTy(Ty t) => switch (t) {
        TInt() => 'an int',
        TStr() => 'a str',
        TBool() => 'a bool',
        TList() => 'a list',
        TRec() => 'a record',
      };

  static bool scalar(Ty t) => switch (t) {
        TInt() || TStr() || TBool() => true,
        TList() || TRec() => false,
      };

  // The element record of a list, or none for anything else.
  static List<Field>? elemFields(Ty t) => switch (t) {
        TList(of: TRec(fields: final fields)) => fields,
        TInt() || TStr() || TBool() || TList() || TRec() => null,
      };

  static Ty? fieldTy(List<Field> fs, String name) {
    for (final f in fs) {
      if (f.name == name) return f.ty;
    }
    return null;
  }

  static String fieldNames(List<Field> fs) =>
      [for (final f in sortFields(fs)) '"${f.name}"'].join(', ');

  // Order is preserved: a filter removes items and never reorders the rest. The
  // comparison is eqVal, and an absent field matches nothing.
  static List<Val> keepItems(List<Val> items, String field, Val to) {
    final out = <Val>[];
    for (final it in items) {
      final got = fieldOf(it, field);
      if (got != null && eqVal(got, to)) out.add(it);
    }
    return out;
  }

  // Stable by construction: cmpVal is a total order and the authored index
  // breaks every one of its ties, so no two seats ever compare 0 and the
  // permutation is the same whichever algorithm a target's sort happens to be.
  // Order is data.
  static List<Val> sortItems(List<Val> items, String field, Ord dir) {
    final indexed = List.generate(items.length, (i) => (i: i, v: items[i]));
    indexed.sort((a, b) {
      final c = cmpVal(fieldOf(a.v, field), fieldOf(b.v, field));
      if (c == 0) return a.i - b.i;
      return dir == Ord.up ? c : -c;
    });
    return [for (final s in indexed) s.v];
  }

  static Val? fieldOf(Val v, String name) => switch (v) {
        VRec(:final fields) => fields[name],
        VInt() || VStr() || VBool() || VList() => null,
      };

  // A total order over the value space, which is what makes a sort's result a
  // function of the data. The constructor rank orders values whose shapes differ
  // — answering 0 across shapes would be intransitive and two targets would then
  // disagree on a mixed field. An absent field ranks first, before every present
  // value.
  static int cmpVal(Val? a, Val? b) {
    final ra = valRank(a);
    final rb = valRank(b);
    if (ra != rb) return ra < rb ? -1 : 1;
    return switch ((a, b)) {
      (VInt(value: final x), VInt(value: final y)) => x < y ? -1 : (x > y ? 1 : 0),
      (VStr(value: final x), VStr(value: final y)) => _compareUtf8(x, y),
      (VBool(value: final x), VBool(value: final y)) => x == y ? 0 : (x ? 1 : -1),
      (_, _) => 0,
    };
  }

  static int valRank(Val? v) {
    if (v == null) return 0;
    return switch (v) {
      VBool() => 1,
      VInt() => 2,
      VStr() => 3,
      VList() => 4,
      VRec() => 5,
    };
  }

  static Ty slotTy(Slot s) => switch (s) {
        Slot.sText || Slot.sLabel => const TStr(),
      };

  // Structural equality over types. Field order is not meaning: both sides are
  // sorted before comparison. Recursion terminates at MAX_DEPTH, which gate 1
  // has already enforced.
  static bool eqTy(Ty a, Ty b) => switch ((a, b)) {
        (TInt(), TInt()) || (TStr(), TStr()) || (TBool(), TBool()) => true,
        (TList(of: final x), TList(of: final y)) => eqTy(x, y),
        (TRec(fields: final fx), TRec(fields: final fy)) =>
          fx.length == fy.length && _fieldsEq(fx, fy),
        (_, _) => false,
      };

  static bool _fieldsEq(List<Field> fx, List<Field> fy) {
    final sx = sortFields(fx);
    final sy = sortFields(fy);
    for (var i = 0; i < sx.length; i++) {
      if (sx[i].name != sy[i].name || !eqTy(sx[i].ty, sy[i].ty)) return false;
    }
    return true;
  }

  // Structural equality over values, the counterpart of eqTy. Depth is bounded by
  // MAX_DEPTH, the same bound gate 1 enforces on the type a value conforms to.
  static bool eqVal(Val? a, Val? b) {
    if (a == null || b == null) return a == b;
    return _eqAt(a, b, 0);
  }

  static bool _eqAt(Val a, Val b, int d) {
    switch ((a, b)) {
      case (VInt(value: final x), VInt(value: final y)):
        return x == y;
      case (VStr(value: final x), VStr(value: final y)):
        return x == y;
      case (VBool(value: final x), VBool(value: final y)):
        return x == y;
      case (VList(of: final tx, items: final ix), VList(of: final ty, items: final iy)):
        _bound(d);
        if (!eqTy(tx, ty) || ix.length != iy.length) return false;
        for (var i = 0; i < ix.length; i++) {
          if (!_eqAt(ix[i], iy[i], d + 1)) return false;
        }
        return true;
      case (VRec(fields: final fx), VRec(fields: final fy)):
        _bound(d);
        if (fx.length != fy.length) return false;
        for (final k in fx.keys) {
          final other = fy[k];
          if (other == null || !_eqAt(fx[k]!, other, d + 1)) return false;
        }
        return true;
      case (_, _):
        return false;
    }
  }

  static void _bound(int d) {
    if (d + 1 > MAX_DEPTH) throw 'a value nests past MAX_DEPTH=$MAX_DEPTH';
  }

  static List<Field> sortFields(List<Field> fs) {
    final out = [...fs];
    out.sort((a, b) => a.name.compareTo(b.name));
    return out;
  }

  static Ty tyOf(Val v) => switch (v) {
        VInt() => const TInt(),
        VStr() => const TStr(),
        VBool() => const TBool(),
        VList(:final of) => TList(of),
        VRec(:final fields) => TRec([
          for (final name in fields.keys) Field(name, tyOf(fields[name]!))
        ]..sort((a, b) => a.name.compareTo(b.name))),
      };

  // sText -> nText, sLabel -> nButton
  static bool ownsSlot(NodeKind k, Slot s) => switch ((k, s)) {
        (NText(), Slot.sText) => true,
        (NButton(), Slot.sLabel) => true,
        (NText(), Slot.sLabel) => false,
        (NButton(), Slot.sText) => false,
        (NStack(), _) => false,
        (NInput(), _) => false,
        (NEach(), _) => false,
        (NImg(), _) => false,
        (NGrid(), _) => false,
        (NScreen(), _) => false,
        (NPath(), _) => false,
        (NIf(), _) => false,
      };

  static String kindName(NodeKind k) => switch (k) {
        NStack() => 'stack',
        NText() => 'text',
        NButton() => 'button',
        NInput() => 'input',
        NEach() => 'each',
        NImg() => 'img',
        NGrid() => 'grid',
        NScreen() => 'screen',
        NPath() => 'path',
        NIf() => 'if',
      };

  // The first string a document says, in document order — what a rendering names
  // the creation by when the IR carries no title field.
  static String? firstText(NodeKind k) {
    switch (k) {
      case NText(content: final c):
        return c.isEmpty ? null : c;
      case NStack(kids: final kids) ||
            NEach(kids: final kids) ||
            NGrid(kids: final kids) ||
            NScreen(kids: final kids) || NIf(kids: final kids):
        final sorted = [...kids]..sort((a, b) => a.pos.compareTo(b.pos));
        for (final kid in sorted) {
          final t = firstText(kid.k);
          if (t != null && t.isNotEmpty) return t;
        }
        return null;
      case NButton() || NInput() || NImg() || NPath():
        return null;
    }
  }

  static String colsName(Cols c) => switch (c) {
        Cols.c2 => '2',
        Cols.c3 => '3',
        Cols.c4 => '4',
        Cols.c6 => '6',
      };

  static int colsCount(Cols c) => switch (c) {
        Cols.c2 => 2,
        Cols.c3 => 3,
        Cols.c4 => 4,
        Cols.c6 => 6,
      };

  static Cols? readCols(String s) => switch (s) {
        '2' => Cols.c2,
        '3' => Cols.c3,
        '4' => Cols.c4,
        '6' => Cols.c6,
        _ => null,
      };

  static String dirName(Dir d) => switch (d) {
        Dir.dh => 'h',
        Dir.dv => 'v',
      };

  static String rankName(SpaceRank r) => switch (r) {
        SpaceRank.micro => 'micro',
        SpaceRank.inline => 'inline',
        SpaceRank.within => 'within-group',
        SpaceRank.groupPad => 'group-pad',
        SpaceRank.between => 'between-groups',
        SpaceRank.sections => 'between-sections',
        SpaceRank.page => 'page',
      };

  static String tyName(Ty t) => switch (t) {
        TInt() => 'int',
        TStr() => 'str',
        TBool() => 'bool',
        TList() => 'list',
        TRec() => 'rec',
      };

  // Resolution is a lookup, not a search: a step that names nothing yields none
  // and stops. No step names a position, so no position is ever substituted for
  // an absent key — an address means the same item or nothing.
  static Val? resolve(Val v, List<Step> steps) {
    Val? cur = v;
    for (final s in steps) {
      if (cur == null) return null;
      cur = step(cur, s);
    }
    return cur;
  }

  static Val? step(Val v, Step s) {
    switch ((v, s)) {
      case (VList(items: final items), PKey(key: final key)):
        Val? hit;
        for (final it in items) {
          if (it is VRec) {
            final f = it.fields['key'];
            if (f is VStr && f.value == key && hit == null) hit = it;
          }
        }
        return hit;
      case (VRec(fields: final fields), PField(name: final name)):
        return fields[name];
      case (_, _):
        return null;
    }
  }

  // Rebuilds a value with one place replaced, sharing nothing it changed and
  // copying nothing it did not. None when the path does not resolve, so a caller
  // can refuse instead of writing a hole.
  static Val? patchIn(Val v, List<Step> steps, Val to) {
    if (steps.isEmpty) return to;
    final rest = steps.sublist(1);
    switch ((v, steps[0])) {
      case (VList(of: final of, items: final items), PKey(key: final k)):
        final out = <Val>[];
        var hit = false;
        for (final it in items) {
          final mine = !hit &&
              it is VRec &&
              it.fields['key'] is VStr &&
              (it.fields['key'] as VStr).value == k;
          if (mine) {
            final sub = patchIn(it, rest, to);
            if (sub == null) return null;
            hit = true;
            out.add(sub);
          } else {
            out.add(it);
          }
        }
        return hit ? VList(of, out) : null;
      case (VRec(fields: final fields), PField(name: final name)):
        if (!fields.containsKey(name)) return null;
        final sub = patchIn(fields[name]!, rest, to);
        if (sub == null) return null;
        final m = <String, Val>{...fields}..[name] = sub;
        return VRec(m);
      case (_, _):
        return null;
    }
  }

  // The value a type starts at, so a consumed source returns to its origin.
  static Val zero(Ty t) => switch (t) {
        TInt() => const VInt(0),
        TStr() => const VStr(''),
        TBool() => const VBool(false),
        TList(:final of) => VList(of, const []),
        TRec(:final fields) => VRec({for (final f in fields) f.name: zero(f.ty)}),
      };

  // A path is resolved against a pressed row by naming that row's key; an
  // unbound PRow reaches step() and resolves to none.
  static Path bindRow(Path p, String? row) {
    if (row == null) return p;
    return Path(p.root, [for (final s in p.steps) s is PRow ? PKey(row) : s]);
  }

  static String stepName(Step s) => switch (s) {
        PKey(:final key) => 'key "$key"',
        PField(:final name) => 'field "$name"',
        PRow() => 'this row',
      };

  static String fnName(Fn f) => switch (f) {
        FIdStr() => 'id-str',
        FUpper() => 'upper',
        FShowInt() => 'show-int',
        FShowBool() => 'show-bool',
        FReadInt() => 'read-int',
        FCount() => 'count',
        FProject() => 'project',
        FSort() => 'sort',
        FFilter() => 'filter',
        FSum() => 'sum',
        FIsEmpty() => 'is-empty',
      };

  static String slotName(Slot s) => switch (s) {
        Slot.sText => 'text',
        Slot.sLabel => 'label',
      };

  static String actName(ActionData a) => switch (a) {
        ASet() => 'set',
        AToggle() => 'toggle',
        AIncr() => 'incr',
        AAppend() => 'append',
        ADrop() => 'drop',
        APatch() => 'patch',
        AMove() => 'move',
        ARetry() => 'retry',
      };

  static Dir? readDir(String s) => switch (s) {
        'h' => Dir.dh,
        'v' => Dir.dv,
        _ => null,
      };

  static SpaceRank? readRank(String s) => switch (s) {
        'micro' => SpaceRank.micro,
        'inline' => SpaceRank.inline,
        'within-group' => SpaceRank.within,
        'group-pad' => SpaceRank.groupPad,
        'between-groups' => SpaceRank.between,
        'between-sections' => SpaceRank.sections,
        'page' => SpaceRank.page,
        _ => null,
      };

  static Ty? readTy(String s) => switch (s) {
        'int' => const TInt(),
        'str' => const TStr(),
        'bool' => const TBool(),
        _ => null,
      };

  static Fn? readFn(String s) => switch (s) {
        'id-str' => const FIdStr(),
        'upper' => const FUpper(),
        'show-int' => const FShowInt(),
        'show-bool' => const FShowBool(),
        'read-int' => const FReadInt(),
        'count' => const FCount(),
        'is-empty' => const FIsEmpty(),
        _ => null,
      };

  static String binName(Bin b) => switch (b) {
        Bin.bAdd => '+',
        Bin.bSub => '-',
        Bin.bMul => '*',
        Bin.bDiv => '/',
        Bin.bMod => '%',
      };

  static Bin? readBin(String s) => switch (s) {
        '+' => Bin.bAdd,
        '-' => Bin.bSub,
        '*' => Bin.bMul,
        '/' => Bin.bDiv,
        '%' => Bin.bMod,
        _ => null,
      };

  static Slot? readSlot(String s) => switch (s) {
        'text' => Slot.sText,
        'label' => Slot.sLabel,
        _ => null,
      };

  static String roleName(Role r) => switch (r) {
        Role.rHead => 'head',
        Role.rSub => 'sub',
        Role.rBody => 'body',
        Role.rNote => 'note',
        Role.rNav => 'nav',
        Role.rItem => 'item',
        Role.rMedia => 'media',
        Role.rVal => 'val',
        Role.rNone => 'none',
      };

  static Role? readRole(String s) => switch (s) {
        'head' => Role.rHead,
        'sub' => Role.rSub,
        'body' => Role.rBody,
        'note' => Role.rNote,
        'nav' => Role.rNav,
        'item' => Role.rItem,
        'media' => Role.rMedia,
        'val' => Role.rVal,
        'none' => Role.rNone,
        _ => null,
      };

  static const List<Dir> dirs = [Dir.dh, Dir.dv];
  static const List<Role> roles = [
    Role.rHead,
    Role.rSub,
    Role.rBody,
    Role.rNote,
    Role.rNav,
    Role.rItem,
    Role.rMedia,
    Role.rVal,
    Role.rNone,
  ];
  static const List<Cols> cols = [Cols.c2, Cols.c3, Cols.c4, Cols.c6];
  static const List<SpaceRank> ranks = [
    SpaceRank.micro,
    SpaceRank.inline,
    SpaceRank.within,
    SpaceRank.groupPad,
    SpaceRank.between,
    SpaceRank.sections,
    SpaceRank.page,
  ];
  // Scalar types only — composite types (TList, TRec) need JSON object format.
  static const List<Ty> tys = [TInt(), TStr(), TBool()];

  // Depth bound: composite constructors on a root-to-leaf path.
  // ignore: constant_identifier_names
  static const int MAX_DEPTH = 4;
  // The same shape of bound for an expression, counted over XBin and XFn only.
  // ignore: constant_identifier_names
  static const int MAX_EXPR = 8;
  // The λs a document can name: one word each, so readFn round-trips them.
  static const List<Fn> fns = [
    FIdStr(),
    FUpper(),
    FShowInt(),
    FShowBool(),
    FReadInt(),
    FCount(),
    FIsEmpty(),
  ];
  static const List<Bin> bins = [Bin.bAdd, Bin.bSub, Bin.bMul, Bin.bDiv, Bin.bMod];
  static const List<Slot> slots = [Slot.sText, Slot.sLabel];

  // Digits for child positions, index = digit value. The canonical kid sort is
  // byte order, which equals digit order on [0-9A-Za-z] only, so arithmetic runs
  // base 62 and '$'/'_' (whose bytes sort out of digit order) never leave the
  // charset.
  static const String _pos =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz\$_';

  static int _dv(String s, int i) => _pos.indexOf(s[i]);

  // The fractional midpoint: a < mid(a,b) < b at the wider of the two widths.
  static String mid(String a, String b) {
    if (b.isEmpty) return '${a}5';
    if (a.isEmpty) return halve(b);
    final n = a.length > b.length ? a.length : b.length;
    final sum = List<int>.filled(n, 0);
    var carry = 0;
    var i = n - 1;
    while (i >= 0) {
      final t = (i < a.length ? _dv(a, i) : 0) +
          (i < b.length ? _dv(b, i) : 0) +
          carry;
      sum[i] = t % 62;
      carry = t ~/ 62;
      i--;
    }
    final buf = StringBuffer();
    var r = carry;
    for (var j = 0; j < n; j++) {
      final t = r * 62 + sum[j];
      buf.write(_pos[t >> 1]);
      r = t & 1;
    }
    return buf.toString();
  }

  static String halve(String b) {
    final buf = StringBuffer();
    var r = 0;
    for (var i = 0; i < b.length; i++) {
      final t = r * 62 + _dv(b, i);
      buf.write(_pos[t >> 1]);
      r = t & 1;
    }
    return buf.toString();
  }

  // Evenly spaced two-digit positions for every child of a rebalanced parent:
  // one per child, ascending, with room at both edges and between neighbours.
  static List<String> spread(int n) {
    final out = <String>[];
    for (var i = 0; i < n; i++) {
      final v = ((i + 1) * 3844 / (n + 1)).toInt();
      out.add(_pos[v ~/ 62] + _pos[v % 62]);
    }
    return out;
  }

  // Every boundary hands out a deep copy — no internal reference ever escapes.
  static App copyApp(App a) => App(
        a.v,
        a.cells.map(copyCell).toList(),
        a.edges.map(copyEdge).toList(),
        copyNode(a.root),
        clock: a.clock,
      );

  // A rebuild names the one field it changes. Every App rebuild lives here — a
  // structInit literal at a caller's seat drops any field it forgets silently.
  static App withRoot(App a, Node root) => App(
        a.v,
        a.cells.map(copyCell).toList(),
        a.edges.map(copyEdge).toList(),
        copyNode(root),
        clock: a.clock,
        architecture: a.architecture,
      );

  /// Rebuild [a] with a swapped [architecture] annotation. Used by the inspector
  /// pattern-swap (T8): toggling Riverpod↔BLoC re-annotates without regenerating
  /// the whole document, then the emitter re-reads the new pattern.
  static App withArchitecture(App a, Architecture? architecture) => App(
        a.v,
        a.cells.map(copyCell).toList(),
        a.edges.map(copyEdge).toList(),
        copyNode(a.root),
        clock: a.clock,
        architecture: architecture,
      );

  // The sanctioned assembly for a caller that holds every part: parts in, an App
  // out, deep-copied like every other boundary.
  static App app(int v, List<Cell> cells, List<EdgeData> edges, Node root,
          [String? clock]) =>
      App(
        v,
        cells.map(copyCell).toList(),
        edges.map(copyEdge).toList(),
        copyNode(root),
        clock: clock,
      );

  static Cell copyCell(Cell c) => Cell(c.id, c.ty,
      init: c.init == null ? null : copyVal(c.init!),
      from: c.from == null ? null : copyExpr(c.from!),
      live: c.live);

  static EdgeData copyEdge(EdgeData e) => EdgeData(e.src, e.fn, e.dst, e.slot);

  static String edgeSource(EdgeData e) => switch (e.src) {
        SCell(:final id) => id,
        SField(:final name) => name,
      };

  static String scopeId(String id, String key) => '${id}__$key';

  static (String baseId, String key) unscopeId(String id) {
    final cut = id.lastIndexOf('__');
    if (cut < 0) return (id, '');
    return (id.substring(0, cut), id.substring(cut + 2));
  }

  static Node copyNode(Node n) =>
      Node(n.id, copyKind(n.k), style: copyStyle(n.style), role: n.role);

  // Option payloads are immutable enum values; only the holder is fresh.
  static Style copyStyle(Style s) => Style(
        align: s.align,
        bg: s.bg,
        border: s.border,
        family: s.family,
        fg: s.fg,
        measure: s.measure,
        motion: s.motion,
        pad: s.pad,
        radius: s.radius,
        shadow: s.shadow,
        step: s.step,
        track: s.track,
        weight: s.weight,
      );

  static Val copyVal(Val v) => switch (v) {
        VInt() || VStr() || VBool() => v,
        VList(:final of, :final items) => VList(of, items.map(copyVal).toList()),
        VRec(:final fields) =>
          VRec({for (final k in fields.keys) k: copyVal(fields[k]!)}),
      };

  // A λ's payload is treated as immutable, exactly as copyEdge treats EdgeData.fn.
  static Expr copyExpr(Expr x) => switch (x) {
        XLit(:final value) => XLit(copyVal(value)),
        XCell() || XField() => x,
        XBin(:final op, :final left, :final right) =>
          XBin(op, copyExpr(left), copyExpr(right)),
        XFn(:final fn, :final of) => XFn(fn, copyExpr(of)),
      };

  static ActionData copyAct(ActionData a) => switch (a) {
        ASet(:final cell, :final to) => ASet(cell, copyVal(to)),
        AIncr() => a,
        AToggle(:final path) => AToggle(Path(path.root, [...path.steps])),
        AAppend(:final list, :final seq, :final fields) => AAppend(
            list,
            seq,
            [for (final f in fields) AField(f.name, copyExpr(f.from))],
          ),
        ADrop(:final list, :final key) => ADrop(list, copyExpr(key)),
        APatch(:final path, :final to) =>
          APatch(Path(path.root, [...path.steps]), copyVal(to)),
        AMove() => a,
        ARetry(:final inner, :final maxAttempts, :final baseDelayMs) =>
            ARetry(copyAct(inner), maxAttempts, baseDelayMs),
      };

  /// Deep-copies a path command. NURBS payloads are copied (pts, degree, knots).
  static PathCmd copyCmd(PathCmd c) => switch (c) {
        PMoveTo(:final x, :final y) => PMoveTo(x, y),
        PLineTo(:final x, :final y) => PLineTo(x, y),
        PCurveTo(:final x1, :final y1, :final x2, :final y2, :final x, :final y) =>
          PCurveTo(x1, y1, x2, y2, x, y),
        PQuadTo(:final x1, :final y1, :final x, :final y) => PQuadTo(x1, y1, x, y),
        PNurbs(:final pts, :final degree, :final knots) =>
          PNurbs([...pts], degree, [...knots]),
        PClose() => const PClose(),
      };

  static NodeKind copyKind(NodeKind k) => switch (k) {
        NStack(:final dir, :final gap, :final kids) =>
          NStack(dir, gap, kids.map(copyEntry).toList()),
        NText(:final content) => NText(content),
        NButton(:final label, :final act) => NButton(label, copyAct(act)),
        NInput(:final cell, :final placeholder) => NInput(cell, placeholder),
        NEach(:final src, :final kids, :final offset, :final limit) =>
          NEach(src, kids.map(copyEntry).toList(), offset: offset, limit: limit),
        NImg(:final src, :final alt) => NImg(src, alt),
        NGrid(:final cols, :final gap, :final kids) =>
          NGrid(cols, gap, kids.map(copyEntry).toList()),
        NScreen(:final at, :final kids) =>
          NScreen(at, kids.map(copyEntry).toList()),
        NPath(:final cmds) => NPath([for (final c in cmds) copyCmd(c)]),
        NIf(:final predicate, :final kids) =>
          NIf(predicate, kids.map(copyEntry).toList()),
      };

  static ChildEntry copyEntry(ChildEntry e) => ChildEntry(e.id, e.pos,
      copyKind(e.k),
      style: copyStyle(e.style),
      role: e.role,
      x: e.x,
      y: e.y);

  // Every node id in the document, root-first.
  static List<String> nodeIds(App app) {
    final out = <String>[];
    void walk(NodeKind k) {
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) ||
              NIf(kids: final kids):
          for (final c in kids) {
            out.add(c.id);
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    out.add(app.root.id);
    walk(app.root.k);
    return out;
  }

  // Byte-wise UTF-8 code-unit comparison, mirroring the canonical layer's sort.
  static int _compareUtf8(String a, String b) {
    final n = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < n; i++) {
      final ca = a.codeUnitAt(i);
      final cb = b.codeUnitAt(i);
      if (ca < cb) return -1;
      if (ca > cb) return 1;
    }
    if (a.length < b.length) return -1;
    if (a.length > b.length) return 1;
    return 0;
  }
}

/// Computed layout strategies for every node in the IR tree.
class LayoutTree {
  final Map<String, Map<String, String>> classes;
  LayoutTree({required this.classes});
}
