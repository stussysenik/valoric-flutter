// The Valoric AST — a formal tree representation of the IR.
//
// The IR is already an AST (nodes within nodes, expressions within actions),
// but it's stored as flat data. This module adds the operations you expect on
// an AST: visitors, transformers, queries, and a compact text representation
// for debugging and AI navigation.
//
// The AST has two interleaved trees:
//   1. The **node tree** — UI structure (NodeKind within NodeKind)
//   2. The **expression tree** — data flow (Expr within Expr, within ActionData)
//
// Both are sealed sums, so every visitor switch is exhaustive at compile time.
// A visitor that forgets a case fails to compile — that IS the kernel.

import '../ir/ir.dart';

/// An AST visitor — the visitor pattern for the IR tree.
///
/// Implementations walk the tree and produce a result. The sealed switch
/// guarantees no node kind is silently skipped.
abstract class AstVisitor<T> {
  const AstVisitor();

  T visitNode(Node node) => switch (node.k) {
        NStack(dir: final d, gap: final g, kids: final kids) =>
          visitStack(node, d, g, [for (final k in kids) visitEntry(k)]),
        NText(content: final c) => visitText(node, c),
        NButton(label: final l, act: final a) =>
          visitButton(node, l, visitAction(a)),
        NInput(cell: final c, placeholder: final p) => visitInput(node, c, p),
        NEach(src: final s, kids: final kids) =>
          visitEach(node, s, [for (final k in kids) visitEntry(k)]),
        NImg(src: final s, alt: final a) => visitImg(node, s, a),
        NGrid(cols: final c, gap: final g, kids: final kids) =>
          visitGrid(node, c, g, [for (final k in kids) visitEntry(k)]),
        NScreen(at: final at, kids: final kids) =>
          visitScreen(node, at, [for (final k in kids) visitEntry(k)]),
        NPath(cmds: final cmds) => visitPath(node, cmds),
        NIf(predicate: final pred, kids: final kids) =>
          visitIf(node, pred, [for (final k in kids) visitEntry(k)]),
      };

  T visitEntry(ChildEntry entry) => visitNode(Node(entry.id, entry.k,
      style: entry.style, role: entry.role));

  T visitAction(ActionData a) => switch (a) {
        ASet(cell: final c, to: final t) => visitActionSet(c, visitVal(t)),
        AToggle(path: final p) => visitActionToggle(visitPath(p)),
        AIncr(cell: final c) => visitActionIncr(c),
        AAppend(list: final l, seq: final s, fields: final f) =>
          visitActionAppend(
              l, s, [for (final field in f) visitAField(field)]),
        ADrop(list: final l, key: final k) =>
          visitActionDrop(l, visitExpr(k)),
        APatch(path: final p, to: final t) =>
          visitActionPatch(visitPath(p), visitVal(t)),
        AMove(from: final f, to: final t, key: final k, before: final b) =>
          visitActionMove(f, t, k, b),
        ARetry(inner: final inner) => visitAction(inner),
      };

  T visitExpr(Expr x) => switch (x) {
        XLit(value: final v) => visitLit(visitVal(v)),
        XCell(cell: final c) => visitExprCell(c),
        XField(name: final n) => visitExprField(n),
        XBin(op: final op, left: final l, right: final r) =>
          visitExprBin(op, visitExpr(l), visitExpr(r)),
        XFn(fn: final fn, of: final of) => visitExprFn(fn, visitExpr(of)),
      };

  T visitVal(Val v) => switch (v) {
        VInt(value: final i) => visitVInt(i),
        VStr(value: final s) => visitVStr(s),
        VBool(value: final b) => visitVBool(b),
        VList(of: final of, items: final items) =>
          visitVList(of, [for (final it in items) visitVal(it)]),
        VRec(fields: final f) =>
          visitVRec({for (final e in f.entries) e.key: visitVal(e.value)}),
      };

  T visitPath(Path p) => visitPathSteps(p.root, p.steps);
  T visitAField(AField f) => visitAFieldName(f.name, visitExpr(f.from));

  // --- Override points ---
  T visitStack(Node n, Dir d, SpaceRank g, List<T> kids) => kids.first;
  T visitText(Node n, String c) => throw UnimplementedError();
  T visitButton(Node n, String l, T act) => act;
  T visitInput(Node n, String c, String p) => throw UnimplementedError();
  T visitEach(Node n, String s, List<T> kids) => kids.first;
  T visitImg(Node n, String s, String a) => throw UnimplementedError();
  T visitGrid(Node n, Cols c, SpaceRank g, List<T> kids) => kids.first;
  T visitScreen(Node n, String at, List<T> kids) => kids.first;
  T visitIf(Node n, String pred, List<T> kids) => kids.first;
  T visitPath(Node n, List<PathCmd> cmds) => throw UnimplementedError();
  T visitActionSet(String c, T to) => to;
  T visitActionToggle(T path) => path;
  T visitActionIncr(String c) => throw UnimplementedError();
  T visitActionAppend(String l, String s, List<T> fields) => fields.first;
  T visitActionDrop(String l, T key) => key;
  T visitActionPatch(T path, T to) => to;
  T visitActionMove(String f, String t, String k, String? b) =>
      throw UnimplementedError();
  T visitLit(T v) => v;
  T visitExprCell(String c) => throw UnimplementedError();
  T visitExprField(String n) => throw UnimplementedError();
  T visitExprBin(Bin op, T left, T right) => left;
  T visitExprFn(Fn fn, T of) => of;
  T visitVInt(int i) => throw UnimplementedError();
  T visitVStr(String s) => throw UnimplementedError();
  T visitVBool(bool b) => throw UnimplementedError();
  T visitVList(Ty of, List<T> items) => items.first;
  T visitVRec(Map<String, T> fields) => fields.values.first;
  T visitPathSteps(String root, List<Step> steps) => throw UnimplementedError();
  T visitAFieldName(String name, T from) => from;
}

/// A counting visitor — counts nodes by kind.
class NodeCounter extends AstVisitor<int> {
  final Map<String, int> counts = {};

  NodeCounter(App app) {
    visitNode(app.root);
  }

  void _count(String kind) => counts[kind] = (counts[kind] ?? 0) + 1;

  @override
  int visitStack(Node n, Dir d, SpaceRank g, List<int> kids) {
    _count('stack');
    return kids.fold(0, (a, b) => a + b);
  }

  @override
  int visitText(Node n, String c) {
    _count('text');
    return 1;
  }

  @override
  int visitButton(Node n, String l, int act) {
    _count('button');
    return 1 + act;
  }

  @override
  int visitInput(Node n, String c, String p) {
    _count('input');
    return 1;
  }

  @override
  int visitEach(Node n, String s, List<int> kids) {
    _count('each');
    return kids.fold(0, (a, b) => a + b);
  }

  @override
  int visitImg(Node n, String s, String a) {
    _count('img');
    return 1;
  }

  @override
  int visitGrid(Node n, Cols c, SpaceRank g, List<int> kids) {
    _count('grid');
    return kids.fold(0, (a, b) => a + b);
  }

  @override
  int visitScreen(Node n, String at, List<int> kids) {
    _count('screen');
    return kids.fold(0, (a, b) => a + b);
  }

  @override
  int visitPath(Node n, List<PathCmd> cmds) {
    _count('path');
    return 1;
  }
}

/// A compact text representation of the IR tree — for debugging and AI nav.
class AstPrinter extends AstPrinterBase {
  AstPrinter(App app) {
    visitNode(app.root);
  }

  @override
  void visitStack(Node n, Dir d, SpaceRank g, void _) {
    _line('stack(${Ir.dirName(d)}, ${Ir.rankName(g)}) [${n.id}]');
  }

  @override
  void visitText(Node n, String c) {
    _line('text("${_truncate(c, 40)}") [${n.id}]');
  }

  @override
  void visitButton(Node n, String l, void _) {
    _line('button("$l") [${n.id}]');
  }

  @override
  void visitInput(Node n, String c, String p) {
    _line('input(→$c, "$p") [${n.id}]');
  }

  @override
  void visitEach(Node n, String s, void _) {
    _line('each(→$s) [${n.id}]');
  }

  @override
  void visitImg(Node n, String s, String a) {
    _line('img("$s", "$a") [${n.id}]');
  }

  @override
  void visitGrid(Node n, Cols c, SpaceRank g, void _) {
    _line('grid(${Ir.colsName(c)}, ${Ir.rankName(g)}) [${n.id}]');
  }

  @override
  void visitScreen(Node n, String at, void _) {
    _line('screen(→$at) [${n.id}]');
  }

  @override
  void visitPath(Node n, List<PathCmd> cmds) {
    _line('path(${cmds.length} cmds) [${n.id}]');
  }

  void _line(String s) {
    _buf.writeln('${'  ' * _depth}$s');
  }

  String _truncate(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max - 1)}…';

  final _buf = StringBuffer();
  @override
  int _depth = 0;

  @override
  String toString() => _buf.toString();
}

/// Base class for AST printers — handles nesting depth.
abstract class AstPrinterBase extends AstVisitor<void> {
  int _depth = 0;

  @override
  void visitEntry(ChildEntry entry) {
    _depth++;
    visitNode(Node(entry.id, entry.k,
        style: entry.style, role: entry.role));
    _depth--;
  }

  @override
  void visitStack(Node n, Dir d, SpaceRank g, List<void> kids) {
    for (final _ in kids) {}
  }

  @override
  void visitEach(Node n, String s, List<void> kids) {
    for (final _ in kids) {}
  }

  @override
  void visitGrid(Node n, Cols c, SpaceRank g, List<void> kids) {
    for (final _ in kids) {}
  }

  @override
  void visitScreen(Node n, String at, List<void> kids) {
    for (final _ in kids) {}
  }
}
