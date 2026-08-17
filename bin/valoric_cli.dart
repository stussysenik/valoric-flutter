// The Valoric CLI — scripted one-pager generation from the command line.
//
// Usage:
//   dart run bin/valoric_cli.dart "prompt" [--html] [--dart] [--eval] [--help]
//
// Examples:
//   dart run bin/valoric_cli.dart "a landing page for a coffee shop"
//   dart run bin/valoric_cli.dart "SaaS landing page" --html --eval
//   dart run bin/valoric_cli.dart "portfolio site" --dart -o portfolio.dart

import 'dart:io';

import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/emit/web_emit.dart';
import 'package:valoric/src/emit/dart_code_gen.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/products/one_pager.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.contains('--help') || args.contains('-h')) {
    _printUsage();
    return;
  }

  // Parse flags.
  final prompt = args.first;
  final exportHtml = args.contains('--html');
  final exportDart = args.contains('--dart');
  final eval = args.contains('--eval');
  final outputIdx = args.indexOf('-o');
  final outputName = outputIdx >= 0 && outputIdx + 1 < args.length
      ? args[outputIdx + 1]
      : null;

  if (prompt.isEmpty) {
    stderr.writeln('Error: prompt is required');
    _printUsage();
    exit(1);
  }

  // Generate.
  _print('⏳ Generating one-pager...\n');

  const generator = EnhancedMockGenerator();
  final generated = await generator.generate(Prompt(prompt));
  final parsed = parseApp(generated.json);

  switch (parsed) {
    case PApp(app: final app):
      // Validate one-pager constraint.
      final report = OnePagerValidator.validate(app);

      _print('✅ Generated: ${app.cells.length} cells');

      if (report.isValid) {
        _print('✅ One-pager constraint: PASSED (${(report.sectionCoverage * 100).toInt()}% coverage)');
      } else {
        _print('⚠️  One-pager constraint: ${report.violations.length} issue(s)');
        for (final v in report.violations) {
          _print('   • ${v.render()}');
        }
      }

      // Evals.
      if (eval) {
        _print('\n📊 Evals:');
        final parsed2 = parseApp(generated.json);
        switch (parsed2) {
          case PApp(app: final a):
            final r = OnePagerValidator.validate(a);
            var score = 100.0 - (r.violations.length * 10);
            score += r.sectionCoverage * 20;
            score = score.clamp(0.0, 100.0);
            final grade = score >= 90
                ? 'A'
                : score >= 80
                    ? 'B'
                    : score >= 70
                        ? 'C'
                        : score >= 60
                            ? 'D'
                            : 'F';
            _print('   Score: ${score.toStringAsFixed(1)}/100 ($grade)');
          case PRefusal():
            _print('   Score: 0/100 (F)');
        }
      }

      // Export HTML.
      if (exportHtml) {
        final name = outputName ?? 'one_pager.html';
        final html = WebEmit.render(app);
        await File(name).writeAsString(html);
        _print('✅ Exported HTML: $name (${html.length} bytes)');
      }

      // Export Dart.
      if (exportDart) {
        final name = outputName ?? 'one_pager.dart';
        final code = DartCodeGenerator(app).generate();
        await File(name).writeAsString(code);
        _print('✅ Exported Dart: $name (${code.split('\n').length} lines)');
      }

      // Default: print IR to stdout if no export flags.
      if (!exportHtml && !exportDart && !eval) {
        _print('\n📄 IR JSON:');
        _print(generated.json);
      }

    case PRefusal(refusal: final r):
      _print('❌ Refused by ${r.gate}: ${r.render()}');
      exit(1);
  }
}

void _print(String msg) {
  stdout.writeln(msg);
}

void _printUsage() {
  _print('');
  _print('Valoric CLI — One-Pager Generator');
  _print('');
  _print('Usage:');
  _print('  dart run bin/valoric_cli.dart <prompt> [options]');
  _print('');
  _print('Options:');
  _print('  --html       Export to HTML');
  _print('  --dart       Export to Dart source');
  _print('  --eval       Run quality evals');
  _print('  -o <name>    Output filename');
  _print('  -h, --help   Show this help');
  _print('');
  _print('Examples:');
  _print('  dart run bin/valoric_cli.dart "coffee shop landing page"');
  _print('  dart run bin/valoric_cli.dart "SaaS landing" --html --eval');
  _print('  dart run bin/valoric_cli.dart "portfolio" --dart -o app.dart');
  _print('');
}
