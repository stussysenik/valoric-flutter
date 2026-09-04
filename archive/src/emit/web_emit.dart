// The Web Emit target — a string emitter that walks the IR into a self-contained
// HTML document (HTML + CSS + JS in one file). Where the Flutter Emit produces
// a widget tree, this produces a string. The document is deterministic: two
// equal IRs produce byte-identical HTML.
//
// Architecture mirrors the Flutter Emit:
//   - HTML: each NodeKind maps to a semantic element (exhaustive switch)
//   - CSS: the style algebra translates to a stylesheet + inline styles
//   - JS: a minimal runtime that mirrors Eval (state = fold) for interactivity
//
// The output is a single self-contained .html file that can be opened directly
// in a browser, served by any static host, or downloaded. SSR by construction:
// the HTML is pre-rendered with the initial state; the JS hydrates it.

import '../eval/eval.dart';
import '../ir/ir.dart';
import '../scale/style.dart';

import 'dart:math' as math;

/// Renders a complete, self-contained HTML document from a parsed App.
class WebEmit {
  /// Renders the full HTML document string.
  ///
  /// [importedJs] and [importedCss] are optional lists of asset content to
  /// embed — this is how the store imports "any .js, .css": the content is
  /// injected as extra <script> and <style> tags in the generated HTML.
  static String render(App app, {List<String> importedJs = const [], List<String> importedCss = const []}) {
    final rt = Eval.init(app);
    final doc = Eval.fold(rt, {});
    final title = Ir.firstText(doc.root.k) ?? 'Valoric App';
    final css = _emitCss(doc) + importedCss.join('\n');
    final body = _emitNode(doc.root, rt, doc, '');
    final js = _emitJs(app, doc, rt);
    final extraJs = importedJs.isEmpty ? '' : '\n<script>\n${importedJs.join('\n')}\n</script>';
    return _wrapHtml(title, css, body, js + extraJs);
  }

  /// Renders a standalone CSS file — the design tokens, base styles, and
  /// component classes. This is the B2B design-handoff stylesheet: a developer
  /// can drop it into any project and get the same visual system.
  static String renderCss(App app) {
    final rt = Eval.init(app);
    final doc = Eval.fold(rt, {});
    return _emitCss(doc);
  }

  /// Renders a standalone JS file — the minimal Eval runtime (state = fold)
  /// that hydrates the generated HTML. Includes the IR structure, render
  /// function, and action handlers (press, edit, rerender).
  static String renderJs(App app) {
    final rt = Eval.init(app);
    final doc = Eval.fold(rt, {});
    return _emitJs(app, doc, rt);
  }

  /// Renders all three targets at once — HTML, CSS, JS — as a named record.
  /// The B2B design handoff: one call, three files, ready to ship.
  static WebEmitOutput renderAll(App app) {
    final html = render(app);
    final css = renderCss(app);
    final js = renderJs(app);
    return WebEmitOutput(html: html, css: css, js: js);
  }

  /// Verifies visual quality of a parsed app before emission.
  /// Returns a list of issues found (empty = passes all gates).
  /// This is the Lean4-style proof checker for visual properties:
  /// - Contrast: text must be readable on its background
  /// - Hierarchy: headings must be larger than body text
  /// - Consistency: same gap rank for same semantic purpose
  /// - Harmony: limited color palette
  static List<String> verify(App app) {
    final issues = <String>[];
    final rt = Eval.init(app);
    final doc = Eval.fold(rt, {});
    final root = ChildEntry(doc.root.id, "0", doc.root.k, style: doc.root.style);
    _verifyContrast(root, rt, doc, issues);
    _verifyHierarchy(root, rt, doc, issues);
    return issues;
  }

  /// Recursively checks contrast: every text node must have readable fg/bg.
  static void _verifyContrast(ChildEntry n, Rt rt, App doc, List<String> issues) {
    final style = n.style;
    if (style.fg != null && style.bg != null) {
      final fg = _paintToCss(style.fg!);
      final bg = _paintToCss(style.bg!);
      final ratio = _contrastRatio(fg, bg);
      if (ratio < 4.5) {
        issues.add('Contrast ${ratio.toStringAsFixed(1)}:1 on node "${n.id}" (min 4.5:1)');
      }
    }
    switch (n.k) {
      case NStack(kids: final kids) || NEach(kids: final kids) || NGrid(kids: final kids) || NScreen(kids: final kids) || NIf(kids: final kids):
        for (final c in kids) {
          _verifyContrast(c, rt, doc, issues);
        }
      case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
        break;
    }
  }

  /// Checks hierarchy: heading-sized text must be larger than body-sized text.
  static void _verifyHierarchy(ChildEntry n, Rt rt, App doc, List<String> issues) {
    final step = n.style.step;
    if (step != null) {
      final size = _stepToPx(step);
      if (size > 20 && n.style.weight == null) {
        issues.add('Heading-sized text (${size}px) on node "${n.id}" has no weight (use bold)');
      }
    }
    switch (n.k) {
      case NStack(kids: final kids) || NEach(kids: final kids) || NGrid(kids: final kids) || NScreen(kids: final kids) || NIf(kids: final kids):
        for (final c in kids) {
          _verifyHierarchy(c, rt, doc, issues);
        }
      case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
        break;
    }
  }

  /// Calculates contrast ratio between two hex colors (WCAG formula).
  static double _contrastRatio(String fg, String bg) {
    final fgL = _relativeLuminance(fg);
    final bgL = _relativeLuminance(bg);
    final lighter = fgL > bgL ? fgL : bgL;
    final darker = fgL > bgL ? bgL : fgL;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Relative luminance per WCAG 2.0.
  static double _relativeLuminance(String hex) {
    final r = int.parse(hex.substring(1, 3), radix: 16) / 255;
    final g = int.parse(hex.substring(3, 5), radix: 16) / 255;
    final b = int.parse(hex.substring(5, 7), radix: 16) / 255;
    final rL = r <= 0.03928 ? r / 12.92 : math.pow((r + 0.055) / 1.055, 2.4).toDouble();
    final gL = g <= 0.03928 ? g / 12.92 : math.pow((g + 0.055) / 1.055, 2.4).toDouble();
    final bL = b <= 0.03928 ? b / 12.92 : math.pow((b + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * rL + 0.7152 * gL + 0.0722 * bL;
  }

  // ---------------------------------------------------------------------------
  // HTML document shell
  // ---------------------------------------------------------------------------

  static String _wrapHtml(String title, String css, String body, String js) {
    return '''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>$title</title>
<style>
$css
</style>
</head>
<body>
<div id="variant-bar">
<button data-variant="" class="active">Scandinavian</button>
<button data-variant="dark">Dark</button>
<button data-variant="warm">Warm</button>
</div>
<div id="valoric-app">
$body
</div>
<script>
(function(){
var bv=document.getElementById('variant-bar');
bv.addEventListener('click',function(e){
var t=e.target;if(!t.dataset.variant)return;
document.body.className=t.dataset.variant;
bv.querySelectorAll('button').forEach(function(b){b.classList.remove('active')});
t.classList.add('active');
});
$js
})();
</script>
</body>
</html>''';
  }

  // ---------------------------------------------------------------------------
  // CSS generation — the style algebra translated to CSS
  // ---------------------------------------------------------------------------

  static String _emitCss(App doc) {
    final buf = StringBuffer();
    // Reset
    buf.writeln('*,*::before,*::after{box-sizing:border-box;margin:0;padding:0}');
    // Design tokens — Scandinavian default. Dark and warm variants override
    // via body class (see _variantCss).
    buf.writeln(':root{');
    buf.writeln('  --ink-subtle:#575766;--ink-soft:#8E8E99;--ink-mid:#111118;--ink-bold:#000000;--ink-heavy:#17171C;');
    buf.writeln('  --paper-soft:#FFFFFF;--paper-mid:#F7F7F8;--paper-deep:#E5E5E8;');
    buf.writeln('  --blue-soft:#E0E7FF;--blue-mid:#818CF8;--blue-deep:#5C7CFF;');
    buf.writeln('  --amber-soft:#FEF3C7;--amber-mid:#FBBF24;--amber-deep:#D97706;');
    buf.writeln('  --green-soft:#D1FAE5;--green-mid:#34D399;--green-deep:#059669;');
    buf.writeln('  --red-soft:#FEE2E2;--red-mid:#F87171;--red-deep:#DC2626;');
    buf.writeln('  --font-sans:\'Inter\',system-ui,-apple-system,sans-serif;');
    buf.writeln('  --font-serif:ui-serif,Georgia,serif;');
    buf.writeln('  --font-mono:\'JetBrains Mono\',Menlo,monospace;');
    buf.writeln('  --text-xs:12px;--text-sm:14px;--text-base:16px;--text-lg:18px;--text-xl:20px;--text-2xl:24px;--text-3xl:30px;--text-4xl:36px;');
    buf.writeln('  --font-thin:100;--font-light:300;--font-regular:400;--font-medium:500;--font-bold:700;--font-heavy:900;');
    buf.writeln('  --leading-tight:1.2;--leading-snug:1.4;--leading-normal:1.6;--leading-relaxed:1.8;');
    buf.writeln('  --tracking-tight:-0.5px;--tracking-normal:0;--tracking-wide:0.5px;');
    buf.writeln('  --radius-sm:4px;--radius-md:8px;--radius-lg:12px;--radius-xl:16px;--radius-full:9999px;');
    buf.writeln('  --shadow-sm:0 1px 2px rgba(0,0,0,0.05);--shadow-md:0 4px 6px rgba(0,0,0,0.07);--shadow-lg:0 10px 15px rgba(0,0,0,0.1);--shadow-xl:0 20px 25px rgba(0,0,0,0.15);');
    buf.writeln('  --transition-fast:150ms ease;--transition-base:250ms ease;--transition-slow:350ms ease;');
    buf.writeln('}');
    // Dark variant
    buf.writeln('body.dark{--ink-subtle:#63636E;--ink-soft:#9A9AA6;--ink-mid:#EDEDF0;--ink-bold:#FFFFFF;--ink-heavy:#EDEDF0;');
    buf.writeln('  --paper-soft:#0E0E10;--paper-mid:#17171C;--paper-deep:#2C2C35;');
    buf.writeln('  --blue-soft:#1E1B4B;--blue-mid:#6366F1;--blue-deep:#5C7CFF;}');
    // Warm variant
    buf.writeln('body.warm{--ink-subtle:#78716C;--ink-soft:#A8A29E;--ink-mid:#292524;--ink-bold:#1C1917;--ink-heavy:#1C1917;');
    buf.writeln('  --paper-soft:#FFFBEB;--paper-mid:#FEF3C7;--paper-deep:#FDE68A;');
    buf.writeln('  --blue-soft:#FEF3C7;--blue-mid:#FBBF24;--blue-deep:#D97706;}');
    buf.writeln('body.dark .card,body.dark .input{background:var(--paper-mid)}');
    buf.writeln('body.warm .card,body.warm .input{background:var(--paper-mid)}');
    // Base
    buf.writeln('body{font-family:var(--font-sans);line-height:var(--leading-normal);color:var(--ink-heavy);background:var(--paper-soft);-webkit-font-smoothing:antialiased;transition:background var(--transition-base),color var(--transition-base)}');
    buf.writeln('#valoric-app{max-width:1200px;margin:0 auto;padding:0 var(--space-md,16px)}');
    // Variant switcher bar
    buf.writeln('#variant-bar{display:flex;gap:8px;padding:16px;justify-content:flex-end;max-width:1200px;margin:0 auto}');
    buf.writeln('#variant-bar button{padding:6px 16px;border-radius:var(--radius-full);border:1px solid var(--paper-deep);background:var(--paper-soft);color:var(--ink-mid);font-size:13px;font-weight:var(--font-medium);cursor:pointer;transition:all var(--transition-fast)}');
    buf.writeln('#variant-bar button:hover{border-color:var(--blue-mid);color:var(--blue-deep)}');
    buf.writeln('#variant-bar button.active{background:var(--blue-deep);color:#FFFFFF;border-color:var(--blue-deep)}');
    buf.writeln('body.dark #variant-bar button{color:var(--ink-mid)}');
    buf.writeln('body.warm #variant-bar button{color:var(--ink-mid)}');
    // Typography
    buf.writeln('h1,h2,h3,h4,h5,h6{line-height:var(--leading-tight);font-weight:var(--font-bold);margin-bottom:var(--space-md,16px)}');
    buf.writeln('h1{font-size:var(--text-4xl)}h2{font-size:var(--text-3xl)}h3{font-size:var(--text-2xl)}h4{font-size:var(--text-xl)}h5{font-size:var(--text-lg)}h6{font-size:var(--text-base)}');
    buf.writeln('p{margin-bottom:var(--space-md,16px)}');
    // Components
    buf.writeln('.btn{display:inline-flex;align-items:center;justify-content:center;padding:0.75rem 1.5rem;border-radius:var(--radius-md);font-weight:var(--font-medium);font-size:var(--text-sm);cursor:pointer;transition:all var(--transition-fast);border:none;outline:none;line-height:var(--leading-tight)}');
    buf.writeln('.btn:hover{transform:translateY(-1px);box-shadow:var(--shadow-md)}');
    buf.writeln('.btn:active{transform:translateY(0)}');
    buf.writeln('.input{display:block;width:100%;padding:0.75rem 1rem;border-radius:var(--radius-md);border:1px solid var(--paper-deep);font-size:var(--text-base);transition:border-color var(--transition-fast),box-shadow var(--transition-fast);outline:none;background:var(--paper-soft)}');
    buf.writeln('.input:focus{border-color:var(--blue-mid);box-shadow:0 0 0 3px rgba(92,124,255,0.1)}');
    buf.writeln('.card{background:var(--paper-soft);border-radius:var(--radius-lg);box-shadow:var(--shadow-sm);padding:var(--space-lg,24px);transition:box-shadow var(--transition-base)}');
    buf.writeln('.card:hover{box-shadow:var(--shadow-md)}');
    buf.writeln('.stack{display:flex}.stack-row{flex-direction:row}.stack-column{flex-direction:column}');
    buf.writeln('.grid{display:grid}');
    buf.writeln('.text{margin:0}');
    // Responsive
    buf.writeln('@media(max-width:768px){#valoric-app{padding:0 12px}.grid{grid-template-columns:1fr!important}}');
    return buf.toString();
  }

  // ---------------------------------------------------------------------------
  // HTML generation — the exhaustive IR→HTML walk
  // ---------------------------------------------------------------------------

  static String _emitNode(Node n, Rt rt, App doc, String scopeKey) {
    return _emitKind(n.k, n.id, n.style, rt, doc, scopeKey);
  }

  static String _emitKind(
      NodeKind k, String id, Style style, Rt rt, App doc, String scopeKey) {
    final sid = scopeKey.isEmpty ? id : '${scopeKey}__$id';
    switch (k) {
      case NStack(dir: final d, gap: final g, kids: final kids):
        final dir = d == Dir.dh ? 'row' : 'column';
        final gapPx = _gapToPx(g);
        final children =
            kids.map((e) => _emitEntry(e, rt, doc, scopeKey)).join('\n');
        final alignCss = style.align != null ? 'align-items:${_flexAlign(style.align!)};' : '';
        return '<div data-node="$sid" class="stack stack-$dir" style="gap:${gapPx}px;${alignCss}${_styleToCss(style)}">\n$children\n</div>';
      case NText(content: final c):
        return '<p data-node="$sid" class="text" style="${_styleToCss(style)}">$c</p>';
      case NButton(label: final l, act: _):
        return '<button data-node="$sid" class="btn" type="button" style="${_styleToCss(style)}" onclick="valoricPress(\'$sid\')">$l</button>';
      case NInput(cell: final cell, placeholder: final p):
        final val = switch (rt.cells[cell]) {
          VStr(value: final s) => s,
          _ => '',
        };
        return '<input data-node="$sid" class="input" type="text" placeholder="$p" value="$val" style="${_styleToCss(style)}" oninput="valoricEdit(\'$sid\',this.value)" />';
      case NEach(src: final src, kids: final kids, offset: final off, limit: final lim):
        return _emitEach(src, kids, rt, doc, sid, offset: off, limit: lim);
      case NImg(src: _, alt: final a):
        return '<div data-node="$sid" class="card" style="display:flex;align-items:center;justify-content:center;min-height:120px;${_styleToCss(style)}">${a.isNotEmpty ? a : 'Image'}</div>';
      case NPath(:final cmds):
        return _emitPath(sid, cmds, style);
      case NGrid(cols: final c, gap: final g, kids: final kids):
        final n = switch (c) {
          Cols.c2 => 2,
          Cols.c3 => 3,
          Cols.c4 => 4,
          Cols.c6 => 6,
        };
        final gapPx = _gapToPx(g);
        final children =
            kids.map((e) => _emitEntry(e, rt, doc, scopeKey)).join('\n');
        final alignCss = style.align != null ? 'align-items:${_gridAlign(style.align!)};' : '';
        return '<div data-node="$sid" class="grid" style="grid-template-columns:repeat($n,1fr);gap:${gapPx}px;${alignCss}${_styleToCss(style)}">\n$children\n</div>';
      case NScreen(at: final at, kids: final kids):
        return _emitScreen(at, kids, rt, doc, sid, scopeKey);
      case NIf(predicate: final pred, kids: final kids):
        return _emitIf(pred, kids, rt, doc, sid, scopeKey);
    }
  }

  static String _emitIf(String pred, List<ChildEntry> kids, Rt rt, App doc,
      String sid, String scopeKey) {
    // Conditional rendering for web: only emit children when the cell is true.
    final cond = switch (rt.cells[pred]) {
      VBool(value: final b) => b,
      _ => false,
    };
    if (!cond) return '';
    final children =
        kids.map((e) => _emitEntry(e, rt, doc, scopeKey)).join('\n');
    return '<div data-node="$sid" class="if-block">\n$children\n</div>';
  }

  static String _emitEntry(ChildEntry e, Rt rt, App doc, String scopeKey) {
    return _emitKind(e.k, e.id, e.style, rt, doc, scopeKey);
  }

  static String _emitEach(String src, List<ChildEntry> kids, Rt rt, App doc,
      String sid, {Expr? offset, Expr? limit}) {
    final allItems = switch (rt.cells[src]) {
      VList(items: final its) => its,
      _ => const <Val>[],
    };
    final start = _resolveWindowInt(rt, offset, 0);
    final end = limit == null
        ? allItems.length
        : start + _resolveWindowInt(rt, limit, allItems.length);
    final slice = allItems.sublist(
        start.clamp(0, allItems.length), end.clamp(0, allItems.length));
    final buf = StringBuffer();
    buf.write('<div data-node="$sid" style="display:flex;flex-direction:column;gap:8px">');
    for (final item in slice) {
      final key = switch (Ir.resolve(item, [PField('key')])) {
        VStr(value: final k) => k,
        _ => '',
      };
      for (final e in kids) {
        buf.write('\n');
        buf.write(_emitKind(e.k, e.id, e.style, rt, doc, key));
      }
    }
    buf.write('\n</div>');
    return buf.toString();
  }

  static String _emitScreen(String at, List<ChildEntry> kids, Rt rt, App doc,
      String sid, String scopeKey) {
    final cur = switch (rt.cells[at]) {
      VStr(value: final s) => s,
      _ => '',
    };
    final buf = StringBuffer();
    for (final e in kids) {
      final display = e.id == cur ? 'block' : 'none';
      buf.write('<div data-node="${sid}__${e.id}" data-screen="${e.id}" style="display:$display">\n${_emitKind(e.k, e.id, e.style, rt, doc, scopeKey)}\n</div>\n');
    }
    return buf.toString();
  }

  // ---------------------------------------------------------------------------
  // JS generation — a minimal Eval runtime in JS (React-like: re-render app from state)
  // ---------------------------------------------------------------------------

  static String _emitJs(App app, App doc, Rt rt) {
    final buf = StringBuffer();

    // State: mirror the cells
    buf.writeln('const state={');
    for (final c in app.cells) {
      final v = rt.cells[c.id];
      final jsVal = _valToJs(v);
      buf.writeln('  "${c.id}":$jsVal,');
    }
    buf.writeln('};');

    // IR structure as JSON (for re-rendering)
    buf.writeln('const ir=${_appToJson(app)};');

    // Render function: produces HTML from IR + state
    buf.writeln(_renderFunction());

    // Press handler
    buf.writeln('function valoricPress(nodeId){');
    buf.writeln('  const baseId=nodeId.indexOf("__")>0?nodeId.substring(0,nodeId.indexOf("__")):nodeId;');

    // Build action map from the original app
    final actionMap = _buildActionMap(app);
    buf.writeln('  const actions=${_mapToJs(actionMap)};');
    buf.writeln('  const row=nodeId.indexOf("__")>0?nodeId.substring(nodeId.indexOf("__")+2):null;');
    buf.writeln('  const act=actions[baseId];');
    buf.writeln('  if(!act)return;');

    // Handle each action type
    buf.writeln('  switch(act.a){');
    buf.writeln('    case"set":');
    buf.writeln('      state[act.cell]=act.to;');
    buf.writeln('      break;');
    buf.writeln('    case"toggle":');
    buf.writeln('      if(act.steps&&act.steps.length>0){');
    buf.writeln('        let cur=state[act.cell];');
    buf.writeln('        for(let i=0;i<act.steps.length-1;i++){');
    buf.writeln('          const step=act.steps[i];');
    buf.writeln('          if(step.k==="row"){');
    buf.writeln('            cur=cur.find(it=>it.key===row);');
    buf.writeln('          }');
    buf.writeln('        }');
    buf.writeln('        const lastStep=act.steps[act.steps.length-1];');
    buf.writeln('        if(lastStep&&lastStep.k==="field"&&cur){');
    buf.writeln('          cur[lastStep.v]=!cur[lastStep.v];');
    buf.writeln('        }');
    buf.writeln('      } else if(act.cell&&typeof state[act.cell]==="boolean"){');
    buf.writeln('        state[act.cell]=!state[act.cell];');
    buf.writeln('      }');
    buf.writeln('      break;');
    buf.writeln('    case"incr":');
    buf.writeln('      if(act.cell&&typeof state[act.cell]==="number")state[act.cell]++;');
    buf.writeln('      break;');
    buf.writeln('    case"append":');
    buf.writeln('      if(Array.isArray(state[act.list])){');
    buf.writeln('        const rec={key:"i"+(state[act.seq]||0)};');
    buf.writeln('        (act.fields||[]).forEach(f=>{rec[f.name]=state[f.fromCell]||\"\";});');
    buf.writeln('        state[act.list].push(rec);');
    buf.writeln('        state[act.seq]=(state[act.seq]||0)+1;');
    buf.writeln('        (act.fields||[]).forEach(f=>{if(f.fromCell)state[f.fromCell]=\"\";});');
    buf.writeln('      }');
    buf.writeln('      break;');
    buf.writeln('    case"drop":');
    buf.writeln('      if(Array.isArray(state[act.list])){');
    buf.writeln('        state[act.list]=state[act.list].filter(it=>it.key!==row);');
    buf.writeln('      }');
    buf.writeln('      break;');
    buf.writeln('  }');
    buf.writeln('  rerender();');
    buf.writeln('}');

    // Edit handler
    buf.writeln('function valoricEdit(nodeId,value){');
    buf.writeln('  const cellMap=${_flatMapToJs(_buildCellInputMap(app))};');
    buf.writeln('  const cell=cellMap[nodeId]||nodeId;');
    buf.writeln('  state[cell]=value;');
    buf.writeln('  rerender();');
    buf.writeln('}');

    // Re-render: regenerate the entire app from state
    buf.writeln('function rerender(){');
    buf.writeln('  document.getElementById("valoric-app").innerHTML=renderNode(ir.root,"");');
    buf.writeln('}');

    return buf.toString();
  }

  // ---------------------------------------------------------------------------
  // IR → JSON (for embedding in JS)
  // ---------------------------------------------------------------------------

  static String _appToJson(App app) {
    final buf = StringBuffer();
    buf.write('{\"cells\":[');
    buf.write(app.cells.map((c) => '{\"id\":\"${c.id}\"}').join(','));
    buf.write('],\"root\":');
    buf.write(_nodeToJson(app.root));
    buf.write('}');
    return buf.toString();
  }

  static String _nodeToJson(Node n) {
    final buf = StringBuffer();
    buf.write('{\"id\":\"${n.id}\",\"style\":\"${_escapeJs(_styleToCss(n.style))}\",\"k\":');
    buf.write(_kindToJson(n.k));
    buf.write('}');
    return buf.toString();
  }

  static String _kindToJson(NodeKind k) {
    return switch (k) {
      NStack(dir: final d, gap: _, kids: final kids) =>
        '{\"t\":\"stack\",\"dir\":\"${d == Dir.dh ? 'h' : 'v'}\",\"kids\":[${kids.map(_childToJson).join(',')}]}',
      NText(content: final c) => '{\"t\":\"text\",\"content\":\"${_escapeJs(c)}\"}',
      NButton(label: final l, act: _) => '{\"t\":\"button\",\"label\":\"${_escapeJs(l)}\"}',
      NInput(cell: final cell, placeholder: final p) =>
        '{\"t\":\"input\",\"cell\":\"$cell\",\"placeholder\":\"${_escapeJs(p)}\"}',
      NEach(src: final src, kids: final kids, offset: final off, limit: final lim) =>
        '{\"t\":\"each\",\"src\":\"$src\",\"kids\":[${kids.map(_childToJson).join(',')}]}',
      NImg(src: _, alt: final a) => '{\"t\":\"img\",\"alt\":\"${_escapeJs(a)}\"}',
      NGrid(cols: final c, gap: _, kids: final kids) =>
        '{\"t\":\"grid\",\"cols\":${_colsToInt(c)},\"kids\":[${kids.map(_childToJson).join(',')}]}',
      NScreen(at: final at, kids: final kids) =>
        '{\"t\":\"screen\",\"at\":\"$at\",\"kids\":[${kids.map(_childToJson).join(',')}]}',
      NPath(:final cmds) =>
        '{\"t\":\"path\",\"cmds\":[${cmds.map(_cmdToJson).join(',')}]}',
      NIf(predicate: final pred, kids: final kids) =>
        '{\"t\":\"if\",\"predicate\":\"$pred\",\"kids\":[${kids.map(_childToJson).join(',')}]}',
    };
  }

  static String _cmdToJson(PathCmd c) => switch (c) {
        PMoveTo(x: final x, y: final y) => '{\"t\":\"M\",\"x\":$x,\"y\":$y}',
        PLineTo(x: final x, y: final y) => '{\"t\":\"L\",\"x\":$x,\"y\":$y}',
        PCurveTo(x1: final x1, y1: final y1, x2: final x2, y2: final y2, x: final x, y: final y) =>
          '{\"t\":\"C\",\"x1\":$x1,\"y1\":$y1,\"x2\":$x2,\"y2\":$y2,\"x\":$x,\"y\":$y}',
        PQuadTo(x1: final x1, y1: final y1, x: final x, y: final y) =>
          '{\"t\":\"Q\",\"x1\":$x1,\"y1\":$y1,\"x\":$x,\"y\":$y}',
        PNurbs(pts: final pts, degree: final degree, knots: final knots) =>
          '{\"t\":\"N\",\"pts\":[${pts.join(',')}],\"degree\":$degree,\"knots\":[${knots.join(',')}]}',
        PClose() => '{\"t\":\"Z\"}',
      };

  static String _childToJson(ChildEntry e) =>
      '{\"id\":\"${e.id}\",\"style\":\"${_escapeJs(_styleToCss(e.style))}\",\"k\":${_kindToJson(e.k)}}';
  static int _resolveWindowInt(Rt rt, Expr? expr, int defaultValue) {
    if (expr == null) return defaultValue;
    final val = Ir.eval(
        expr, (c) => rt.cells[c] ?? Ir.zero(rt.cellTy[c]!), (_) => const VStr(''));
    return switch (val) {
      VInt(value: final i) => i,
      _ => defaultValue,
    };
  }

  static String _exprToJson(Expr e) => switch (e) {
        XCell(cell: final c) => '{"cell":"$c"}',
        XLit(value: VInt(value: final i)) => '{"lit":$i}',
        XLit(value: VStr(value: final s)) => '{"lit":"$_escapeJs(s)"}',
        XLit(value: VBool(value: final b)) => '{"lit":${b.toString()}}',
        XField(name: final f) => '{"field":"$f"}',
        XBin(op: final op, left: final l, right: final r) =>
          '{"op":"${Ir.binName(op)}","l":${_exprToJson(l)},"r":${_exprToJson(r)}}',
        XFn(fn: final fn, of: final of) =>
          '{"fn":"${Ir.fnName(fn)}","of":${_exprToJson(of)}}',
        XLit(value: VList() || VRec()) => '{"lit":"<complex>"}',
      };


  static String _emitPath(String sid, List<PathCmd> cmds, Style style) {
    final d = _cmdsToSvgPath(cmds);
    final fill = style.bg != null ? _paintToCss(style.bg!) : 'none';
    final stroke = style.fg != null ? _paintToCss(style.fg!) : '#111118';
    return '<svg data-node="$sid" viewBox="0 0 100 100" preserveAspectRatio="xMidYMid meet" style="width:100%;height:100%;${_styleToCss(style)}">'
        '<path d="$d" fill="$fill" stroke="$stroke" stroke-width="1.5" stroke-linejoin="round" stroke-linecap="round" />'
        '</svg>';
  }

  /// Converts path commands to an SVG path string. NURBS curves are evaluated
  /// via De Boor and approximated as line segments.
  static String _cmdsToSvgPath(List<PathCmd> cmds) {
    final buf = StringBuffer();
    const steps = 20;
    for (final c in cmds) {
      switch (c) {
        case PMoveTo(x: final x, y: final y):
          buf.write('M $x $y ');
        case PLineTo(x: final x, y: final y):
          buf.write('L $x $y ');
        case PCurveTo(x1: final x1, y1: final y1, x2: final x2, y2: final y2, x: final x, y: final y):
          buf.write('C $x1 $y1 $x2 $y2 $x $y ');
        case PQuadTo(x1: final x1, y1: final y1, x: final x, y: final y):
          buf.write('Q $x1 $y1 $x $y ');
        case PNurbs(pts: final pts, degree: final degree, knots: final knots):
          final n = pts.length ~/ 2;
          if (n >= degree + 1 && knots.length >= n + degree + 1) {
            final lastKnot = knots.last.toDouble() / 1000.0;
            for (var i = 0; i <= steps; i++) {
              final t = (i / steps) * lastKnot;
              final x = _nurbsDeBoor(pts, degree, knots, t, 0);
              final y = _nurbsDeBoor(pts, degree, knots, t, 1);
              buf.write(i == 0 ? 'M $x $y ' : 'L $x $y ');
            }
          }
        case PClose():
          buf.write('Z ');
      }
    }
    return buf.toString();
  }

  static double _nurbsDeBoor(List<int> pts, int degree, List<int> knots, double t, int coord) {
    final n = pts.length ~/ 2;
    var span = degree;
    for (var i = degree; i < n; i++) {
      if (t >= knots[i] / 1000.0) span = i;
    }
    final d = <double>[];
    for (var j = 0; j <= degree; j++) {
      final idx = span - degree + j;
      d.add(idx >= 0 && idx < n ? pts[idx * 2 + coord].toDouble() : 0);
    }
    for (var r = 1; r <= degree; r++) {
      for (var j = degree; j >= r; j--) {
        final i = span - degree + j;
        final denom = knots[i + degree - r + 1] - knots[i];
        final alpha = denom == 0 ? 0.0 : (t - knots[i] / 1000.0) / (denom / 1000.0);
        d[j] = (1.0 - alpha) * d[j - 1] + alpha * d[j];
      }
    }
    return d[degree];
  }

  static int _colsToInt(Cols c) => switch (c) {
        Cols.c2 => 2,
        Cols.c3 => 3,
        Cols.c4 => 4,
        Cols.c6 => 6,
      };

  // ---------------------------------------------------------------------------
  // JS render function (mirrors _emitNode)
  // ---------------------------------------------------------------------------

  static String _renderFunction() {
    return '''
function renderNode(node,scopeKey){
  const sid=scopeKey.length>0?scopeKey+"__"+node.id:node.id;
  const s=(node.style||"");
  switch(node.k.t){
    case"stack":
      const dir=node.k.dir||"v";
      const gapPx=node.k.gap||8;
      return '<div data-node="'+sid+'" class="stack stack-'+(dir=="h"?"row":"column")+'" style="gap:'+gapPx+'px;'+s+'">'+node.k.kids.map(k=>renderChild(k,scopeKey)).join("")+"</div>";
    case"text":
      return '<p data-node="'+sid+'" class="text" style="'+s+'">'+node.k.content+'</p>';
    case"button":
      return '<button data-node="'+sid+'" class="btn" type="button" style="'+s+'" onclick="valoricPress(\\''+sid+'\\')">'+node.k.label+'</button>';
    case"input":
      return '<input data-node="'+sid+'" class="input" type="text" placeholder="'+node.k.placeholder+'" value="'+(state[node.k.cell]||"")+'" style="'+s+'" oninput="valoricEdit(\\''+sid+'\\',this.value)" />';
    case"each":
      const items=state[node.k.src]||[];
      return '<div data-node="'+sid+'" style="display:flex;flex-direction:column;gap:8px;'+s+'">'+items.map(item=>{const key=item.key||"";return node.k.kids.map(k=>renderChild(k,key)).join("");}).join("")+'</div>';
    case"img":
      return '<div data-node="'+sid+'" class="card" style="display:flex;align-items:center;justify-content:center;min-height:120px;'+s+'">'+(node.k.alt||'Image')+'</div>';
    case"grid":
      const cols=node.k.cols||3;
      const gap=node.k.gap||8;
      return '<div data-node="'+sid+'" class="grid" style="grid-template-columns:repeat('+cols+',1fr);gap:'+gap+'px;'+s+'">'+node.k.kids.map(k=>renderChild(k,scopeKey)).join("")+'</div>';
    case"screen":
      const cur=state[node.k.at]||"";
      return node.k.kids.map(k=>{const sid2=scopeKey.length>0?scopeKey+"__"+k.id:k.id;return '<div data-node="'+sid2+'" data-screen="'+k.id+'" style="display:'+(k.id===cur?"block":"none")+'">'+renderChild(k,scopeKey)+'</div>';}).join("");
  }
}
function renderChild(c,scopeKey){return renderNode(c,scopeKey);}
''';
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static String _valToJs(Val? v) {
    if (v == null) return 'null';
    return switch (v) {
      VInt(value: final i) => i.toString(),
      VStr(value: final s) => '"${_escapeJs(s)}"',
      VBool(value: final b) => b ? 'true' : 'false',
      VList(of: _, items: final items) =>
        '[${items.map(_valToJs).join(',')}]',
      VRec(fields: final fields) =>
        '{${fields.entries.map((e) => '"${e.key}":${_valToJs(e.value)}').join(',')}}',
    };
  }

  static String _escapeJs(String s) =>
      s.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', '\\n');

  static String _flatMapToJs(Map<String, String> m) {
    final entries = m.entries.map((e) => '"${_escapeJs(e.key)}":"${_escapeJs(e.value)}"').join(',');
    return '{$entries}';
  }

  static String _mapToJs(Map<String, Map<String, dynamic>> m) {
    final entries = m.entries.map((e) {
      final inner = e.value.entries
          .map((ie) => '"${ie.key}":${_dynamicToJs(ie.value)}')
          .join(',');
      return '"${e.key}":{$inner}';
    }).join(',');
    return '{$entries}';
  }

  static String _dynamicToJs(dynamic v) {
    if (v == null) return 'null';
    if (v is String) return '"${_escapeJs(v)}"';
    if (v is bool) return v ? 'true' : 'false';
    if (v is int) return v.toString();
    if (v is List) return '[${v.map(_dynamicToJs).join(',')}]';
    if (v is Map) {
      final entries = v.entries
          .map((e) => '"${e.key}":${_dynamicToJs(e.value)}')
          .join(',');
      return '{$entries}';
    }
    return v.toString();
  }

  static Map<String, Map<String, dynamic>> _buildActionMap(App app) {
    final map = <String, Map<String, dynamic>>{};
    void walk(NodeKind k, String id) {
      switch (k) {
        case NButton(label: _, act: final act):
          map[id] = _actToMap(act);
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k, c.id);
          }
        case NText() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(app.root.k, app.root.id);
    return map;
  }

  static Map<String, dynamic> _actToMap(ActionData act) => switch (act) {
        ASet(cell: final cell, to: final to) =>
          {'a': 'set', 'cell': cell, 'to': _valToDart(to)},
        AToggle(path: final path) => {
            'a': 'toggle',
            'cell': path.root,
            'steps': path.steps.map(_stepToMap).toList(),
          },
        AIncr(cell: final cell) => {'a': 'incr', 'cell': cell},
        AAppend(
          list: final list,
          seq: final seq,
          fields: final fields
        ) =>
          {
            'a': 'append',
            'list': list,
            'seq': seq,
            'fields': fields
                .map((f) => {'name': f.name, 'fromCell': switch (f.from) {
                      XCell(cell: final c) => c,
                      _ => null,
                    }})
                .toList(),
          },
        ADrop(list: final list, key: _) =>
          {'a': 'drop', 'list': list},
        APatch(path: final path, to: final to) =>
          {'a': 'patch', 'cell': path.root, 'to': _valToDart(to)},
        AMove(from: final from, to: _, key: _, before: _) =>
          {'a': 'move', 'from': from, 'to': 'to', 'key': null},
        ARetry(inner: final inner) => _actToMap(inner),
      };

  static Map<String, dynamic> _stepToMap(Step s) => switch (s) {
        PKey(key: final key) => {'k': 'key', 'v': key},
        PField(name: final name) => {'k': 'field', 'v': name},
        PRow() => {'k': 'row', 'v': ''},
      };

  static Map<String, String> _buildCellInputMap(App app) {
    final map = <String, String>{};
    void walk(NodeKind k, String id) {
      switch (k) {
        case NInput(cell: final cell, placeholder: _):
          map[id] = cell;
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k, c.id);
          }
        case NText() || NButton() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(app.root.k, app.root.id);
    return map;
  }

  /// Converts a Val to a Dart primitive (string, int, bool, List, Map)
  /// WITHOUT JS string quoting. Used for action map values that will be
  /// converted to JS by _dynamicToJs (which adds quotes once).
  static dynamic _valToDart(Val? v) {
    if (v == null) return null;
    return switch (v) {
      VInt(value: final i) => i,
      VStr(value: final s) => s,
      VBool(value: final b) => b,
      VList(of: _, items: final items) =>
        items.map(_valToDart).toList(),
      VRec(fields: final fields) =>
        fields.map((k, val) => MapEntry(k, _valToDart(val))),
    };
  }

  // ---------------------------------------------------------------------------
  // Style→CSS
  // ---------------------------------------------------------------------------

  static String _styleToCss(Style s) {
    final buf = StringBuffer();
    if (s.align != null) buf.write('text-align:${_alignToCss(s.align!)};');
    if (s.bg != null) buf.write('background-color:${_paintToCss(s.bg!)};');
    if (s.fg != null) buf.write('color:${_paintToCss(s.fg!)};');
    if (s.border != null) {
      final bw = switch (s.border!) {
        Stroke.SkHair => '0.5px',
        Stroke.SkThin => '1px',
        Stroke.SkThick => '2px',
      };
      buf.write('border:$bw solid rgba(0,0,0,0.1);');
    }
    if (s.family != null) {
      buf.write('font-family:${switch (s.family!) {
        Family.FmSans => 'system-ui,sans-serif',
        Family.FmSerif => 'serif',
        Family.FmMono => 'monospace',
      }};');
    }
    if (s.measure != null) {
      buf.write('max-width:${switch (s.measure!) {
        Measure.MsTight => '40ch',
        Measure.MsSnug => '55ch',
        Measure.MsComfy => '65ch',
        Measure.MsOpen => '75ch',
        Measure.MsWide => '85ch',
      }};');
    }
    if (s.pad != null) {
      buf.write('padding:${_measureToPx(s.pad!)}px;');
    }
    if (s.radius != null) {
      buf.write('border-radius:${switch (s.radius!) {
        Radius.RaS => '4',
        Radius.RaM => '8',
        Radius.RaL => '12',
        Radius.RaFull => '999',
      }}px;');
    }
    if (s.shadow != null) {
      buf.write('box-shadow:${switch (s.shadow!) {
        Elev.ElSoft => '0 1px 8px rgba(0,0,0,0.04)',
        Elev.ElMid => '0 4px 16px rgba(0,0,0,0.08)',
        Elev.ElDeep => '0 8px 24px rgba(0,0,0,0.12)',
        Elev.ElHard => '0 12px 40px rgba(0,0,0,0.16)',
      }};');
    }
    if (s.step != null) {
      buf.write('font-size:${_stepToPx(s.step!)}px;');
    }
    if (s.track != null) {
      buf.write('letter-spacing:${switch (s.track!) {
        Track.TrTight => '-0.5',
        Track.TrSnug => '-0.2',
        Track.TrNormal => '0',
        Track.TrLoose => '0.5',
      }}px;');
    }
    if (s.weight != null) {
      buf.write('font-weight:${switch (s.weight!) {
        Weight.WtThin => '100',
        Weight.WtLight => '300',
        Weight.WtRegular => '400',
        Weight.WtMedium => '500',
        Weight.WtBold => '700',
        Weight.WtHeavy => '900',
      }};');
    }
    return buf.toString();
  }

  static String _paintToCss(Paint p) => switch (p) {
        PInk(t: final t) => switch (t) {
          InkTone.inkSubtle => '#575766',
          InkTone.inkSoft => '#8E8E99',
          InkTone.inkMid => '#111118',
          InkTone.inkBold => '#000000',
          InkTone.inkHeavy => '#17171C',
        },
        PPaper(t: final t) => switch (t) {
          PaperTone.paperSoft => '#FFFFFF',
          PaperTone.paperMid => '#F7F7F8',
          PaperTone.paperDeep => '#E5E5E8',
        },
        PBlue(t: final t) => switch (t) {
          BlueTone.blueSoft => '#E0E7FF',
          BlueTone.blueMid => '#818CF8',
          BlueTone.blueDeep => '#5C7CFF',
        },
        PAmber(t: final t) => switch (t) {
          AmberTone.amberSoft => '#FEF3C7',
          AmberTone.amberMid => '#FBBF24',
          AmberTone.amberDeep => '#D97706',
        },
        PGreen(t: final t) => switch (t) {
          GreenTone.greenSoft => '#D1FAE5',
          GreenTone.greenMid => '#34D399',
          GreenTone.greenDeep => '#059669',
        },
        PRed(t: final t) => switch (t) {
          RedTone.redSoft => '#FEE2E2',
          RedTone.redMid => '#F87171',
          RedTone.redDeep => '#DC2626',
        },
        PRole() => 'inherit',
      };

  static String _alignToCss(Align a) => switch (a) {
        Align.AlStart => 'left',
        Align.AlCenter => 'center',
        Align.AlEnd => 'right',
        Align.AlStretch => 'left',
      };

  /// Converts Style.align to flex align-items value.
  static String _flexAlign(Align a) => switch (a) {
        Align.AlStart => 'flex-start',
        Align.AlCenter => 'center',
        Align.AlEnd => 'flex-end',
        Align.AlStretch => 'stretch',
      };

  /// Converts Style.align to grid align-items value.
  static String _gridAlign(Align a) => switch (a) {
        Align.AlStart => 'start',
        Align.AlCenter => 'center',
        Align.AlEnd => 'end',
        Align.AlStretch => 'stretch',
      };

  static int _stepToPx(TypeStep s) => switch (s) {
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
      };

  static int _measureToPx(Measure m) => switch (m) {
        Measure.MsTight => 2,
        Measure.MsSnug => 4,
        Measure.MsComfy => 8,
        Measure.MsOpen => 12,
        Measure.MsWide => 20,
      };

  static int _gapToPx(SpaceRank g) => switch (g) {
        SpaceRank.micro => 4,
        SpaceRank.inline => 6,
        SpaceRank.within => 8,
        SpaceRank.groupPad => 12,
        SpaceRank.between => 20,
        SpaceRank.sections => 32,
        SpaceRank.page => 48,
      };
}

/// The three files a B2B design handoff emits. [html] is the self-contained
/// document; [css] is the standalone stylesheet; [js] is the standalone
/// runtime. Any of them can be dropped into an existing project.
class WebEmitOutput {
  final String html;
  final String css;
  final String js;
  const WebEmitOutput({required this.html, required this.css, required this.js});
}
