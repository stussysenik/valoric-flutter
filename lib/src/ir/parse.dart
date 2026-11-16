// Two gates. Gate 1 is shape: strict keys, exact JSON types, closed enum
// spellings, id charset, integers only. Nothing is coerced and nothing is
// defaulted — the first refusal in canonical document order is returned.
// Internally gate failures throw a Refusal; the public surface is a variant
// (Parsed). Gate 2 is meaning: declared once, references resolved, every edge
// typed at both ends, at most one writer per slot, no cycles, router/each
// nesting, style applicability.
//
// Faithful port of kernel/ir/Parse.hx into the Dart IR + Scale models. The two
// small adaptations are called out inline: the Dart Style model stores `border`
// as a Stroke (dropping the Haxe Border paint) and `pad` as a Measure (the Dart
// vocabulary), so the style reader maps the wire onto those seats; and the
// Haxe-only NCheckout kind is refused as an unknown kind rather than expanded
// into the closed 9-kind NodeKind algebra.
import '../canonical/canonical.dart';
import '../canonical/json_value.dart';
import '../scale/style.dart';
import '../scale/scale.dart';
import 'ir.dart';

/// The public result of parsing a document: either a validated app or the first
/// refusal in canonical document order. A parse never throws to its caller.
Parsed parseApp(String bytes) {
  final JsonValue doc;
  try {
    doc = Canonical.parse(bytes);
  } on CanonicalError catch (e) {
    return PRefusal(_fromCanonical(e.toString()));
  }
  try {
    return PApp(_graph(_app(doc)));
  } on Refusal catch (r) {
    return PRefusal(r);
  }
}

/// Gate 2 over an App that was built rather than read. The collection λs carry
/// a payload and so have no wire word yet, which would otherwise put every
/// document holding one beyond the reach of its own gate.
Parsed checkApp(App a) {
  try {
    return PApp(_graph(a));
  } on Refusal catch (r) {
    return PRefusal(r);
  }
}

/// Canonical.parse reports "at &lt;path&gt;: &lt;msg&gt;" with a "$"-rooted path; the IR
/// paths are root-relative. Whole-document problems keep the path "$".
Refusal _fromCanonical(String e) {
  final at = e.indexOf(': ');
  if (!e.startsWith('at ') || at < 0) {
    return const Refusal(Gate.g1Shape, '\$', 'malformed canonical document');
  }
  var path = e.substring(3, at);
  final msg = e.substring(at + 2);
  if (path == '\$') return Refusal(Gate.g1Shape, '\$', msg);
  if (path.startsWith('\$.')) return Refusal(Gate.g1Shape, path.substring(2), msg);
  return Refusal(Gate.g1Shape, '\$', msg);
}

Never _g1(String path, String msg) => throw Refusal(Gate.g1Shape, path, msg);
Never _g2(String path, String msg) => throw Refusal(Gate.g2Graph, path, msg);

// ---------------------------------------------------------------------------
// Gate 1 — shape: read the document into an App, refusing anything that is not
// the exact shape the algebra names.
// ---------------------------------------------------------------------------

/// Read the top-level document. Locals are read in canonical key order
/// throughout, so the refusal returned is the first one in document order.
App _app(JsonValue? v) {
  final o = _obj(v, '\$');
  _keys(o, '', ['cells', 'edges', 'root', 'v'], ['clock', 'architecture']);
  final cellsJson = _arr(o['cells'], 'cells');
  final cells = [
    for (var i = 0; i < cellsJson.length; i++) _cell(cellsJson[i], 'cells[$i]')
  ];
  final edgesJson = _arr(o['edges'], 'edges');
  final edges = [
    for (var i = 0; i < edgesJson.length; i++) _edge(edgesJson[i], 'edges[$i]')
  ];
  final cellTy = <String, Ty>{};
  for (final c in cells) {
    if (!cellTy.containsKey(c.id)) cellTy[c.id] = c.ty;
  }
  final root = _node(o['root'], 'root', cellTy);
  final ver = _int(o['v'], 'v');
  final clock = o['clock'] == null ? null : _str(o['clock'], 'clock');
  final architecture =
      o['architecture'] == null ? null : _architecture(o['architecture'], 'architecture');
  return App(ver, cells, edges, root, clock: clock, architecture: architecture);
}

/// Read the optional `architecture` annotation. Strict: closed `primary`
/// spelling, every pattern ref well-formed. A malformed annotation fails gate 1
/// (refused), never silently dropped — the export is only as sound as its metadata.
Architecture _architecture(JsonValue? v, String path) {
  final o = _obj(v, path);
  _keys(o, path, ['primary', 'patterns', 'packages'], []);
  final primary = _str(o['primary'], '$path.primary');
  if (primary != 'riverpod' && primary != 'bloc') {
    _g1(path, 'architecture.primary must be "riverpod" or "bloc"');
  }
  final patternsJson = _arr(o['patterns'], '$path.patterns');
  final patterns = <PatternRef>[];
  for (var i = 0; i < patternsJson.length; i++) {
    patterns.add(_patternRef(patternsJson[i], '$path.patterns[$i]'));
  }
  final packagesJson = _arr(o['packages'], '$path.packages');
  final packages = <String>[];
  for (var i = 0; i < packagesJson.length; i++) {
    packages.add(_str(packagesJson[i], '$path.packages[$i]'));
  }
  return Architecture(primary: primary, patterns: patterns, packages: packages);
}

PatternRef _patternRef(JsonValue? v, String path) {
  final o = _obj(v, path);
  _keys(o, path, ['feature', 'pattern', 'reason'], []);
  final pattern = _str(o['pattern'], '$path.pattern');
  if (pattern != 'riverpod' && pattern != 'bloc') {
    _g1(path, 'pattern.pattern must be "riverpod" or "bloc"');
  }
  return PatternRef(
    feature: _str(o['feature'], '$path.feature'),
    pattern: pattern,
    reason: _str(o['reason'], '$path.reason'),
  );
}

Cell _cell(JsonValue? v, String path) {
  final o = _obj(v, path);
  _keys(o, path, ['id', 'ty'], ['from', 'init', 'live']);
  final hasInit = o['init'] != null;
  final hasFrom = o['from'] != null;
  final hasLive = o['live'] != null;
  final count = (hasInit ? 1 : 0) + (hasFrom ? 1 : 0) + (hasLive ? 1 : 0);
  if (count == 0) {
    _g1(path, 'a cell states "init", "from", or "live" — it states none');
  }
  if (count > 1) {
    _g1(path, 'a cell states exactly one of "init", "from", or "live" — multiple found');
  }
  final cid = _id(_str(o['id'], '\$path.id'), '\$path.id');
  final ty = _readTyJson(o['ty'], '\$path.ty');
  final init = hasInit ? _val(o['init'], '\$path.init') : null;
  final from = hasFrom ? _readExpr(o['from'], '\$path.from') : null;
  LiveConfig? live;
  if (hasLive) {
    final lo = _obj(o['live'], '\$path.live');
    _keys(lo, '\$path.live', ['uri'], ['parser']);
    final uri = _str(lo['uri'], '\$path.live.uri');
    final parser = lo['parser'] == null ? null : _readExpr(lo['parser'], '\$path.live.parser');
    live = LiveConfig(uri, parser);
  }
  return Cell(cid, ty, init: init, from: from, live: live);
}

EdgeData _edge(JsonValue? v, String path) {
  final o = _obj(v, path);
  _keys(o, path, ['dst', 'fn', 'slot', 'src']);
  final dst = _id(_str(o['dst'], '\$path.dst'), '\$path.dst');
  final fnName = _str(o['fn'], '\$path.fn');
  final fn = Ir.readFn(fnName);
  if (fn == null) _g1('\$path.fn', 'unknown fn "$fnName"');
  final slotName = _str(o['slot'], '\$path.slot');
  final slot = Ir.readSlot(slotName);
  if (slot == null) _g1('\$path.slot', 'unknown slot "$slotName"');
  final srcRaw = _str(o['src'], '\$path.src');
  final src = srcRaw.startsWith('.')
      ? SField(srcRaw.substring(1))
      : SCell(_id(srcRaw, '\$path.src'));
  return EdgeData(src, fn, dst, slot);
}

Node _node(JsonValue? v, String path, Map<String, Ty> cellTy) {
  final o = _obj(v, path);
  if (o['k'] == null) _g1(path, 'missing key "k"');
  final kName = _str(o['k'], '\$path.k');
  // The kind is walked first so a node with both an unknown kind and an
  // unknown role refuses on the kind; the role is read once the id is known.
  Node n;
  switch (kName) {
    case 'stack':
      _keys(o, path, ['dir', 'gap', 'id', 'k', 'kids']);
      final dirName = _str(o['dir'], '\$path.dir');
      final dir = Ir.readDir(dirName);
      if (dir == null) _g1('\$path.dir', 'unknown dir "$dirName"');
      final gap = _rank(o['gap'], '\$path.gap');
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      n = Node(nid, NStack(dir, gap, kids), style: _sty(o, path));
    case 'text':
      _keys(o, path, ['content', 'id', 'k']);
      final content = _str(o['content'], '\$path.content');
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      n = Node(nid, NText(content), style: _sty(o, path));
    case 'button':
      _keys(o, path, ['act', 'id', 'k', 'label']);
      final a = _act(o['act'], '\$path.act');
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final label = _str(o['label'], '\$path.label');
      n = Node(nid, NButton(label, a), style: _sty(o, path));
    case 'input':
      _keys(o, path, ['cell', 'id', 'k', 'placeholder']);
      final cell = _id(_str(o['cell'], '\$path.cell'), '\$path.cell');
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final placeholder = _str(o['placeholder'], '\$path.placeholder');
      n = Node(nid, NInput(cell, placeholder), style: _sty(o, path));
    case 'each':
      _keys(o, path, ['id', 'k', 'kids', 'src'], ['offset', 'limit']);
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final src = _id(_str(o['src'], '\$path.src'), '\$path.src');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      final offset = o['offset'] == null ? null : _readExpr(o['offset'], '\$path.offset');
      final limit = o['limit'] == null ? null : _readExpr(o['limit'], '\$path.limit');
      n = Node(nid, NEach(src, kids, offset: offset, limit: limit),
          style: _sty(o, path));
    case 'img':
      _keys(o, path, ['alt', 'id', 'k', 'src']);
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final src = _str(o['src'], '\$path.src');
      final alt = _str(o['alt'], '\$path.alt');
      n = Node(nid, NImg(src, alt), style: _sty(o, path));
    case 'grid':
      _keys(o, path, ['cols', 'gap', 'id', 'k', 'kids']);
      final cols = _colsOf(o['cols'], '\$path.cols');
      final gap = _rank(o['gap'], '\$path.gap');
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      n = Node(nid, NGrid(cols, gap, kids), style: _sty(o, path));
    case 'screen':
      _keys(o, path, ['at', 'id', 'k', 'kids']);
      final at = _id(_str(o['at'], '\$path.at'), '\$path.at');
      _atCell(at, path, cellTy);
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      _screens(kids, path);
      n = Node(nid, NScreen(at, kids), style: _sty(o, path));
    case 'if':
      _keys(o, path, ['id', 'k', 'kids', 'predicate']);
      final predicate = _id(_str(o['predicate'], '\$path.predicate'), '\$path.predicate');
      final nid = _id(_str(o['id'], '\$path.id'), '\$path.id');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      n = Node(nid, NIf(predicate, kids), style: _sty(o, path));
    default:
      _g1('\$path.k', 'unknown kind "$kName"');
  }
  return n;
}

ChildEntry _child(JsonValue? v, String path, Map<String, Ty> cellTy) {
  final o = _obj(v, path);
  if (o['k'] == null) _g1(path, 'missing key "k"');
  final kName = _str(o['k'], '\$path.k');
  final cid = _id(_str(o['id'], '\$path.id'), '\$path.id');
  final pos = _str(o['pos'], '\$path.pos');
  NodeKind k;
  switch (kName) {
    case 'stack':
      _keys(o, path, ['dir', 'gap', 'id', 'k', 'kids', 'pos']);
      final dirName = _str(o['dir'], '\$path.dir');
      final dir = Ir.readDir(dirName);
      if (dir == null) _g1('\$path.dir', 'unknown dir "$dirName"');
      final gap = _rank(o['gap'], '\$path.gap');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      k = NStack(dir, gap, kids);
    case 'text':
      _keys(o, path, ['content', 'id', 'k', 'pos']);
      final content = _str(o['content'], '\$path.content');
      k = NText(content);
    case 'button':
      _keys(o, path, ['act', 'id', 'k', 'label', 'pos']);
      final a = _act(o['act'], '\$path.act');
      final label = _str(o['label'], '\$path.label');
      k = NButton(label, a);
    case 'input':
      _keys(o, path, ['cell', 'id', 'k', 'placeholder', 'pos']);
      final cell = _id(_str(o['cell'], '\$path.cell'), '\$path.cell');
      final placeholder = _str(o['placeholder'], '\$path.placeholder');
      k = NInput(cell, placeholder);
    case 'each':
      _keys(o, path, ['id', 'k', 'kids', 'pos', 'src'], ['offset', 'limit']);
      final src = _id(_str(o['src'], '\$path.src'), '\$path.src');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      final offset = o['offset'] == null ? null : _readExpr(o['offset'], '\$path.offset');
      final limit = o['limit'] == null ? null : _readExpr(o['limit'], '\$path.limit');
      k = NEach(src, kids, offset: offset, limit: limit);
    case 'img':
      _keys(o, path, ['alt', 'id', 'k', 'pos', 'src']);
      final src = _str(o['src'], '\$path.src');
      final alt = _str(o['alt'], '\$path.alt');
      k = NImg(src, alt);
    case 'grid':
      _keys(o, path, ['cols', 'gap', 'id', 'k', 'kids', 'pos']);
      final cols = _colsOf(o['cols'], '\$path.cols');
      final gap = _rank(o['gap'], '\$path.gap');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      k = NGrid(cols, gap, kids);
    case 'screen':
      _keys(o, path, ['at', 'id', 'k', 'kids', 'pos']);
      final at = _id(_str(o['at'], '\$path.at'), '\$path.at');
      _atCell(at, path, cellTy);
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      _screens(kids, path);
      k = NScreen(at, kids);
    case 'if':
      _keys(o, path, ['id', 'k', 'kids', 'pos', 'predicate']);
      final predicate = _id(_str(o['predicate'], '\$path.predicate'), '\$path.predicate');
      final kidsJson = _arr(o['kids'], '\$path.kids');
      final kids = [
        for (var i = 0; i < kidsJson.length; i++)
          _child(kidsJson[i], '\$path.kids[$i]', cellTy)
      ];
      k = NIf(predicate, kids);
    default:
      _g1('\$path.k', 'unknown kind "$kName"');
  }
  final x = o['x'];
  final y = o['y'];
  return ChildEntry(cid, pos, k,
      style: _sty(o, path),
      role: _roleOf(o, path, cid),
      x: x == null ? null : _int(x, '\$path.x'),
      y: y == null ? null : _int(y, '\$path.y'));
}

ActionData _act(JsonValue? v, String path) {
  final o = _obj(v, path);
  if (o['a'] == null) _g1(path, 'missing key "a"');
  final aName = _str(o['a'], '\$path.a');
  switch (aName) {
    case 'set':
      _keys(o, path, ['a', 'cell', 'to']);
      return ASet(_id(_str(o['cell'], '\$path.cell'), '\$path.cell'),
          _val(o['to'], '\$path.to'));
    case 'toggle':
      if (o['path'] != null) {
        _keys(o, path, ['a', 'path']);
        return AToggle(_readPath(o['path'], '\$path.path'));
      } else {
        _keys(o, path, ['a', 'cell']);
        return AToggle(Path(
            _id(_str(o['cell'], '\$path.cell'), '\$path.cell'), const []));
      }
    case 'incr':
      _keys(o, path, ['a', 'cell']);
      return AIncr(_id(_str(o['cell'], '\$path.cell'), '\$path.cell'));
    case 'append':
      _keys(o, path, ['a', 'fields', 'list', 'seq']);
      final fj = _arr(o['fields'], '\$path.fields');
      return AAppend(
          _id(_str(o['list'], '\$path.list'), '\$path.list'),
          _id(_str(o['seq'], '\$path.seq'), '\$path.seq'),
          [
            for (var i = 0; i < fj.length; i++)
              _readAField(fj[i], '\$path.fields[$i]')
          ]);
    case 'drop':
      _keys(o, path, ['a', 'key', 'list']);
      return ADrop(_id(_str(o['list'], '\$path.list'), '\$path.list'),
          _readExpr(o['key'], '\$path.key'));
    case 'patch':
      _keys(o, path, ['a', 'path', 'to']);
      return APatch(_readPath(o['path'], '\$path.path'), _val(o['to'], '\$path.to'));
    case 'move':
      _keys(o, path, ['a', 'from', 'key', 'to'], ['before']);
      final before = o['before'] != null ? _str(o['before'], '\$path.before') : null;
      return AMove(
          _id(_str(o['from'], '\$path.from'), '\$path.from'),
          _id(_str(o['to'], '\$path.to'), '\$path.to'),
          _str(o['key'], '\$path.key'),
          before);
    case 'retry':
      _keys(o, path, ['a', 'inner'], ['baseDelayMs', 'maxAttempts']);
      final inner = _act(o['inner'], '\$path.inner');
      final maxAttempts = o['maxAttempts'] == null ? 3 : _int(o['maxAttempts'], '\$path.maxAttempts');
      final baseDelayMs = o['baseDelayMs'] == null ? 1000 : _int(o['baseDelayMs'], '\$path.baseDelayMs');
      if (maxAttempts <= 0) {
        _g1('\$path.maxAttempts', 'maxAttempts must be > 0, found $maxAttempts');
      }
      if (baseDelayMs < 0) {
        _g1('\$path.baseDelayMs', 'baseDelayMs must be >= 0, found $baseDelayMs');
      }
      return ARetry(inner, maxAttempts, baseDelayMs);
    default:
      _g1('\$path.a', 'unknown action "$aName"');
  }
}

Path _readPath(JsonValue? v, String path) {
  final pj = _obj(v, path);
  _keys(pj, path, ['root', 'steps']);
  final root = _id(_str(pj['root'], '\$path.root'), '\$path.root');
  final sj = _arr(pj['steps'], '\$path.steps');
  return Path(root, [
    for (var i = 0; i < sj.length; i++) _readStep(sj[i], '\$path.steps[$i]')
  ]);
}

AField _readAField(JsonValue? v, String path) {
  final o = _obj(v, path);
  _keys(o, path, ['from', 'name']);
  return AField(_str(o['name'], '\$path.name'), _readExpr(o['from'], '\$path.from'));
}

/// The five tag keys. Exactly one names where the value comes from; two is as
/// illegal as none. d counts composite constructors entered above this
/// expression, so MAX_EXPR bounds a root-to-leaf path.
const _tags = ['cell', 'field', 'fn', 'lit', 'op'];

Expr _readExpr(JsonValue? v, String path, [int d = 0]) {
  final o = _obj(v, path);
  final all = o.keys.toList()..sort(_compareUtf8);
  final tags = all.where((k) => _tags.contains(k)).toList();
  if (tags.isEmpty) {
    _g1(path,
        all.isEmpty ? 'an operand names no source' : 'unknown operand source "${all[0]}"');
  }
  if (tags.length > 1) {
    _g1(path, 'an operand names ${tags.length} sources: ${tags.join(", ")}');
  }
  switch (tags[0]) {
    case 'lit':
      _keys(o, path, ['lit']);
      return XLit(_val(o['lit'], '\$path.lit'));
    case 'cell':
      _keys(o, path, ['cell']);
      return XCell(_id(_str(o['cell'], '\$path.cell'), '\$path.cell'));
    case 'field':
      _keys(o, path, ['field']);
      return XField(_str(o['field'], '\$path.field'));
    case 'op':
      if (d + 1 > Ir.MAX_EXPR) {
        _g1(path, 'an expression nests past MAX_EXPR=${Ir.MAX_EXPR}');
      }
      _keys(o, path, ['l', 'op', 'r']);
      final name = _str(o['op'], '\$path.op');
      final op = Ir.readBin(name);
      if (op == null) _g1('\$path.op', 'unknown operator "$name"');
      return XBin(op, _readExpr(o['l'], '\$path.l', d + 1),
          _readExpr(o['r'], '\$path.r', d + 1));
    case 'fn':
      if (d + 1 > Ir.MAX_EXPR) {
        _g1(path, 'an expression nests past MAX_EXPR=${Ir.MAX_EXPR}');
      }
      final name = _str(o['fn'], '\$path.fn');
      if (name == 'filter') {
        // filter carries a payload (field + predicate), so it has no single-word
        // wire form — readFn refuses it and we read the predicate here. The gate-2
        // check (_predOperand) validates field existence + predicate type later.
        // The field name is a parameter, not a source, so it is keyed `on` —
        // `field` is a reserved tag (Gate 1 counts tag keys and rejects >1 source,
        // so {fn, field} at top level would refuse as "2 sources").
        _keys(o, path, ['fn', 'of', 'on', 'to']);
        return XFn(
          FFilter(Pred(
            _str(o['on'], '\$path.on'),
            _readExpr(o['to'], '\$path.to', d + 1),
          )),
          _readExpr(o['of'], '\$path.of', d + 1),
        );
      }
      if (name == 'sum') {
        // sum carries a payload (the int field to total), same `on`-keyed
        // parameter convention as filter. Gate 2 validates the field exists
        // and holds an int (checkFn's FSum rule).
        _keys(o, path, ['fn', 'of', 'on']);
        return XFn(
          FSum(_str(o['on'], '\$path.on')),
          _readExpr(o['of'], '\$path.of', d + 1),
        );
      }
      _keys(o, path, ['fn', 'of']);
      final f = Ir.readFn(name);
      if (f == null) _g1('\$path.fn', 'unknown fn "$name"');
      return XFn(f, _readExpr(o['of'], '\$path.of', d + 1));
    default:
      _g1(path, 'unknown operand source "${tags[0]}"');
  }
}

Step _readStep(JsonValue? v, String path) {
  final o = _obj(v, path);
  _keys(o, path, ['k', 'v']);
  final k = _str(o['k'], '\$path.k');
  final vv = _str(o['v'], '\$path.v');
  switch (k) {
    case 'key':
      return PKey(vv);
    case 'field':
      return PField(vv);
    case 'row':
      return PRow();
    default:
      _g1('\$path.k', 'unknown step kind "$k"');
  }
}

Ty _readTyJson(JsonValue? v, String path) => _readTyDepth(v, path, 0);

Ty _readTyDepth(JsonValue? v, String path, int depth) {
  if (v is JString) {
    final t = Ir.readTy(v.value);
    if (t == null) _g1(path, 'unknown ty "${v.value}"');
    return t;
  }
  if (v is! JsonObject) {
    _g1(path, 'expected a string or object for ty, found ${_found(v)}');
  }
  if (depth >= Ir.MAX_DEPTH) {
    _g1(path, 'type depth ${depth + 1} exceeds MAX_DEPTH=${Ir.MAX_DEPTH}');
  }
  final o = v.map;
  final t = _str(o['t'], '\$path.t');
  switch (t) {
    case 'list':
      return TList(_readTyDepth(o['of'], '\$path.of', depth + 1));
    case 'rec':
      final fieldsArr = _arr(o['fields'], '\$path.fields');
      return TRec([
        for (var i = 0; i < fieldsArr.length; i++)
          _readField(fieldsArr[i], '\$path.fields[$i]', depth + 1)
      ]);
    default:
      _g1(path, 'unknown composite ty "$t"');
  }
}

Field _readField(JsonValue? v, String path, int depth) {
  final o = _obj(v, path);
  _keys(o, path, ['name', 'ty']);
  return Field(_str(o['name'], '\$path.name'),
      _readTyDepth(o['ty'], '\$path.ty', depth));
}

Val _val(JsonValue? v, String path) {
  if (v is JInt) return VInt(v.value);
  if (v is JString) return VStr(v.value);
  if (v is JBool) return VBool(v.value);
  if (v is JsonObject) {
    final o = v.map;
    final t = _str(o['t'], '\$path.t');
    switch (t) {
      case 'list':
        _keys(o, path, ['items', 'of', 't']);
        final of = _readTyJson(o['of'], '\$path.of');
        final itemsArr = _arr(o['items'], '\$path.items');
        return VList(of, [
          for (var i = 0; i < itemsArr.length; i++) _val(itemsArr[i], '\$path.items[$i]')
        ]);
      case 'rec':
        _keys(o, path, ['fields', 't']);
        final fieldsArr = _arr(o['fields'], '\$path.fields');
        final m = <String, Val>{};
        for (var i = 0; i < fieldsArr.length; i++) {
          final fo = _obj(fieldsArr[i], '\$path.fields[$i]');
          _keys(fo, '\$path.fields[$i]', ['k', 'v']);
          m[_str(fo['k'], '\$path.fields[$i].k')] =
              _val(fo['v'], '\$path.fields[$i].v');
        }
        return VRec(m);
      default:
        _g1(path, 'unknown val kind "$t"');
    }
  }
  _g1(path, 'expected an integer, string, bool or object, found ${_found(v)}');
}

// ---------------------------------------------------------------------------
// Style reader — gate 1 for the optional "style" seat. The Dart Style model
// stores `border` as a Stroke (the Haxe Border paint is dropped) and `pad` as a
// Measure (the Dart vocabulary), so the reader maps the wire onto those seats.
// ---------------------------------------------------------------------------

SpaceRank _rank(JsonValue? v, String path) {
  if (v is JInt) _g1(path, 'a rank is a word, not an integer');
  final s = _str(v, path);
  final r = Ir.readRank(s);
  if (r == null) _g1(path, _badRank(s));
  return r;
}

String _badRank(String s) =>
    'rank "$s" is not one of: ${[for (final r in Ir.ranks) Ir.rankName(r)].join(", ")}';

/// "style" is the one optional node key; its absence is the canonical form.
Style _sty(Map<String, JsonValue> o, String path) {
  final v = o['style'];
  if (v == null) return const Style();
  return _style(v, '\$path.style');
}

Style _style(JsonValue? v, String path) {
  final o = _obj(v, path);
  final found = o.keys.toList();
  if (found.isEmpty) {
    _g1(path, '"style":{} is not canonical; an absent style is the canonical form');
  }
  found.sort(_compareUtf8);
  var s = const Style();
  for (final k in found) {
    final p = '\$path.$k';
    final fv = o[k];
    switch (k) {
      case 'bg':
        s = _withPaintBg(s, Scale.readPaint(_str(fv, p), p));
      case 'fg':
        s = _withPaintFg(s, Scale.readPaint(_str(fv, p), p));
      case 'border':
        // Dart Style.border is a Stroke (the Haxe Border paint is dropped).
        final bo = _obj(fv, p);
        s = _withBorder(s, Scale.readStroke(_str(bo['w'], '\$p.w'), '\$p.w'));
      case 'shadow':
        s = _withShadow(s, Scale.readElev(_str(fv, p), p));
      case 'measure':
        s = _withMeasure(s, Scale.readMeasure(_str(fv, p), p));
      case 'align':
        s = _withAlign(s, Scale.readAlign(_str(fv, p), p));
      case 'family':
        s = _withFamily(s, Scale.readFamily(_str(fv, p), p));
      case 'weight':
        s = _withWeight(s, Scale.readWeight(_str(fv, p), p));
      case 'track':
        s = _withTrack(s, Scale.readTrack(_str(fv, p), p));
      case 'motion':
        s = _withMotion(s, Scale.readMotion(_str(fv, p), p));
      case 'pad':
        // Dart Style.pad is a Measure (the Dart vocabulary); the Haxe pad was a
        // SpaceRank. The wire word is read as a measure here.
        s = _withPad(s, Scale.readMeasure(_str(fv, p), p));
      case 'radius':
        s = _withRadius(s, Scale.readRadius(_str(fv, p), p));
      case 'step':
        s = _withStep(s, _stepOf(fv, p));
      default:
        _g1(p, 'unknown key "$k"');
    }
  }
  return s;
}

TypeStep _stepOf(JsonValue? v, String path) {
  if (v is JInt) _g1(path, Scale.offStep(v.value));
  return Scale.readStep(_str(v, path), path);
}

Style _withPaintBg(Style s, Paint p) => Style(
    align: s.align,
    bg: p,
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
    weight: s.weight);

Style _withPaintFg(Style s, Paint p) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: s.family,
    fg: p,
    measure: s.measure,
    motion: s.motion,
    pad: s.pad,
    radius: s.radius,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withBorder(Style s, Stroke k) => Style(
    align: s.align,
    bg: s.bg,
    border: k,
    family: s.family,
    fg: s.fg,
    measure: s.measure,
    motion: s.motion,
    pad: s.pad,
    radius: s.radius,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withShadow(Style s, Elev e) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: s.family,
    fg: s.fg,
    measure: s.measure,
    motion: s.motion,
    pad: s.pad,
    radius: s.radius,
    shadow: e,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withMeasure(Style s, Measure m) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: s.family,
    fg: s.fg,
    measure: m,
    motion: s.motion,
    pad: s.pad,
    radius: s.radius,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withAlign(Style s, Align a) => Style(
    align: a,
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
    weight: s.weight);

Style _withFamily(Style s, Family f) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: f,
    fg: s.fg,
    measure: s.measure,
    motion: s.motion,
    pad: s.pad,
    radius: s.radius,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withWeight(Style s, Weight w) => Style(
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
    weight: w);

Style _withTrack(Style s, Track t) => Style(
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
    track: t,
    weight: s.weight);

Style _withMotion(Style s, Motion m) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: s.family,
    fg: s.fg,
    measure: s.measure,
    motion: m,
    pad: s.pad,
    radius: s.radius,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withPad(Style s, Measure m) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: s.family,
    fg: s.fg,
    measure: s.measure,
    motion: s.motion,
    pad: m,
    radius: s.radius,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withRadius(Style s, Radius r) => Style(
    align: s.align,
    bg: s.bg,
    border: s.border,
    family: s.family,
    fg: s.fg,
    measure: s.measure,
    motion: s.motion,
    pad: s.pad,
    radius: r,
    shadow: s.shadow,
    step: s.step,
    track: s.track,
    weight: s.weight);

Style _withStep(Style s, TypeStep t) => Style(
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
    step: t,
    track: s.track,
    weight: s.weight);

/// A column count is a member of a closed set, never an authored integer.
Cols _colsOf(JsonValue? v, String path) {
  if (v is JInt) _g1(path, 'a column count is a word, not an integer');
  final s = _str(v, path);
  final c = Ir.readCols(s);
  if (c == null) _g1(path, 'unknown column count "$s"; grids take 2, 3, 4, 6');
  return c;
}

/// A role is optional and absence is the canonical form, so "none" spelled out
/// is refused the way an empty style is.
Role _roleOf(Map<String, JsonValue> o, String path, String nid) {
  final v = o['role'];
  if (v == null) return Role.rNone;
  final p = '\$path.role';
  final s = _str(v, p);
  final r = Ir.readRole(s);
  if (r == null) {
    final domain = [
      for (final w in Ir.roles)
        if (w != Role.rNone) Ir.roleName(w)
    ].join(', ');
    _g1(p, 'unknown role "$s" on node "$nid"; roles: $domain');
  }
  if (r == Role.rNone) {
    _g1(p, 'role "none" on node "$nid" is not canonical; an absent role is the canonical form');
  }
  return r;
}

void _atCell(String at, String path, Map<String, Ty> cellTy) {
  if (!cellTy.containsKey(at)) _g1('\$path.at', 'no cell named "$at"');
  final held = cellTy[at]!;
  if (!Ir.eqTy(held, const TStr())) {
    _g1('\$path.at', 'router cell "$at" is ${Ir.tyName(held)}, a router needs str');
  }
}

/// Screens are named by their kid ids, so a router with none has nothing to
/// show and two with one name have no route between them.
void _screens(List<ChildEntry> kids, String path) {
  if (kids.isEmpty) _g1('\$path.kids', 'a router has no screens');
  final seen = <String, bool>{};
  for (var i = 0; i < kids.length; i++) {
    final kid = kids[i].id;
    if (seen.containsKey(kid)) {
      _g1('\$path.kids[$i].id', 'screen "$kid" is already declared');
    }
    seen[kid] = true;
  }
}

// ---------------------------------------------------------------------------
// Gate 2 — meaning: the graph is well-typed, references resolve, no node is
// written twice, no cycle, routers route, styles apply only where they mean.
// ---------------------------------------------------------------------------

App _graph(App a) {
  final cellTy = <String, Ty>{};
  for (var i = 0; i < a.cells.length; i++) {
    final c = a.cells[i];
    final cid = c.id;
    if (cellTy.containsKey(cid)) {
      _g2('cells[$i].id', 'cell "$cid" is already declared');
    }
    final init = c.init;
    if (init != null) {
      if (!Ir.eqTy(Ir.tyOf(init), c.ty)) {
        _g2('cells[$i].init',
            'cell "$cid" is ${Ir.tyName(c.ty)}, init holds ${Ir.tyName(Ir.tyOf(init))}');
      }
      _checkVal(init, c.ty, 'cells[$i].init');
    }
    _checkTy(c.ty, 'cells[$i].ty');
    cellTy[cid] = c.ty;
  }

  // Derived cells: their expression type must match their declared type.
  final derived = <String, bool>{};
  for (var i = 0; i < a.cells.length; i++) {
    final c = a.cells[i];
    final from = c.from;
    if (from != null) {
      final cid = c.id;
      derived[cid] = true;
      _checkNoField(from, 'cells[$i].from');
      final got = _exprTy(from, cellTy, 'cells[$i].from');
      if (got != null && !Ir.eqTy(got, c.ty)) {
        _g2('cells[$i].from',
            'cell "$cid" is ${Ir.tyName(c.ty)}, expression yields ${Ir.tyName(got)}');
      }
    }
  }

  _checkCycle(derived, a.cells);

  // The clock is a cell reference, checked once the cell table is complete.
  if (a.clock != null) {
    final cid = a.clock!;
    if (!cellTy.containsKey(cid)) _g2('clock', 'no cell named "$cid"');
    final held = cellTy[cid]!;
    if (!Ir.eqTy(held, const TInt())) {
      _g2('clock',
          'cell "$cid" is ${Ir.tyName(held)}, the clock wants ${Ir.tyName(const TInt())}');
    }
  }

  final kinds = <String, NodeKind>{};
  _index(a.root, kinds);

  final inEach = <String, bool>{};
  _indexInsideEach(a.root, inEach, false);

  for (var i = 0; i < a.edges.length; i++) {
    final e = a.edges[i];
    final p = 'edges[$i]';
    final dst = e.dst;
    if (!kinds.containsKey(dst)) _g2('$p.dst', 'no node named "$dst"');
    final src = e.src;
    if (src is SCell) {
      if (!cellTy.containsKey(src.id)) _g2('$p.src', 'no cell named "${src.id}"');
      final held = cellTy[src.id]!;
      final chk = Ir.check(e.fn, held);
      if (chk is CRefusal) {
        _g2('$p.fn', '${chk.msg}, cell "${src.id}" holds ${Ir.tyName(held)}');
      } else if (chk is COk) {
        if (!Ir.eqTy(chk.ty, Ir.slotTy(e.slot))) {
          _g2('$p.slot',
              '${Ir.fnName(e.fn)} yields ${Ir.tyName(chk.ty)}, slot ${Ir.slotName(e.slot)} wants ${Ir.tyName(Ir.slotTy(e.slot))}');
        }
      }
    } else if (src is SField) {
      if (!inEach.containsKey(dst)) {
        _g2('$p.src', 'field source ".${src.name}" has no enclosing NEach');
      }
    }
    final k = kinds[dst]!;
    if (!Ir.ownsSlot(k, e.slot)) {
      _g2('$p.slot',
          'slot ${Ir.slotName(e.slot)} belongs to a ${_owner(e.slot)} node, node "$dst" has kind ${Ir.kindName(k)}');
    }
  }

  // At most one writer per (node, slot).
  final seatWriter = <String, bool>{};
  for (var i = 0; i < a.edges.length; i++) {
    final e = a.edges[i];
    final seat = '${e.dst}\t${Ir.slotName(e.slot)}';
    if (seatWriter.containsKey(seat)) {
      _g2('edges[$i]', 'slot ${Ir.slotName(e.slot)} of node "${e.dst}" already has a writer');
    }
    seatWriter[seat] = true;
  }

  final rs = _routers(a);
  for (final r in rs) {
    Cell? initCell;
    for (final c in a.cells) {
      if (c.id == r.at) initCell = c;
    }
    final init = initCell?.init;
    if (init is VStr) {
      if (!r.kids.containsKey(init.value)) {
        _g2('${r.path}.at',
            'cell "${r.at}" opens on "${init.value}", which is not a screen of this router');
      }
    } else {
      _g2('${r.path}.at', 'cell "${r.at}" must open on a screen of this router');
    }
  }
  _routes(a.root.k, 'root', rs);

  _check(a.root, 'root', <String, bool>{}, cellTy, derived);
  if (a.v != 0) _g2('v', 'schema version must be 0, found ${a.v}');
  return a;
}

class _Router {
  final String at;
  final String path;
  final Map<String, bool> kids;
  const _Router(this.at, this.path, this.kids);
}

List<_Router> _routers(App a) {
  final out = <_Router>[];
  _walkRouters(a.root.k, 'root', out, false, false);
  return out;
}

void _walkRouters(NodeKind k, String path, List<_Router> out,
    bool inRouter, bool inEach) {
  switch (k) {
    case NScreen(at: final at, kids: final kids):
      if (inRouter) _g2(path, 'a router cannot stand inside another router');
      if (inEach) _g2(path, 'a router cannot stand inside a repeater');
      final ids = <String, bool>{};
      for (final kid in kids) {
        ids[kid.id] = true;
      }
      out.add(_Router(at, path, ids));
      for (var i = 0; i < kids.length; i++) {
        _walkRouters(kids[i].k, '\$path.kids[$i]', out, true, inEach);
      }
    case NEach(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _walkRouters(kids[i].k, '\$path.kids[$i]', out, inRouter, true);
      }
    case NStack(kids: final kids) || NIf(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _walkRouters(kids[i].k, '\$path.kids[$i]', out, inRouter, inEach);
      }
    case NGrid(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _walkRouters(kids[i].k, '\$path.kids[$i]', out, inRouter, inEach);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
  }
}

void _routes(NodeKind k, String path, List<_Router> rs) {
  switch (k) {
    case NButton(act: final act):
      if (act is ASet) {
        final to = act.to;
        for (final r in rs) {
          if (r.at != act.cell) continue;
          if (to is VStr) {
            if (!r.kids.containsKey(to.value)) {
              _g2('\$path.act.to', 'no screen named "${to.value}" on router "${r.path}"');
            }
          } else {
            _g2('\$path.act.to',
                'a screen is named by a str, cell "${r.at}" was set to ${Ir.tyName(Ir.tyOf(to))}');
          }
        }
      }
    case NStack(kids: final kids) || NIf(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _routes(kids[i].k, '\$path.kids[$i]', rs);
      }
    case NEach(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _routes(kids[i].k, '\$path.kids[$i]', rs);
      }
    case NGrid(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _routes(kids[i].k, '\$path.kids[$i]', rs);
      }
    case NScreen(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _routes(kids[i].k, '\$path.kids[$i]', rs);
      }
    case NText() || NInput() || NImg() || NPath():
  }
}

/// Gate 2 applicability: fg and step bind to text-bearing kinds; motion to
/// interactive kinds. Fields visited in canonical style key order.
void _applies(NodeKind k, Style s, String path) {
  if (s.fg != null) {
    switch (k) {
      case NStack():
        _g2('\$path.style.fg',
            'a stack bears no type; fg belongs to text-bearing nodes (text, button, input)');
      case NText() || NButton() || NInput() || NPath():
        {} // text-bearing nodes may carry a fg
      case NEach():
        _g2('\$path.style.fg',
            'a repeater bears no type; fg belongs to text-bearing nodes (text, button, input)');
      case NGrid():
        _g2('\$path.style.fg',
            'a grid bears no type; fg belongs to text-bearing nodes (text, button, input)');
      case NImg():
        _g2('\$path.style.fg',
            'an image bears no type; fg belongs to text-bearing nodes (text, button, input)');
      case NScreen():
        _g2('\$path.style.fg',
            'a router bears no type; fg belongs to text-bearing nodes (text, button, input)');
      case NIf():
        _g2('\$path.style.fg',
            'a conditional bears no type; fg belongs to text-bearing nodes (text, button, input)');
    }
  }
  if (s.motion != null) {
    switch (k) {
      case NStack():
        _g2('\$path.style.motion',
            'a stack has no state flips; motion belongs to interactive nodes (button, input)');
      case NText():
        _g2('\$path.style.motion',
            'a text node has no state flips; motion belongs to interactive nodes (button, input)');
      case NButton() || NInput():
        {} // interactive nodes may carry motion
      case NEach():
        _g2('\$path.style.motion',
            'a repeater has no state flips; motion belongs to interactive nodes (button, input)');
      case NGrid():
        _g2('\$path.style.motion',
            'a grid has no state flips; motion belongs to interactive nodes (button, input)');
      case NImg():
        _g2('\$path.style.motion',
            'an image has no state flips; motion belongs to interactive nodes (button, input)');
      case NPath():
        _g2('\$path.style.motion',
            'a path has no state flips; motion belongs to interactive nodes (button, input)');
      case NScreen():
        _g2('\$path.style.motion',
            'a router has no state flips; motion belongs to interactive nodes (button, input)');
      case NIf():
        _g2('\$path.style.motion',
            'a conditional has no state flips; motion belongs to interactive nodes (button, input)');
    }
  }
  if (s.step != null) {
    switch (k) {
      case NStack():
        _g2('\$path.style.step',
            'a stack bears no type; steps belong to text-bearing nodes (text, button, input)');
      case NText() || NButton() || NInput() || NPath():
        {} // text-bearing nodes may carry a step
      case NEach():
        _g2('\$path.style.step',
            'a repeater bears no type; steps belong to text-bearing nodes (text, button, input)');
      case NGrid():
        _g2('\$path.style.step',
            'a grid bears no type; steps belong to text-bearing nodes (text, button, input)');
      case NImg():
        _g2('\$path.style.step',
            'an image bears no type; steps belong to text-bearing nodes (text, button, input)');
      case NScreen():
        _g2('\$path.style.step',
            'a router bears no type; steps belong to text-bearing nodes (text, button, input)');
      case NIf():
        _g2('\$path.style.step',
            'a conditional bears no type; steps belong to text-bearing nodes (text, button, input)');
    }
  }
}

void _index(Node n, Map<String, NodeKind> kinds) {
  if (!kinds.containsKey(n.id)) kinds[n.id] = n.k;
  switch (n.k) {
    case NStack(kids: final kids) || NIf(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NEach(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NGrid(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NScreen(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
  }
}

void _indexEntry(ChildEntry e, Map<String, NodeKind> kinds) {
  if (!kinds.containsKey(e.id)) kinds[e.id] = e.k;
  switch (e.k) {
    case NStack(kids: final kids) || NIf(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NEach(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NGrid(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NScreen(kids: final kids):
      for (final kid in kids) {
        _indexEntry(kid, kinds);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
  }
}

void _indexInsideEach(Node n, Map<String, bool> inEach, bool inside) {
  switch (n.k) {
    case NStack(kids: final kids) || NIf(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, inside);
      }
    case NEach(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, true);
      }
    case NGrid(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, inside);
      }
    case NScreen(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, inside);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
  }
}

void _indexInsideEachEntry(ChildEntry e, Map<String, bool> inEach, bool inside) {
  if (inside) inEach[e.id] = true;
  switch (e.k) {
    case NStack(kids: final kids) || NIf(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, inside);
      }
    case NEach(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, true);
      }
    case NGrid(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, inside);
      }
    case NScreen(kids: final kids):
      for (final kid in kids) {
        _indexInsideEachEntry(kid, inEach, inside);
      }
    case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
  }
}

void _check(Node n, String path, Map<String, bool> seen, Map<String, Ty> cellTy,
    Map<String, bool> derived) {
  switch (n.k) {
    case NStack(kids: final kids):
      _dup(n, path, seen);
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NIf(predicate: final pred, kids: final kids):
      if (!cellTy.containsKey(pred)) _g2('\$path.predicate', 'no cell named "$pred"');
      final held = cellTy[pred]!;
      if (!Ir.eqTy(held, const TBool())) {
        _g2('\$path.predicate',
            'if predicate cell "$pred" is ${Ir.tyName(held)}, if needs a bool');
      }
      _dup(n, path, seen);
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NText():
      _dup(n, path, seen);
    case NPath():
      _dup(n, path, seen);
    case NButton(act: final act):
      _actTypes(act, path, cellTy, derived);
      _dup(n, path, seen);
    case NInput(cell: final cell):
      if (!cellTy.containsKey(cell)) _g2('\$path.cell', 'no cell named "$cell"');
      if (derived.containsKey(cell)) {
        _g2('\$path.cell', 'cell "$cell" is derived, inputs need an authored cell');
      }
      final held = cellTy[cell]!;
      if (held != const TStr()) {
        _g2('\$path.cell',
            'input binds cell "$cell" which is ${Ir.tyName(held)}, inputs need str');
      }
      _dup(n, path, seen);
    case NEach(src: final src, kids: final kids, offset: final off, limit: final lim):
      if (!cellTy.containsKey(src)) _g2('\$path.src', 'no cell named "$src"');
      final held = cellTy[src]!;
      if (held is! TList) {
        _g2('\$path.src',
            'each source cell "$src" is ${Ir.tyName(held)}, each needs a list');
      }
      _checkWindowExpr(off, path, cellTy, 'offset');
      _checkWindowExpr(lim, path, cellTy, 'limit');
      _dup(n, path, seen);
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NImg(alt: final alt):
      if (alt.isEmpty) {
        _g2('\$path.alt', 'image "${n.id}" has no alt; an image carries a description');
      }
      _dup(n, path, seen);
    case NGrid(kids: final kids):
      _dup(n, path, seen);
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NScreen(kids: final kids):
      _dup(n, path, seen);
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
  }
  _applies(n.k, n.style, path);
}

void _checkEntry(ChildEntry e, String path, Map<String, bool> seen,
    Map<String, Ty> cellTy, Map<String, bool> derived) {
  final eid = e.id;
  if (seen.containsKey(eid)) _g2('\$path.id', 'node "$eid" is already declared');
  seen[eid] = true;
  switch (e.k) {
    case NStack(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NIf(predicate: final pred, kids: final kids):
      if (!cellTy.containsKey(pred)) _g2('\$path.predicate', 'no cell named "$pred"');
      final held = cellTy[pred]!;
      if (!Ir.eqTy(held, const TBool())) {
        _g2('\$path.predicate',
            'if predicate cell "$pred" is ${Ir.tyName(held)}, if needs a bool');
      }
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NText():
      // No action seat.
      break;
    case NPath():
      // No action seat.
      break;
    case NButton(act: final act):
      _actTypes(act, path, cellTy, derived);
    case NInput(cell: final cell):
      if (!cellTy.containsKey(cell)) _g2('\$path.cell', 'no cell named "$cell"');
      if (derived.containsKey(cell)) {
        _g2('\$path.cell', 'cell "$cell" is derived, inputs need an authored cell');
      }
      final held = cellTy[cell]!;
      if (held != const TStr()) {
        _g2('\$path.cell',
            'input binds cell "$cell" which is ${Ir.tyName(held)}, inputs need str');
      }
    case NEach(src: final src, kids: final kids, offset: final off, limit: final lim):
      if (!cellTy.containsKey(src)) _g2('\$path.src', 'no cell named "$src"');
      final held = cellTy[src]!;
      if (held is! TList) {
        _g2('\$path.src',
            'each source cell "$src" is ${Ir.tyName(held)}, each needs a list');
      }
      _checkWindowExpr(off, path, cellTy, 'offset');
      _checkWindowExpr(lim, path, cellTy, 'limit');
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NImg(alt: final alt):
      if (alt.isEmpty) {
        _g2('\$path.alt', 'image "$eid" has no alt; an image carries a description');
      }
    case NGrid(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
    case NScreen(kids: final kids):
      for (var i = 0; i < kids.length; i++) {
        _checkEntry(kids[i], '\$path.kids[$i]', seen, cellTy, derived);
      }
  }
  _applies(e.k, e.style, path);
}

void _dup(Node n, String path, Map<String, bool> seen) {
  final nid = n.id;
  if (seen.containsKey(nid)) _g2('\$path.id', 'node "$nid" is already declared');
  seen[nid] = true;
}

/// Walks a declared type down a path. A key step and a row step both select an
/// element, so they type the same; only the row's identity differs, and
/// identity is a runtime fact.
Ty? _pathTy(Ty t, List<Step> steps) {
  var cur = t;
  for (final s in steps) {
    if (cur is TList && (s is PKey || s is PRow)) {
      cur = cur.of;
    } else if (cur is TRec && s is PField) {
      Ty? ft;
      for (final f in cur.fields) {
        if (f.name == s.name) ft = f.ty;
      }
      if (ft == null) return null;
      cur = ft;
    } else {
      return null;
    }
  }
  return cur;
}

/// The type an expression yields, or null when only the repeater's item could
/// say. An XField yields null because its type depends on the enclosing
/// repeater's element record.
Ty? _exprTy(Expr x, Map<String, Ty> cellTy, String path) {
  switch (x) {
    case XLit(value: final v):
      return Ir.tyOf(v);
    case XCell(cell: final c):
      if (!cellTy.containsKey(c)) _g2('\$path.cell', 'no cell named "$c"');
      return cellTy[c];
    case XField():
      return null;
    case XBin(op: final op, left: final l, right: final r):
      final lt = _exprTy(l, cellTy, '\$path.l');
      final rt = _exprTy(r, cellTy, '\$path.r');
      if (lt == null || rt == null) return null;
      switch (op) {
        case Bin.bAdd:
          if (Ir.eqTy(lt, const TStr()) && Ir.eqTy(rt, const TStr())) return const TStr();
          if (Ir.eqTy(lt, const TInt()) && Ir.eqTy(rt, const TInt())) return const TInt();
          _g2(path,
              '${Ir.binName(op)} wants two ints or two strs, left holds ${Ir.tyName(lt)}, right holds ${Ir.tyName(rt)}');
        case Bin.bSub || Bin.bMul || Bin.bDiv || Bin.bMod:
          if (Ir.eqTy(lt, const TInt()) && Ir.eqTy(rt, const TInt())) return const TInt();
          _g2(path,
              '${Ir.binName(op)} wants two ints, left holds ${Ir.tyName(lt)}, right holds ${Ir.tyName(rt)}');
      }
    case XFn(fn: final f, of: final of):
      final inn = _exprTy(of, cellTy, '\$path.of');
      if (inn == null) return null;
      final chk = Ir.check(f, inn);
      if (chk is COk) {
        _predOperand(f, inn, cellTy, path);
        return chk.ty;
      } else if (chk is CRefusal) {
        _g2(path, chk.msg);
      }
  }
  return null;
}

void _predOperand(Fn f, Ty inn, Map<String, Ty> cellTy, String path) {
  String field = '';
  Expr to = const XLit(VInt(0));
  switch (f) {
    case FFilter(pred: final p):
      field = p.field;
      to = p.to;
    default:
      return;
  }
  final fs = Ir.elemFields(inn);
  if (fs == null) return;
  final want = Ir.fieldTy(fs, field);
  if (want == null) return;
  final got = _exprTy(to, cellTy, '\$path.pred');
  if (got == null) return;
  if (!Ir.eqTy(got, want)) {
    _g2('\$path.pred',
        'filter "$field" is ${Ir.tyName(want)}, the operand holds ${Ir.tyName(got)}');
  }
}

/// Gate 2: offset/limit expressions must yield int. A null expression is
/// valid (means "no window"). An int literal is valid. A cell reference must
/// name an int cell.
void _checkWindowExpr(
    Expr? expr, String path, Map<String, Ty> cellTy, String label) {
  if (expr == null) return;
  final got = _exprTy(expr, cellTy, '\$path.$label');
  if (got != null && !Ir.eqTy(got, const TInt())) {
    _g2('\$path.$label',
        '$label is ${Ir.tyName(got)}, window wants an int');
  }
}

void _actTypes(ActionData act, String path, Map<String, Ty> cellTy,
    Map<String, bool> derived) {
  final cell = _actCell(act);
  if (!cellTy.containsKey(cell)) _g2('\$path.act.cell', 'no cell named "$cell"');
  if (derived.containsKey(cell)) {
    _g2('\$path.act.cell', 'cell "$cell" is derived, actions need an authored cell');
  }
  final held = cellTy[cell]!;
  switch (act) {
    case ASet(to: final to):
      if (!Ir.eqTy(Ir.tyOf(to), held)) {
        _g2('\$path.act.to',
            'cell "$cell" is ${Ir.tyName(held)}, to holds ${Ir.tyName(Ir.tyOf(to))}');
      }
      _checkVal(to, held, '\$path.act.to');
    case AToggle(path: final p):
      if (p.steps.isEmpty) {
        if (held != const TBool()) {
          _g2('\$path.act.cell', 'toggle needs a bool cell, "$cell" is ${Ir.tyName(held)}');
        }
      } else {
        final t = _pathTy(held, p.steps);
        if (t == null) {
          _g2('\$path.act.path', 'toggle path does not resolve in cell "$cell"');
        } else if (t != const TBool()) {
          _g2('\$path.act.path',
              'toggle needs a bool, the path holds ${Ir.tyName(t)}');
        }
      }
    case AIncr():
      if (held != const TInt()) {
        _g2('\$path.act.cell', 'incr needs an int cell, "$cell" is ${Ir.tyName(held)}');
      }
    case AAppend(list: final _, seq: final seq, fields: final fields):
      if (!cellTy.containsKey(seq)) _g2('\$path.act.seq', 'no cell named "$seq"');
      if (cellTy[seq] != const TInt()) {
        _g2('\$path.act.seq',
            'append counts keys with an int cell, "$seq" is ${Ir.tyName(cellTy[seq]!)}');
      }
      if (held is TList && held.of is TRec) {
        final fs = (held.of as TRec).fields;
        for (var i = 0; i < fields.length; i++) {
          final f = fields[i];
          if (f.name == 'key') {
            _g2('\$path.act.fields[$i].name', 'the key is issued by append, never authored');
          }
          Ty? want;
          for (final rf in fs) {
            if (rf.name == f.name) want = rf.ty;
          }
          if (want == null) {
            _g2('\$path.act.fields[$i].name',
                'field "${f.name}" is absent, the record carries ${Ir.fieldNames(fs)}');
          }
          final got = _exprTy(f.from, cellTy, '\$path.act.fields[$i].from');
          if (got != null && !Ir.eqTy(got, want)) {
            _g2('\$path.act.fields[$i].from',
                'field "${f.name}" is ${Ir.tyName(want)}, the operand holds ${Ir.tyName(got)}');
          }
        }
      } else if (held is TList) {
        _g2('\$path.act.list',
            'append builds a record, list "$cell" holds ${Ir.tyName(held.of)}');
      } else {
        _g2('\$path.act.list',
            'append needs a list cell, "$cell" is ${Ir.tyName(held)}');
      }
    case ADrop(key: final k):
      if (held is! TList) {
        _g2('\$path.act.list', 'drop needs a list cell, "$cell" is ${Ir.tyName(held)}');
      }
      final got = _exprTy(k, cellTy, '\$path.act.key');
      if (got != null && got != const TStr()) {
        _g2('\$path.act.key', 'drop names a row by key, the operand holds ${Ir.tyName(got)}');
      }
    case APatch():
      // Patches a record field inside a list element; no list cell to check here.
      break;
    case AMove(from: final fc, to: final tc):
      if (!cellTy.containsKey(fc)) _g2('\$path.act.from', 'no cell named "$fc"');
      if (!cellTy.containsKey(tc)) _g2('\$path.act.to', 'no cell named "$tc"');
      final fheld = cellTy[fc]!;
      final theld = cellTy[tc]!;
      if (fheld is! TList) {
        _g2('\$path.act.from', 'move needs a list source, "$fc" is ${Ir.tyName(fheld)}');
      }
      if (theld is! TList) {
        _g2('\$path.act.to', 'move needs a list destination, "$tc" is ${Ir.tyName(theld)}');
      }
    case ARetry(inner: final inner):
      // Recurse into the inner action — it carries the actual cell reference.
      _actTypes(inner, path, cellTy, derived);
  }
}

String _actCell(ActionData a) {
  switch (a) {
    case ASet(cell: final c):
      return c;
    case AToggle(path: final p):
      return p.root;
    case AIncr(cell: final c):
      return c;
    case AAppend(list: final l, seq: final _, fields: final _):
      return l;
    case ADrop(list: final l, key: final _):
      return l;
    case APatch(path: final p, to: final _):
      return p.root;
    case AMove(from: final f, to: final _, key: final _, before: final _):
      return f;
    case ARetry(inner: final inner):
      return _actCell(inner);
  }
}

void _checkCycle(Map<String, bool> derived, List<Cell> cells) {
  final deps = <String, List<String>>{};
  for (final c in cells) {
    if (c.from != null) deps[c.id] = Ir.exprCells(c.from!);
  }
  for (final c in cells) {
    if (c.from == null) continue;
    final gray = <String, bool>{};
    final ring = _visitCycle(c.id, deps, gray, []);
    if (ring != null) {
      _g2('cells[${_cellIndex(c.id, cells)}].from',
          'cell "${c.id}" would form a cycle: ${ring.join(" -> ")}');
    }
  }
}

List<String>? _visitCycle(String id, Map<String, List<String>> deps,
    Map<String, bool> gray, List<String> path) {
  gray[id] = true;
  path.add(id);
  final children = deps[id];
  if (children != null) {
    for (final child in children) {
      if (!deps.containsKey(child)) continue;
      if (gray.containsKey(child)) {
        final idx = path.indexOf(child);
        return [...path.sublist(idx), child];
      }
      final ring = _visitCycle(child, deps, gray, path);
      if (ring != null) return ring;
    }
  }
  gray.remove(id);
  path.removeLast();
  return null;
}

void _checkNoField(Expr x, String path) {
  switch (x) {
    case XField(name: final name):
      _g2('\$path.field', 'field source ".$name" has no enclosing NEach');
    case XBin(left: final l, right: final r):
      _checkNoField(l, '\$path.l');
      _checkNoField(r, '\$path.r');
    case XFn(of: final of):
      _checkNoField(of, '\$path.of');
    case XLit() || XCell():
  }
}

int _cellIndex(String id, List<Cell> cells) {
  for (var i = 0; i < cells.length; i++) {
    if (cells[i].id == id) return i;
  }
  return -1;
}

String _owner(Slot s) {
  switch (s) {
    case Slot.sText:
      return 'text';
    case Slot.sLabel:
      return 'button';
  }
}

/// A record used as a list element carries the reserved field "key" of type str:
/// item identity is a key, never a position.
void _checkTy(Ty t, String path) {
  switch (t) {
    case TInt() || TStr() || TBool():
      // Scalars carry no element record.
      break;
    case TList(of: final of):
      if (of is TRec) {
        final fields = of.fields;
        Ty? kt;
        for (final f in fields) {
          if (f.name == 'key') kt = f.ty;
        }
        if (kt == null) {
          _g2(path, 'list elements are records without the reserved field "key"');
        }
        if (!Ir.eqTy(kt, const TStr())) {
          _g2(path, 'reserved field "key" is str, found ${Ir.tyName(kt)}');
        }
      }
      _checkTy(of, '\$path.of');
    case TRec(fields: final fields):
      final sorted = Ir.sortFields(fields);
      for (var i = 0; i < sorted.length; i++) {
        _checkTy(sorted[i].ty, '\$path.fields[$i].ty');
      }
  }
}

String? _itemKey(Val v) {
  if (v is VRec) {
    final kv = v.fields['key'];
    if (kv is VStr) return kv.value;
    return null;
  }
  return null;
}

void _checkVal(Val v, Ty expected, String path) {
  if (v is VList && expected is TList) {
    final at = <String, int>{};
    for (var i = 0; i < v.items.length; i++) {
      final itemPath = '\$path.items[$i]';
      final itemTy = Ir.tyOf(v.items[i]);
      if (!Ir.eqTy(itemTy, expected.of)) {
        _g2(itemPath, 'expected ${Ir.tyName(expected.of)}, found ${Ir.tyName(itemTy)}');
      }
      final k = _itemKey(v.items[i]);
      if (k != null) {
        if (at.containsKey(k)) {
          _g2(path, 'duplicate key "$k" at items[${at[k]}] and items[$i]');
        }
        at[k] = i;
      }
      _checkVal(v.items[i], expected.of, itemPath);
    }
  }
}

// ---------------------------------------------------------------------------
// Shape guards — every seat guards null before kind. A missing key and a wrong
// type are the same refusal shape at the same path, so no caller null-checks
// ahead of a seat.
// ---------------------------------------------------------------------------

Map<String, JsonValue> _obj(JsonValue? v, String path) {
  if (v is! JsonObject) _g1(path, 'expected an object, found ${_found(v)}');
  return v.map;
}

List<JsonValue> _arr(JsonValue? v, String path) {
  if (v is! JArray) _g1(path, 'expected an array, found ${_found(v)}');
  return v.items;
}

String _str(JsonValue? v, String path) {
  if (v is! JString) _g1(path, 'expected a string, found ${_found(v)}');
  return v.value;
}

int _int(JsonValue? v, String path) {
  if (v is! JInt) _g1(path, 'expected an integer, found ${_found(v)}');
  return v.value;
}

/// Within one object: missing required keys first, then unknown keys — both in
/// canonical (sorted) order, so refusal choice is target-independent. An
/// optional key is admitted by `opt` and never required; "style" is admitted
/// for every node object centrally, a node being the object whose required set
/// names "k".
void _keys(Map<String, JsonValue> o, String path, List<String> required,
    [List<String>? opt]) {
  for (final k in required) {
    if (o[k] == null) _g1(path, 'missing key "$k"');
  }
  final allow = opt == null ? [...required] : [...required, ...opt];
  if (required.contains('k')) {
    allow.addAll(['style', 'role', 'x', 'y']);
  }
  final found = o.keys.toList()..sort(_compareUtf8);
  final prefix = path == '' ? '' : '$path.';
  for (final k in found) {
    if (!allow.contains(k)) _g1('$prefix$k', 'unknown key "$k"');
  }
}

String _found(JsonValue? v) {
  if (v == null) return 'nothing';
  return switch (v) {
    JNull() => 'null',
    JBool() => 'a bool',
    JInt() => 'an integer',
    JString() => 'a string',
    JArray() => 'an array',
    JsonObject() => 'an object',
  };
}

/// [a-z][a-z0-9-]{0,63}
String _id(String s, String path) {
  var ok = s.isNotEmpty && s.length <= 64;
  if (ok) {
    final c = s.codeUnitAt(0);
    ok = c >= 0x61 && c <= 0x7A; // a-z
  }
  var i = 1;
  while (ok && i < s.length) {
    final c = s.codeUnitAt(i);
    ok = (c >= 0x61 && c <= 0x7A) || // a-z
        (c >= 0x30 && c <= 0x39) || // 0-9
        c == 0x2D; // -
    i++;
  }
  if (!ok) _g1(path, 'id "$s" is not [a-z][a-z0-9-]{0,63}');
  return s;
}

int _compareUtf8(String a, String b) {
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
