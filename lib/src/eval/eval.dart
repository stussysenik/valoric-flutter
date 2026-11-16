// The Eval runtime — the heart of "state = fold(ledger)". An App is immutable
// data; a runtime folds expression evaluation over it. Rt is an opaque
// immutable snapshot: every step (init/pulse/press/edit) returns a new Rt and
// the old one keeps answering with its own values, so no observer ever sees a
// stale-mixed state.
//
// Faithful port of kernel/eval/Eval.hx. The web-only projection (renderPage,
// view, childView) is the web target's concern and is intentionally omitted —
// Flutter's Emit target renders the folded App instead.

import '../ir/ir.dart';

/// A write into a cell: the unit a pulse folds over.
class Write {
  final String cell;
  final Val val;
  const Write(this.cell, this.val);
}

/// One increment per edge evaluation, so glitch-freedom is measured rather than
/// asserted (mirrors Eval.evals in the Haxe kernel).
int evals = 0;

/// Opaque immutable runtime snapshot. Sources are cells and derived cells'
/// `from` expressions; sinks are node slots. Derived cells make the dependency
/// graph potentially cyclic — gate 2 refuses cycles before a document reaches
/// the evaluator, so topoOrder always yields a total order.
class Rt {
  final App app;
  final Map<String, Ty> cellTy;
  final Map<String, Val> cells;
  final Map<String, String> slots;
  final Map<String, NodeKind> kinds;
  final Map<String, String> paths;

  /// For every node inside an NEach: the repeater's source cell. A field read
  /// at press time belongs to the row the press came from — the repeater that
  /// visually owns the button, not the action's target list.
  final Map<String, String> rowSrc;
  final Map<String, List<int>> byCell;
  final List<int> order;

  // Derived cells: the from expression per cell, the source cells each reads,
  // the reverse map for pulse, and the topological evaluation order computed
  // once at init.
  final Map<String, Expr> derivedFrom;
  final Map<String, List<CellId>> derivedSources;
  final Map<String, List<CellId>> derivedBySrc;
  final List<CellId> derivedOrder;

  const Rt({
    required this.app,
    required this.cellTy,
    required this.cells,
    required this.slots,
    required this.kinds,
    required this.paths,
    required this.rowSrc,
    required this.byCell,
    required this.order,
    required this.derivedFrom,
    required this.derivedSources,
    required this.derivedBySrc,
    required this.derivedOrder,
  });
}

/// A step's answer: a fresh runtime, or a refusal located in document order.
sealed class Stepped {
  const Stepped();
}

class SOk extends Stepped {
  final Rt rt;
  const SOk(this.rt);
}

class SRefusal extends Stepped {
  final Refusal refusal;
  const SRefusal(this.refusal);
}

/// Thrown inside write() to name a path-resolution refusal. Caught by press(),
/// which wraps it as an SRefusal — so an interaction is never a crash, never a
/// no-op.
class _RefusalException implements Exception {
  final Refusal refusal;
  const _RefusalException(this.refusal);
}

class Eval {
  static String seat(String n, Slot s) => '$n\t${Ir.slotName(s)}';

  /// Builds the initial runtime: seeds slots/kinds/paths, evaluates derived
  /// cells in topological order, then runs every edge once so every slot holds
  /// its initial value.
  static Rt init(App a) {
    final own = Ir.copyApp(a);
    final cellTy = <String, Ty>{};
    final cells = <String, Val>{};
    final derivedFrom = <String, Expr>{};
    final derivedSources = <String, List<CellId>>{};
    final derivedBySrc = <String, List<CellId>>{};

    for (final c in own.cells) {
      cellTy[c.id] = c.ty;
      if (c.from != null) {
        derivedFrom[c.id] = c.from!;
        derivedSources[c.id] = exprCellIds(c.from!);
        cells[c.id] = Ir.zero(c.ty);
        for (final src in exprCellIds(c.from!)) {
          derivedBySrc.putIfAbsent(src, () => []).add(c.id);
        }
      } else {
        cells[c.id] = c.init ?? Ir.zero(c.ty);
      }
    }

    final derivedOrder = topoOrder(derivedFrom, derivedSources);
    for (final cid in derivedOrder) {
      cells[cid] = Ir.eval(derivedFrom[cid]!, (c) => cells[c] ?? Ir.zero(cellTy[c]!),
          (_) => const VStr(''));
    }

    final kinds = <String, NodeKind>{};
    final paths = <String, String>{};
    final slots = <String, String>{};
    final rowSrc = <String, String>{};
    _seed(own.root, 'root', null, kinds, paths, slots, rowSrc);

    final order = [for (var i = 0; i < own.edges.length; i++) i];
    final byCell = <String, List<int>>{};
    for (final i in order) {
      final e = own.edges[i];
      switch (e.src) {
        case SCell(id: final src):
          byCell.putIfAbsent(src, () => []).add(i);
        case SField():
      }
    }

    final rt = Rt(
      app: own,
      cellTy: cellTy,
      cells: cells,
      slots: slots,
      kinds: kinds,
      paths: paths,
      rowSrc: rowSrc,
      byCell: byCell,
      order: order,
      derivedFrom: derivedFrom,
      derivedSources: derivedSources,
      derivedBySrc: derivedBySrc,
      derivedOrder: derivedOrder,
    );
    _runInto(rt, touchedList(order));
    return rt;
  }

  /// A node's own content/label is its slot's value until an edge writes it.
  static void _seed(Node n, String path, String? src, Map<String, NodeKind> kinds,
      Map<String, String> paths, Map<String, String> slots,
      Map<String, String> rowSrc) {
    kinds[n.id] = n.k;
    paths[n.id] = path;
    if (src != null) rowSrc[n.id] = src;
    switch (n.k) {
      case NStack(kids: final kids) || NIf(kids: final kids):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', src, kinds, paths, slots, rowSrc);
        }
      case NEach(kids: final kids, src: final eachSrc):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', eachSrc, kinds, paths, slots, rowSrc);
        }
      case NGrid(kids: final kids):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', src, kinds, paths, slots, rowSrc);
        }
      case NScreen(kids: final kids):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', src, kinds, paths, slots, rowSrc);
        }
      case NText(content: final c):
        slots[seat(n.id, Slot.sText)] = c;
      case NButton(label: final l, act: _):
        slots[seat(n.id, Slot.sLabel)] = l;
      case NInput() || NImg() || NPath():
    }
  }

  static void _seedEntry(ChildEntry e, String path, String? src,
      Map<String, NodeKind> kinds, Map<String, String> paths,
      Map<String, String> slots, Map<String, String> rowSrc) {
    kinds[e.id] = e.k;
    paths[e.id] = path;
    if (src != null) rowSrc[e.id] = src;
    switch (e.k) {
      case NStack(kids: final kids) || NIf(kids: final kids):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', src, kinds, paths, slots, rowSrc);
        }
      case NEach(kids: final kids, src: final eachSrc):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', eachSrc, kinds, paths, slots, rowSrc);
        }
      case NGrid(kids: final kids):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', src, kinds, paths, slots, rowSrc);
        }
      case NScreen(kids: final kids):
        for (var i = 0; i < kids.length; i++) {
          _seedEntry(kids[i], '$path.kids[$i]', src, kinds, paths, slots, rowSrc);
        }
      case NText(content: final c):
        slots[seat(e.id, Slot.sText)] = c;
      case NButton(label: final l, act: _):
        slots[seat(e.id, Slot.sLabel)] = l;
      case NInput() || NImg() || NPath():
    }
  }

  static Val? cellVal(Rt rt, String c) => rt.cells[c];

  static String? slotVal(Rt rt, String n, Slot s) {
    if (!rt.kinds.containsKey(n)) return null;
    if (!Ir.ownsSlot(rt.kinds[n]!, s)) return null;
    return rt.slots[seat(n, s)];
  }

  /// One pulse: validate the writes, apply them, re-evaluate derived cells
  /// whose sources changed (in topological order), then fire every touched edge
  /// exactly once. Returns a fresh Rt; the old one is untouched.
  static Stepped pulse(Rt rt, List<Write> writes) {
    for (var i = 0; i < writes.length; i++) {
      final w = writes[i];
      final cid = w.cell;
      if (!rt.cellTy.containsKey(cid)) {
        return SRefusal(Refusal(Gate.g2Graph, 'writes[$i].cell',
            'no cell named "$cid"'));
      }
      final held = rt.cellTy[cid]!;
      if (!Ir.eqTy(Ir.tyOf(w.val), held)) {
        return SRefusal(Refusal(Gate.g2Graph, 'writes[$i].val',
            'cell "$cid" is ${Ir.tyName(held)}, the write holds ${Ir.tyName(Ir.tyOf(w.val))}'));
      }
      if (rt.derivedFrom.containsKey(cid)) {
        return SRefusal(Refusal(Gate.g2Graph, 'writes[$i].cell',
            'cell "$cid" is derived, only its sources may be written'));
      }
    }

    final cells = <String, Val>{...rt.cells};
    final slots = <String, String>{...rt.slots};
    final changed = <String, bool>{};
    final touched = <int>[];

    for (final w in writes) {
      cells[w.cell] = w.val;
      changed[w.cell] = true;
      final fed = rt.byCell[w.cell];
      if (fed != null) touched.addAll(fed);
    }

    for (final cid in rt.derivedOrder) {
      final srcs = rt.derivedSources[cid];
      var dirty = false;
      if (srcs != null) {
        for (final src in srcs) {
          if (changed.containsKey(src)) {
            dirty = true;
            break;
          }
        }
      }
      if (!dirty) continue;
      final before = cells[cid];
      final after = Ir.eval(rt.derivedFrom[cid]!,
          (c) => cells[c] ?? Ir.zero(rt.cellTy[c]!), (_) => const VStr(''));
      if (!Ir.eqVal(before, after)) {
        cells[cid] = after;
        changed[cid] = true;
        final fed = rt.byCell[cid];
        if (fed != null) touched.addAll(fed);
      }
    }

    final next = Rt(
      app: rt.app,
      cellTy: rt.cellTy,
      cells: cells,
      slots: slots,
      kinds: rt.kinds,
      paths: rt.paths,
      rowSrc: rt.rowSrc,
      byCell: rt.byCell,
      order: rt.order,
      derivedFrom: rt.derivedFrom,
      derivedSources: rt.derivedSources,
      derivedBySrc: rt.derivedBySrc,
      derivedOrder: rt.derivedOrder,
    );
    _runInto(next, touched);
    return SOk(next);
  }

  static List<CellId> exprCellIds(Expr x) => Ir.exprCells(x);

  /// Topological order of derived cells: Kahn's algorithm. Gate 2 guarantees
  /// acyclicity, so the order is always total.
  static List<CellId> topoOrder(
      Map<String, Expr> derivedFrom, Map<String, List<CellId>> derivedSources) {
    final inDegree = <String, int>{};
    for (final cid in derivedFrom.keys) {
      var deg = 0;
      final srcs = derivedSources[cid];
      if (srcs != null) {
        for (final src in srcs) {
          if (derivedFrom.containsKey(src)) deg++;
        }
      }
      inDegree[cid] = deg;
    }

    final queue = <String>[];
    for (final cid in inDegree.keys) {
      if (inDegree[cid] == 0) queue.add(cid);
    }

    final order = <String>[];
    var i = 0;
    while (i < queue.length) {
      final cid = queue[i++];
      order.add(cid);
      for (final other in derivedFrom.keys) {
        final srcs = derivedSources[other];
        if (srcs != null && srcs.contains(cid)) {
          final deg = inDegree[other]! - 1;
          inDegree[other] = deg;
          if (deg == 0) queue.add(other);
        }
      }
    }
    return order;
  }

  /// A press is data, not a closure: read the action off the node, turn it into
  /// writes, one pulse. A rendered row carries its item's key in its id; the
  /// node it was drawn from is the part before the "__".
  static Stepped press(Rt rt, String id) {
    var nid = id;
    String? row;
    if (!rt.kinds.containsKey(nid)) {
      final cut = nid.lastIndexOf('__');
      if (cut > 0) {
        final base = nid.substring(0, cut);
        if (rt.kinds.containsKey(base)) {
          row = nid.substring(cut + 2);
          nid = base;
        }
      }
    }
    if (!rt.kinds.containsKey(nid)) {
      return SRefusal(Refusal(Gate.g2Graph, 'press.id', 'no node named "$nid"'));
    }
    final k = rt.kinds[nid]!;
    switch (k) {
      case NButton(act: final act):
        if (act is ARetry) {
          return _retry(rt, act, row);
        }
        try {
          return pulse(rt, _write(rt, act, row, srcList: rt.rowSrc[nid]));
        } on _RefusalException catch (e) {
          return SRefusal(e.refusal);
        }
      case NStack() || NText() || NInput() || NEach() || NImg() || NGrid() || NScreen() || NPath() || NIf():
        return SRefusal(Refusal(Gate.g2Graph, rt.paths[nid]!,
            '"$nid" is ${_aKind(k)} node; only buttons press'));
    }
  }

  /// Retry an action with exponential backoff. Tries the inner action; on
  /// SRefusal, retries up to maxAttempts times. The backoff delay is
  /// baseDelayMs * 2^attempt (for documentation — in a sync eval, we just
  /// loop). Path-resolution failures (_RefusalException) are permanent and
  /// not retried.
  static Stepped _retry(Rt rt, ARetry retry, String? row) {
    var currentRt = rt;
    Stepped lastResult = SRefusal(Refusal(Gate.g2Graph, 'press', 'no attempts made'));

    for (var attempt = 0; attempt < retry.maxAttempts; attempt++) {
      try {
        final writes = _write(currentRt, retry.inner, row);
        final result = pulse(currentRt, writes);
        switch (result) {
          case SOk(rt: final next):
            return SOk(next);
          case SRefusal(refusal: final _):
            lastResult = result;
            // In a real async scenario, wait baseDelayMs * 2^attempt here.
            // For the synchronous eval, the caller's pulse between retries
            // changes the state — so retrying the same writes may succeed.
        }
      } on _RefusalException catch (e) {
        return SRefusal(e.refusal);
      }
    }
    return lastResult;
  }

  static String _aKind(NodeKind k) => switch (k) {
        NStack() => 'a stack',
        NText() => 'a text',
        NButton() => 'a button',
        NInput() => 'an input',
        NEach() => 'a repeater',
        NImg() => 'an image',
        NGrid() => 'a grid',
        NScreen() => 'a router',
        NPath() => 'a path',
        NIf() => 'a conditional',
      };

  static Never _refuse(String path, String msg) =>
      throw _RefusalException(Refusal(Gate.g2Graph, path, msg));

  /// An expression read at press time. The arithmetic is Ir.eval's; the lookups
  /// are this module's, because only it holds the cell table and knows which row
  /// the press came from.
  static Val _opVal(Rt rt, Expr x, String? list, String? row) => Ir.eval(
      x, (c) => rt.cells[c] ?? Ir.zero(rt.cellTy[c]!), (name) => _rowField(rt, name, list, row));

  /// A field belongs to the row the press came from.
  static Val _rowField(Rt rt, String name, String? list, String? row) {
    if (row == null || list == null) {
      _refuse('press.act',
          'field "$name" has no row: this press came from no repeater');
    }
    final item = Ir.resolve(rt.cells[list]!, [PKey(row)]);
    if (item == null) _refuse('press.act', 'no row keyed "$row"');
    final v = Ir.resolve(item, [PField(name)]);
    if (v == null) _refuse('press.act', 'row "$row" carries no field "$name"');
    return v;
  }

  /// Turn an action into the writes it means. Throws _RefusalException on a
  /// path-resolution failure.
  static List<Write> _write(Rt rt, ActionData act, String? row,
      {String? srcList}) => switch (act) {
        ASet(cell: final cell, to: final to) => [Write(cell, to)],
        AToggle(path: final path) => () {
            final p = Ir.bindRow(path, row);
            final cur = Ir.resolve(rt.cells[p.root]!, p.steps);
            if (cur == null) {
              _refuse('press.act.path', 'toggle resolves nothing in cell "${p.root}"');
            }
            final next = Ir.patchIn(rt.cells[p.root]!, p.steps, _flip(cur));
            if (next == null) {
              _refuse('press.act.path', 'toggle resolves nothing in cell "${p.root}"');
            }
            return [Write(p.root, next)];
          }(),
        AIncr(cell: final cell) => [Write(cell, _step(rt.cells[cell]!))],
        AAppend(list: final list, seq: final seq, fields: final fields) => () {
            final cur = rt.cells[list]!;
            final items = switch (cur) {
              VList(items: final items) => [...items],
              VInt() || VStr() || VBool() || VRec() =>
                throw 'gate 2 admitted append on ${Ir.tyName(Ir.tyOf(cur))}',
            };
            final n = switch (rt.cells[seq]!) {
              VInt(value: final i) => i,
              VStr() || VBool() || VList() || VRec() =>
                throw 'gate 2 admitted append counting on ${Ir.tyName(Ir.tyOf(rt.cells[seq]!))}',
            };
            final elem = switch (rt.cellTy[list]!) {
              TList(of: final of) => of,
              TInt() || TStr() || TBool() || TRec() =>
                throw 'gate 2 admitted append on ${Ir.tyName(rt.cellTy[list]!)}',
            };
            final m = switch (Ir.zero(elem)) {
              VRec(fields: final f) => {...f},
              VInt() || VStr() || VBool() || VList() =>
                throw 'gate 2 admitted append building ${Ir.tyName(elem)}',
            };
            m['key'] = VStr('i$n');
            for (final f in fields) {
              // A row field belongs to the repeater the press came from;
              // only fall back to the append target for non-row presses.
              m[f.name] = _opVal(rt, f.from, srcList ?? list, row);
            }
            items.add(VRec(m));
            final out = [
              Write(list, VList(elem, items)),
              Write(seq, VInt(n + 1)),
            ];
            // Append consumes what it read: a cell source returns to its type's
            // zero, so the field it was typed into is emptied by the same press.
            for (final f in fields) {
              // Clear every cell the append read from — direct cells and
              // cells wrapped in an XFn (e.g. FReadInt(draft-cell)).
              final cells = <String>{};
              void collect(Expr e) => switch (e) {
                XCell(cell: final c) => cells.add(c),
                XFn(of: final of) => collect(of),
                XBin(left: final l, right: final r) => {collect(l), collect(r)},
                XLit() || XField() => (),
              };
              collect(f.from);
              for (final c in cells) {
                out.add(Write(c, Ir.zero(rt.cellTy[c]!)));
              }
            }
            return out;
          }(),
        ADrop(list: final list, key: final key) => () {
            final cur = rt.cells[list]!;
            final k = switch (_opVal(rt, key, srcList ?? list, row)) {
              VStr(value: final s) => s,
              VInt() || VBool() || VList() || VRec() =>
                _refuse('press.act.key', 'drop names a row by key, the operand held ${Ir.tyName(Ir.tyOf(_opVal(rt, key, list, row)))}'),
            };
            switch (cur) {
              case VList(of: final of, items: final items):
                final kept = items.where((v) {
                  final keyField = switch (v) {
                    VRec(fields: final f) => f['key'],
                    VInt() || VStr() || VBool() || VList() => null,
                  };
                  return switch (keyField) {
                    VStr(value: final kk) => kk != k,
                    _ => true,
                  };
                }).toList();
                if (kept.length == items.length) {
                  _refuse('press.act.key', 'no row keyed "$k"');
                }
                return [Write(list, VList(of, kept))];
              case VInt() || VStr() || VBool() || VRec():
                throw 'gate 2 admitted drop on ${Ir.tyName(Ir.tyOf(cur))}';
            }
          }(),
        APatch(path: final path, to: final to) => () {
            final p = Ir.bindRow(path, row);
            final next = Ir.patchIn(rt.cells[p.root]!, p.steps, to);
            if (next == null) {
              _refuse('press.act.path', 'patch resolves nothing in cell "${p.root}"');
            }
            return [Write(p.root, next)];
          }(),
        AMove(from: final from, to: final to, key: final key, before: final before) => () {
            final fcur = rt.cells[from]!;
            final tcur = rt.cells[to]!;
            switch (fcur) {
              case VList(of: final of, items: final fitems):
                Val? moving;
                final kept = <Val>[];
                for (final v in fitems) {
                  final keyField = switch (v) {
                    VRec(fields: final f) => f['key'],
                    VInt() || VStr() || VBool() || VList() => null,
                  };
                  final match = switch (keyField) {
                    VStr(value: final kv) => kv == key,
                    _ => false,
                  };
                  if (match) {
                    moving = v;
                  } else {
                    kept.add(v);
                  }
                }
                final titems = from == to
                    ? [...kept]
                    : switch (tcur) {
                        VList(items: final items) => [...items],
                        VInt() || VStr() || VBool() || VRec() =>
                          throw 'gate 2 admitted move on ${Ir.tyName(Ir.tyOf(tcur))}',
                      };
                if (moving != null) {
                  if (before != null) {
                    final result = <Val>[];
                    for (final v in titems) {
                      final keyField = switch (v) {
                        VRec(fields: final f) => f['key'],
                        VInt() || VStr() || VBool() || VList() => null,
                      };
                      final match = switch (keyField) {
                        VStr(value: final kv) => kv == before,
                        _ => false,
                      };
                      if (match) {
                        result.add(moving);
                        result.add(v);
                      } else {
                        result.add(v);
                      }
                    }
                    titems.clear();
                    titems.addAll(result);
                  } else {
                    titems.add(moving);
                  }
                }
                return [Write(from, VList(of, kept)), Write(to, VList(of, titems))];
              case VInt() || VStr() || VBool() || VRec():
                throw 'gate 2 admitted move on ${Ir.tyName(Ir.tyOf(fcur))}';
            }
          }(),
        ARetry(inner: final inner) => _write(rt, inner, row),
      };

  static Val _flip(Val v) => switch (v) {
        VBool(value: final b) => VBool(!b),
        VInt() || VStr() || VList() || VRec() =>
          throw 'gate 2 admitted toggle on ${Ir.tyName(Ir.tyOf(v))}',
      };

  static Val _step(Val v) => switch (v) {
        VInt(value: final i) => VInt(i + 1),
        VBool() || VStr() || VList() || VRec() =>
          throw 'gate 2 admitted incr on ${Ir.tyName(Ir.tyOf(v))}',
      };

  /// An edit is a write of the typed text into the input's cell, one pulse.
  static Stepped edit(Rt rt, String id, String text) {
    var nid = id;
    if (!rt.kinds.containsKey(nid)) {
      return SRefusal(Refusal(Gate.g2Graph, 'edit.id', 'no node named "$nid"'));
    }
    final k = rt.kinds[nid]!;
    switch (k) {
      case NInput(cell: final cell, placeholder: _):
        return pulse(rt, [Write(cell, VStr(text))]);
      case NStack() || NText() || NButton() || NEach() || NImg() || NGrid() || NScreen() || NPath() || NIf():
        return SRefusal(Refusal(Gate.g2Graph, rt.paths[nid]!,
            '"$nid" is ${_aKind(k)} node; only inputs edit'));
    }
  }

  /// The runtime folded back into a document: one IR→IR morphism, so a rendering
  /// walks a document and never an Rt. `state = fold(ledger)` applied one turn
  /// further. Cells survive with their current value as `init` and no `from`;
  /// slots are resolved to strings; repeaters expanded; only the standing
  /// screen kept; no edges.
  static App fold(Rt rt, Map<String, String> txt) {
    final cells = [
      for (final c in rt.app.cells)
        Cell(c.id, c.ty,
            init: cellVal(rt, c.id) ?? Ir.zero(c.ty)),
    ];
    final root = Node(rt.app.root.id,
        _foldKind(rt, rt.app.root.k, rt.app.root.id, txt, null),
        style: Ir.copyStyle(rt.app.root.style));
    return Ir.app(rt.app.v, cells, [], root, null);
  }

  static NodeKind _foldKind(Rt rt, NodeKind k, String id, Map<String, String> txt,
      Val? item) =>
      switch (k) {
        NText() => NText(_said(rt, id, Slot.sText, txt, item)),
        NButton(label: _, act: final act) =>
          NButton(_said(rt, id, Slot.sLabel, txt, item), act),
        NInput(cell: final cell, placeholder: final placeholder) =>
          NInput(cell, placeholder),
        NImg(src: final src, alt: final alt) =>
          NImg(src, txt.containsKey(id) ? txt[id]! : alt),
        NPath(:final cmds) => NPath(cmds),
        NStack(dir: final dir, gap: final gap, kids: final kids) =>
          NStack(dir, gap, _foldKids(rt, kids, txt, item)),
        NGrid(cols: final cols, gap: final gap, kids: final kids) =>
          NGrid(cols, gap, _foldKids(rt, kids, txt, item)),
        NEach(src: final src, kids: final kids, offset: final off, limit: final lim) => () {
            final tmpl = _sortKids(kids);
            final allItems = _listOf(rt, src);
            // Resolve offset/limit from expressions (null = full list).
            final start = _resolveWindowInt(rt, off, 0);
            final end = lim == null
                ? allItems.length
                : start + _resolveWindowInt(rt, lim, allItems.length);
            final clampedStart = start.clamp(0, allItems.length);
            final clampedEnd = end.clamp(clampedStart, allItems.length);
            final slice = allItems.sublist(clampedStart, clampedEnd);
            final rows = <ChildEntry>[];
            for (final row in slice) {
              for (final e in tmpl) {
                rows.add(_foldKid(rt, e, txt, row, rows.length));
              }
            }
            return NStack(Dir.dv, SpaceRank.within, rows);
          }(),
        NScreen(at: final at, kids: final kids) => () {
            final only = _shownKid(rt, at, kids);
            return NScreen(
                at, only == null ? [] : [_foldKid(rt, only, txt, item, 0)]);
          }(),
        NIf(predicate: final pred, kids: final kids) => () {
            // Conditional rendering: predicate is a cell holding VBool.
            // The evaluator reads the cell at fold time.
            final cond = switch (rt.cells[pred]) {
              VBool(value: final b) => b,
              _ => false,
            };
            if (!cond) return NStack(Dir.dv, SpaceRank.within, const []);
            return NStack(Dir.dv, SpaceRank.within, _foldKids(rt, kids, txt, item));
          }(),
      };

  /// Resolves a window expression (offset/limit) to an int at fold time.
  /// Null expression → default value. Reads XCell from runtime, XLit directly.
  static int _resolveWindowInt(Rt rt, Expr? expr, int defaultValue) {
    if (expr == null) return defaultValue;
    final val = Ir.eval(
        expr, (c) => rt.cells[c] ?? Ir.zero(rt.cellTy[c]!), (_) => const VStr(''));
    return switch (val) {
      VInt(value: final i) => i,
      _ => defaultValue,
    };
  }

  static List<ChildEntry> _foldKids(
          Rt rt, List<ChildEntry> kids, Map<String, String> txt, Val? item) =>
      [for (var i = 0; i < _sortKids(kids).length; i++) _foldKid(rt, _sortKids(kids)[i], txt, item, i)];

  static ChildEntry _foldKid(
          Rt rt, ChildEntry e, Map<String, String> txt, Val? item, int at) =>
      ChildEntry(
        item == null ? e.id : _scopedId(e.id, item),
        at.toString().padLeft(8, '0'),
        _foldKind(rt, e.k, e.id, txt, item),
        style: Ir.copyStyle(e.style),
      );

  static List<ChildEntry> _sortKids(List<ChildEntry> kids) {
    final sorted = [...kids];
    sorted.sort((a, b) => a.pos.compareTo(b.pos));
    return sorted;
  }

  static String _scopedId(String id, Val item) => switch (Ir.resolve(item, [PField('key')])) {
        VStr(value: final k) => Ir.scopeId(id, k),
        _ => id,
      };

  static List<Val> _listOf(Rt rt, String src) => switch (rt.cells[src]!) {
        VList(items: final its) => its,
        VInt() || VStr() || VBool() || VRec() => const [],
      };

  /// The string a slot shows. A repeated row reads its field first, then the
  /// language pack `txt`, then the authored slot value.
  static String _said(Rt rt, String id, Slot slot, Map<String, String> txt, Val? item) {
    final live = _fieldSlot(rt, id, slot, item);
    if (live != null) return live;
    if (txt.containsKey(id)) return txt[id]!;
    final held = rt.slots[seat(id, slot)];
    return held ?? '';
  }

  static ChildEntry? _shownKid(Rt rt, String at, List<ChildEntry> kids) {
    final cur = switch (rt.cells[at]!) {
      VStr(value: final s) => s,
      VInt() || VBool() || VList() || VRec() => '',
    };
    for (final kid in kids) {
      if (kid.id == cur) return kid;
    }
    return null;
  }

  /// The λ-fed value of a slot for a repeated row, or null when the slot is fed
  /// by a cell source instead.
  static String? _fieldSlot(Rt rt, String id, Slot slot, Val? item) {
    if (item == null) return null;
    for (final e in rt.app.edges) {
      if (e.dst != id || e.slot != slot) continue;
      switch (e.src) {
        case SField(name: final name):
          final v = Ir.resolve(item, [PField(name)]);
          return v == null ? null : _lam(e.fn, v);
        case SCell():
      }
    }
    return null;
  }

  /// Every touched edge fires exactly once, in the fixed order, after all
  /// writes have landed — no observer can see a stale-mixed state.
  static void _runInto(Rt rt, List<int> touched) {
    final due = <int, bool>{};
    for (final i in touched) {
      due[i] = true;
    }
    for (final i in rt.order) {
      if (!due.containsKey(i)) continue;
      final e = rt.app.edges[i];
      switch (e.src) {
        case SCell(id: final id):
          rt.slots[seat(e.dst, e.slot)] = _lam(e.fn, rt.cells[id]!);
          evals++;
        case SField():
      }
    }
  }

  /// The string projection of Ir.apply. A slot holds a str, so a λ yielding
  /// anything else is refused by gate 2 before it can reach here.
  static String _lam(Fn f, Val v) => switch (Ir.apply(f, v)) {
        VStr(value: final s) => s,
        VInt() || VBool() || VList() || VRec() =>
          throw 'gate 2 admitted ${Ir.fnName(f)} yielding ${Ir.tyName(Ir.tyOf(Ir.apply(f, v)))} into a slot',
      };

  static List<int> touchedList(List<int> order) => order;
}
