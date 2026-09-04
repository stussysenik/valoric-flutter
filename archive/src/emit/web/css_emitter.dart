// The CSS emitter — the style algebra translated to CSS. Produces the
// stylesheet that the HTML links to in split output mode, or the inline
// <style> block in single-file mode. The gate is byte-determinism: the same
// IR always produces the same stylesheet.
//
// Three layers, emitted in this order:
//   1. Design tokens — CSS custom properties on :root (the color ramps,
//      typography scale, spacing scale, layout constants).
//   2. Reset + base — box-sizing, body defaults, measure, rhythm.
//   3. Layout utilities — the layout algorithm's output (flex, grid,
//      breakout, editorial patterns, responsive breakpoints).
//   4. Component styles — button, input, card, figure, each-role styles.
//   5. Inline-style-equivalent — per-node styles that the IR carries
//      (a node with bg:blue-deep gets the exact same color here as it
//      would inline, just authored as a class instead).

import '../../ir/ir.dart';
import '../../scale/style.dart';

class CssEmitter {
  /// Emits the complete stylesheet. [layoutTree] carries the computed
  /// layout strategies for every node; when null, the emitter falls back
  /// to the legacy inline-style mode (no utility classes).
  static String emit(App app, {LayoutTree? layoutTree}) {
    final buf = StringBuffer();
    _emitTokens(buf);
    _emitReset(buf);
    _emitUtilities(buf);
    _emitComponents(buf);
    _emitResponsive(buf);
    if (layoutTree != null) {
      _emitLayoutClasses(buf, layoutTree);
    }
    _emitNodeStyles(buf, app, layoutTree);
    return buf.toString();
  }

  // ---------------------------------------------------------------------------
  // 1. Design tokens — CSS custom properties
  // ---------------------------------------------------------------------------

  static void _emitTokens(StringBuffer buf) {
    buf.writeln(':root{');
    // Color ramps
    buf.writeln('  /* Color ramps */');
    buf.writeln('  --ink-subtle:#575766;--ink-soft:#8E8E99;--ink-mid:#111118;--ink-bold:#000000;--ink-heavy:#17171C;');
    buf.writeln('  --paper-soft:#FFFFFF;--paper-mid:#F7F7F8;--paper-deep:#E5E5E8;');
    buf.writeln('  --blue-soft:#E0E7FF;--blue-mid:#818CF8;--blue-deep:#5C7CFF;');
    buf.writeln('  --amber-soft:#FEF3C7;--amber-mid:#FBBF24;--amber-deep:#D97706;');
    buf.writeln('  --green-soft:#D1FAE5;--green-mid:#34D399;--green-deep:#059669;');
    buf.writeln('  --red-soft:#FEE2E2;--red-mid:#F87171;--red-deep:#DC2626;');

    // Typography families
    buf.writeln('  /* Typography */');
    buf.writeln('  --font-sans:system-ui,-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;');
    buf.writeln('  --font-serif:Georgia,"Times New Roman",serif;');
    buf.writeln('  --font-mono:ui-monospace,SFMono-Regular,"SF Mono",Menlo,monospace;');

    // Type scale (rem, relative to root 16px)
    buf.writeln('  /* Type scale */');
    buf.writeln('  --text-xs:0.75rem;--text-sm:0.875rem;--text-base:1rem;');
    buf.writeln('  --text-lg:1.125rem;--text-xl:1.25rem;--text-2xl:1.5rem;');
    buf.writeln('  --text-3xl:1.875rem;--text-4xl:2.25rem;--text-5xl:3rem;');
    buf.writeln('  --text-6xl:3.75rem;--text-7xl:4.5rem;');

    // Line heights
    buf.writeln('  /* Line heights */');
    buf.writeln('  --leading-none:1;--leading-tight:1.25;--leading-snug:1.375;');
    buf.writeln('  --leading-normal:1.5;--leading-relaxed:1.625;--leading-loose:2;');

    // Letter spacing
    buf.writeln('  /* Letter spacing */');
    buf.writeln('  --tracking-tighter:-0.05em;--tracking-tight:-0.025em;');
    buf.writeln('  --tracking-normal:0;--tracking-wide:0.025em;--tracking-wider:0.05em;');

    // Spacing scale
    buf.writeln('  /* Spacing scale */');
    buf.writeln('  --space-1:0.25rem;--space-2:0.5rem;--space-3:0.75rem;--space-4:1rem;');
    buf.writeln('  --space-5:1.25rem;--space-6:1.5rem;--space-8:2rem;');
    buf.writeln('  --space-10:2.5rem;--space-12:3rem;--space-16:4rem;');
    buf.writeln('  --space-20:5rem;--space-24:6rem;--space-32:8rem;');

    // Layout constants
    buf.writeln('  /* Layout constants */');
    buf.writeln('  --measure:65ch;--measure-tight:40ch;--measure-wide:85ch;');
    buf.writeln('  --page-max:1200px;--page-narrow:800px;--page-wide:1400px;');
    buf.writeln('  --breakpoint-sm:640px;--breakpoint-md:768px;--breakpoint-lg:1024px;--breakpoint-xl:1280px;');

    // Border radius
    buf.writeln('  /* Border radius */');
    buf.writeln('  --radius-sm:4px;--radius-md:8px;--radius-lg:12px;--radius-full:9999px;');

    // Shadows
    buf.writeln('  /* Shadows */');
    buf.writeln('  --shadow-soft:0 1px 8px rgba(0,0,0,0.04);');
    buf.writeln('  --shadow-mid:0 4px 16px rgba(0,0,0,0.08);');
    buf.writeln('  --shadow-deep:0 8px 24px rgba(0,0,0,0.12);');
    buf.writeln('  --shadow-hard:0 12px 40px rgba(0,0,0,0.16);');

    buf.writeln('}');
  }

  // ---------------------------------------------------------------------------
  // 2. Reset + base
  // ---------------------------------------------------------------------------

  static void _emitReset(StringBuffer buf) {
    buf.writeln('/* Reset + base */');
    buf.writeln('*,*::before,*::after{box-sizing:border-box}');
    buf.writeln('html{scroll-behavior:smooth}');
    buf.writeln('body{margin:0;font-family:var(--font-sans);font-size:var(--text-base);line-height:var(--leading-normal);color:var(--ink-mid);background:var(--paper-soft);-webkit-font-smoothing:antialiased}');
    buf.writeln('img{max-width:100%;height:auto;display:block}');
    buf.writeln('button,input,textarea,select{font:inherit}');
    buf.writeln('h1,h2,h3,h4,h5,h6{margin:0;font-weight:inherit;line-height:var(--leading-tight)}');
    buf.writeln('p{margin:0}');
    buf.writeln('a{color:var(--blue-deep);text-decoration:none}');
  }

  // ---------------------------------------------------------------------------
  // 3. Layout utilities
  // ---------------------------------------------------------------------------

  static void _emitUtilities(StringBuffer buf) {
    buf.writeln('/* Layout utilities */');

    // Stack (flexbox)
    buf.writeln('.stack{display:flex}');
    buf.writeln('.stack-row{flex-direction:row}');
    buf.writeln('.stack-col{flex-direction:column}');
    buf.writeln('.stack-wrap{flex-wrap:wrap}');
    buf.writeln('.stack-center{align-items:center;justify-content:center}');
    buf.writeln('.stack-between{justify-content:space-between}');

    // Grid
    buf.writeln('.grid{display:grid}');
    buf.writeln('.grid-cols-2{grid-template-columns:repeat(2,1fr)}');
    buf.writeln('.grid-cols-3{grid-template-columns:repeat(3,1fr)}');
    buf.writeln('.grid-cols-4{grid-template-columns:repeat(4,1fr)}');
    buf.writeln('.grid-cols-6{grid-template-columns:repeat(6,1fr)}');

    // Measure (line length)
    buf.writeln('.measure{max-width:var(--measure)}');
    buf.writeln('.measure-tight{max-width:var(--measure-tight)}');
    buf.writeln('.measure-wide{max-width:var(--measure-wide)}');

    // Page container
    buf.writeln('.page{width:100%;max-width:var(--page-max);margin:0 auto;padding:0 var(--space-4)}');
    buf.writeln('.page-narrow{max-width:var(--page-narrow)}');
    buf.writeln('.page-wide{max-width:var(--page-wide)}');

    // Breakout — break out of the content column
    buf.writeln('.breakout{width:100vw;position:relative;left:50%;right:50%;margin-left:-50vw;margin-right:-50vw}');

    // Full-bleed
    buf.writeln('.full-bleed{width:100vw;margin-left:calc(50% - 50vw)}');

    // Prose — long-form editorial content
    buf.writeln('.prose{max-width:var(--measure);line-height:var(--leading-relaxed)}');
    buf.writeln('.prose > * + *{margin-top:var(--space-4)}');
    buf.writeln('.prose h1{font-size:var(--text-5xl);font-weight:700;letter-spacing:var(--tracking-tight)}');
    buf.writeln('.prose h2{font-size:var(--text-3xl);font-weight:600;margin-top:var(--space-8)}');
    buf.writeln('.prose h3{font-size:var(--text-2xl);font-weight:600;margin-top:var(--space-6)}');
    buf.writeln('.prose p{font-size:var(--text-lg)}');
    buf.writeln('.prose ul, .prose ol{padding-left:var(--space-6)}');
  }

  // ---------------------------------------------------------------------------
  // 4. Component styles
  // ---------------------------------------------------------------------------

  static void _emitComponents(StringBuffer buf) {
    buf.writeln('/* Component styles */');

    // Button
    buf.writeln('.btn{display:inline-flex;align-items:center;justify-content:center;');
    buf.writeln('  padding:var(--space-2) var(--space-4);border:none;border-radius:var(--radius-md);');
    buf.writeln('  font-weight:500;cursor:pointer;transition:background-color 0.15s,transform 0.1s}');
    buf.writeln('.btn:active{transform:scale(0.97)}');

    // Input
    buf.writeln('.input{width:100%;padding:var(--space-2) var(--space-3);');
    buf.writeln('  border:1px solid var(--paper-deep);border-radius:var(--radius-md);');
    buf.writeln('  background:var(--paper-soft);transition:border-color 0.15s,box-shadow 0.15s}');
    buf.writeln('.input:focus{outline:none;border-color:var(--blue-mid);box-shadow:0 0 0 3px var(--blue-soft)}');

    // Card
    buf.writeln('.card{padding:var(--space-4);background:var(--paper-soft);');
    buf.writeln('  border:1px solid var(--paper-deep);border-radius:var(--radius-md)}');

    // Figure
    buf.writeln('.figure{margin:0}');
    buf.writeln('.figure img{border-radius:var(--radius-md)}');
    buf.writeln('.figure figcaption{font-size:var(--text-sm);color:var(--ink-subtle);margin-top:var(--space-2)}');

    // Nav
    buf.writeln('.nav{display:flex;gap:var(--space-4);align-items:center}');
    buf.writeln('.nav a{color:var(--ink-mid);font-weight:500}');
    buf.writeln('.nav a:hover{color:var(--blue-deep)}');

    // Header
    buf.writeln('.site-header{padding:var(--space-4) 0;border-bottom:1px solid var(--paper-deep)}');

    // Footer
    buf.writeln('.site-footer{padding:var(--space-8) 0;border-top:1px solid var(--paper-deep);color:var(--ink-subtle)}');

    // Hero
    buf.writeln('.hero{padding:var(--space-16) 0;text-align:center}');
    buf.writeln('.hero h1{font-size:var(--text-6xl);font-weight:700;letter-spacing:var(--tracking-tight)}');
    buf.writeln('.hero p{font-size:var(--text-xl);color:var(--ink-subtle);max-width:var(--measure);margin:var(--space-4) auto 0}');

    // Section
    buf.writeln('.section{padding:var(--space-12) 0}');

    // Editorial layout patterns
    buf.writeln('/* Editorial layout patterns */');
    buf.writeln('.editorial{display:grid;grid-template-columns:1fr;gap:var(--space-8)}');
    buf.writeln('.editorial-feature{display:grid;grid-template-columns:2fr 1fr;gap:var(--space-8)}');
    buf.writeln('.editorial-sidebar{display:flex;flex-direction:column;gap:var(--space-4)}');
    buf.writeln('.editorial-magazine{display:grid;grid-template-columns:repeat(12,1fr);gap:var(--space-4)}');
    buf.writeln('.editorial-magazine .feature{grid-column:span 8}');
    buf.writeln('.editorial-magazine .secondary{grid-column:span 4}');
    buf.writeln('.editorial-magazine .tertiary{grid-column:span 3}');
  }

  // ---------------------------------------------------------------------------
  // 5. Responsive breakpoints
  // ---------------------------------------------------------------------------

  static void _emitResponsive(StringBuffer buf) {
    buf.writeln('/* Responsive breakpoints */');
    buf.writeln('@media(max-width:768px){');
    buf.writeln('  .editorial-feature{grid-template-columns:1fr}');
    buf.writeln('  .editorial-magazine .feature,.editorial-magazine .secondary,.editorial-magazine .tertiary{grid-column:span 12}');
    buf.writeln('  .hero h1{font-size:var(--text-4xl)}');
    buf.writeln('  .page{padding:0 var(--space-3)}');
    buf.writeln('}');
    buf.writeln('@media(max-width:480px){');
    buf.writeln('  .grid-cols-2,.grid-cols-3,.grid-cols-4,.grid-cols-6{grid-template-columns:1fr}');
    buf.writeln('  .hero{padding:var(--space-8) 0}');
    buf.writeln('}');
  }

  // ---------------------------------------------------------------------------
  // 6. Layout-tree-derived classes
  // ---------------------------------------------------------------------------

  static void _emitLayoutClasses(StringBuffer buf, LayoutTree tree) {
    buf.writeln('/* Layout-tree-derived classes */');
    for (final entry in tree.classes.entries) {
      final selector = '.vl-${entry.key}';
      final props = entry.value.entries
          .map((e) => '${e.key}:${e.value}')
          .join(';');
      buf.writeln('$selector{$props}');
    }
  }

  // ---------------------------------------------------------------------------
  // 7. Per-node styles (inline-style-equivalent as classes)
  // ---------------------------------------------------------------------------

  static void _emitNodeStyles(StringBuffer buf, App app, LayoutTree? tree) {
    buf.writeln('/* Per-node styles */');
    final seen = <String>{};
    void walk(NodeKind k, String id, Style style) {
      final css = _styleToCss(style);
      if (css.isNotEmpty && !seen.contains(id)) {
        seen.add(id);
        buf.writeln('.vl-node-$id{$css}');
      }
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k, c.id, c.style);
          }
        default:
          break;
      }
    }

    walk(app.root.k, app.root.id, app.root.style);
  }

  // ---------------------------------------------------------------------------
  // Style→CSS (the style algebra translated to CSS)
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
        Family.FmSans => 'var(--font-sans)',
        Family.FmSerif => 'var(--font-serif)',
        Family.FmMono => 'var(--font-mono)',
      }};');
    }
    if (s.measure != null) {
      buf.write('max-width:${switch (s.measure!) {
        Measure.MsTight => 'var(--measure-tight)',
        Measure.MsSnug => '55ch',
        Measure.MsComfy => 'var(--measure)',
        Measure.MsOpen => '75ch',
        Measure.MsWide => 'var(--measure-wide)',
      }};');
    }
    if (s.pad != null) {
      buf.write('padding:${_measureToCss(s.pad!)};');
    }
    if (s.radius != null) {
      buf.write('border-radius:${switch (s.radius!) {
        Radius.RaS => 'var(--radius-sm)',
        Radius.RaM => 'var(--radius-md)',
        Radius.RaL => 'var(--radius-lg)',
        Radius.RaFull => 'var(--radius-full)',
      }};');
    }
    if (s.shadow != null) {
      buf.write('box-shadow:${switch (s.shadow!) {
        Elev.ElSoft => 'var(--shadow-soft)',
        Elev.ElMid => 'var(--shadow-mid)',
        Elev.ElDeep => 'var(--shadow-deep)',
        Elev.ElHard => 'var(--shadow-hard)',
      }};');
    }
    if (s.step != null) {
      buf.write('font-size:${_stepToCss(s.step!)};');
    }
    if (s.track != null) {
      buf.write('letter-spacing:${switch (s.track!) {
        Track.TrTight => 'var(--tracking-tighter)',
        Track.TrSnug => 'var(--tracking-tight)',
        Track.TrNormal => 'var(--tracking-normal)',
        Track.TrLoose => 'var(--tracking-wide)',
      }};');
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
          InkTone.inkSubtle => 'var(--ink-subtle)',
          InkTone.inkSoft => 'var(--ink-soft)',
          InkTone.inkMid => 'var(--ink-mid)',
          InkTone.inkBold => 'var(--ink-bold)',
          InkTone.inkHeavy => 'var(--ink-heavy)',
        },
        PPaper(t: final t) => switch (t) {
          PaperTone.paperSoft => 'var(--paper-soft)',
          PaperTone.paperMid => 'var(--paper-mid)',
          PaperTone.paperDeep => 'var(--paper-deep)',
        },
        PBlue(t: final t) => switch (t) {
          BlueTone.blueSoft => 'var(--blue-soft)',
          BlueTone.blueMid => 'var(--blue-mid)',
          BlueTone.blueDeep => 'var(--blue-deep)',
        },
        PAmber(t: final t) => switch (t) {
          AmberTone.amberSoft => 'var(--amber-soft)',
          AmberTone.amberMid => 'var(--amber-mid)',
          AmberTone.amberDeep => 'var(--amber-deep)',
        },
        PGreen(t: final t) => switch (t) {
          GreenTone.greenSoft => 'var(--green-soft)',
          GreenTone.greenMid => 'var(--green-mid)',
          GreenTone.greenDeep => 'var(--green-deep)',
        },
        PRed(t: final t) => switch (t) {
          RedTone.redSoft => 'var(--red-soft)',
          RedTone.redMid => 'var(--red-mid)',
          RedTone.redDeep => 'var(--red-deep)',
        },
        PRole() => 'inherit',
      };

  static String _alignToCss(Align a) => switch (a) {
        Align.AlStart => 'left',
        Align.AlCenter => 'center',
        Align.AlEnd => 'right',
        Align.AlStretch => 'left',
      };

  static String _stepToCss(TypeStep s) => switch (s) {
        TypeStep.TsM2 => 'var(--text-xs)',
        TypeStep.TsM1 => 'var(--text-sm)',
        TypeStep.Ts0 => 'var(--text-base)',
        TypeStep.Ts1 => 'var(--text-lg)',
        TypeStep.Ts2 => 'var(--text-xl)',
        TypeStep.Ts3 => 'var(--text-2xl)',
        TypeStep.Ts4 => 'var(--text-3xl)',
        TypeStep.Ts5 => 'var(--text-4xl)',
        TypeStep.Ts6 => 'var(--text-5xl)',
        TypeStep.Ts7 => 'var(--text-6xl)',
        TypeStep.TsMono => 'var(--text-sm)',
      };

  static String _measureToCss(Measure m) => switch (m) {
        Measure.MsTight => 'var(--space-1)',
        Measure.MsSnug => 'var(--space-2)',
        Measure.MsComfy => 'var(--space-3)',
        Measure.MsOpen => 'var(--space-4)',
        Measure.MsWide => 'var(--space-5)',
      };
}
