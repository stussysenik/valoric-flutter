// The split-output artifact of the Web Emit pipeline. Where WebEmit.render()
// returns a single self-contained HTML string (the default, zero-dependency
// artifact that opens directly in a browser), WebEmit.renderSplit() returns
// this: three separate artifacts that together form the same generated
// website — an HTML structure file, a CSS stylesheet file, and a JS runtime
// file. This is the "library" output mode: the consumer links the CSS and JS
// from the HTML and gets the same result, but now the stylesheet and the
// runtime are independently inspectable, cachable, and replaceable.
//
// The three fields are complete, valid artifacts on their own. They reference
// each other by convention: the HTML links the CSS via <link rel="stylesheet">
// and the JS via <script src>. The gate is byte-determinism: the same IR
// always produces the same three strings.

/// The three-file output of the Web Emit pipeline in split mode.
class WebOutput {
  /// The HTML document — semantic structure only, no inline <style> or
  /// <script>. Links to [css] and [js] via relative references.
  final String html;

  /// The CSS stylesheet — design tokens as custom properties, layout
  /// utilities, component styles, responsive breakpoints, and the style
  /// algebra mapped to CSS.
  final String css;

  /// The JS runtime — the Eval mirror (state = fold), action handlers,
  /// rerender with DOM diffing, and event delegation. A complete, self-
  /// contained client-side runtime that hydrates the pre-rendered HTML.
  final String js;

  const WebOutput(this.html, this.css, this.js);

  /// The default filenames for the three artifacts, used by the file export
  /// surface and by serve/deploy flows.
  static const String htmlFilename = 'index.html';
  static const String cssFilename = 'styles.css';
  static const String jsFilename = 'app.js';

  /// Renders all three artifacts as a map of filename → content, ready for
  /// writing to disk.
  Map<String, String> toFiles() => {
        htmlFilename: html,
        cssFilename: css,
        jsFilename: js,
      };
}
