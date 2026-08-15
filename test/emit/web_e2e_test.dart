// End-to-end web emit test: MockGenerator → parseApp → WebEmit.render.
// Verifies the full pipeline produces a working, interactive HTML document
// for real documents (not synthetic test fixtures).

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/emit/web_emit.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('WebEmit end-to-end', () {
    const generator = MockGenerator();

    test('todos app: full pipeline produces working HTML', () async {
      final generated = await generator.generate(const Prompt('todos'));
      final parsed = parseApp(generated.json);

      expect(parsed, isA<PApp>(), reason: 'todos JSON must parse');
      final app = (parsed as PApp).app;
      final html = WebEmit.render(app);

      // Document structure
      expect(html, contains('<!DOCTYPE html>'));
      expect(html, contains('<title>'));
      expect(html, contains('valoricPress'));
      expect(html, contains('valoricEdit'));
      expect(html, contains('rerender'));

      // Todos app content
      expect(html, contains('Todos'));
      expect(html, contains('What needs doing?'));
      expect(html, contains('Add'));

      // JS runtime: state initialization
      expect(html, contains('"todos"'));
      expect(html, contains('"draft"'));
      expect(html, contains('"seq"'));

      // JS runtime: action handlers
      expect(html, contains('"append"'));
      expect(html, contains('"toggle"'));
      expect(html, contains('"drop"'));

      // The list container must exist for the each block
      expect(html, contains('data-node="list"'));

      // IR JSON includes styles (so re-rendered HTML preserves styling)
      expect(html, contains('"style":"font-size:36px'));
      expect(html, contains('node.style||"'));

      // Print the full HTML for manual inspection
      // ignore: avoid_print
      print('=== TODOS HTML (${html.length} bytes) ===');
    });

    test('multi-screen app: screens render with display toggle', () async {
      final generated = await generator.generate(const Prompt('tabs'));
      final parsed = parseApp(generated.json);

      expect(parsed, isA<PApp>());
      final app = (parsed as PApp).app;
      final html = WebEmit.render(app);

      // Multi-screen: ALL screens must be in the HTML (not just the current one)
      // so the JS can switch between them.
      expect(html, contains('data-screen'));

      // Verify stats and profile screens are in the HTML (not just home)
      expect(html, contains('Stats'));
      expect(html, contains('Profile'));
    });

    test('poll app: incr action wired', () async {
      final generated = await generator.generate(const Prompt('poll'));
      final parsed = parseApp(generated.json);

      expect(parsed, isA<PApp>());
      final app = (parsed as PApp).app;
      final html = WebEmit.render(app);

      expect(html, contains('"incr"'));
      expect(html, contains('Vote'));
    });

    test('dashboard: grid layout', () async {
      final generated = await generator.generate(const Prompt('dashboard'));
      final parsed = parseApp(generated.json);

      expect(parsed, isA<PApp>());
      final app = (parsed as PApp).app;
      final html = WebEmit.render(app);

      expect(html, contains('display:grid'));
    });
  });
}
