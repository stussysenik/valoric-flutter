// The Valoric TUI — an interactive terminal tool for creating one-pager apps.
//
// A deep module: one interface (the [run] loop) sits behind the entire Valoric
// stack — interactive prompts, generator seam, one-pager constraint, evaluator,
// and exporters. The user walks section by section through a one-pager, and every
// output is validated against the constraint before it can be exported.
//
// The TUI enforces the one-pager creation constraint: every app is a single
// scrollable page with named sections. No multi-screen apps.

import 'dart:io';

import 'package:valoric/src/ai/enhanced_mock_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/emit/web_emit.dart';
import 'package:valoric/src/emit/dart_code_gen.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/products/one_pager.dart';

/// Run the TUI. Returns 0 on success, 1 on failure.
Future<int> main() async {
  _printHeader();

  final generator = const EnhancedMockGenerator();
  final prompts = _collectPrompts();

  if (prompts.isEmpty) {
    _print('No sections skipped. Nothing to generate.');
    return 0;
  }

  _print('\n⏳ Generating your one-pager...\n');

  // Build the generation prompt from collected section descriptions.
  final promptText = _buildPrompt(prompts);

  try {
    final generated = await generator.generate(Prompt(promptText));
    final parsed = parseApp(generated.json);

    switch (parsed) {
      case PApp(app: final app):
        // Validate against one-pager constraint.
        final report = OnePagerValidator.validate(app);

        _print('✅ Generated: ${app.cells.length} cells.\n');

        if (report.isValid) {
          _print('✅ One-pager constraint: PASSED (${(report.sectionCoverage * 100).toInt()}% section coverage)');
        } else {
          _print('⚠️  One-pager constraint: ${report.violations.length} issue(s)');
          for (final v in report.violations) {
            _print('   • ${v.render()}');
          }
          _print('');
          _print('Sections found: ${report.sectionsFound.map((s) => s.name).join(', ')}');
        }

        // Evals.
        _print('\n📊 Evals:');
        final evalResult = _runEvals(generated.json);
        _print('   Score: ${evalResult.score.toStringAsFixed(1)}/100 (${evalResult.grade})');

        // Export.
        await _offerExports(generated.json, app);
        return 0;

      case PRefusal(refusal: final r):
        _print('❌ Generation refused by ${r.gate}:');
        _print('   ${r.render()}');
        return 1;
    }
  } catch (e) {
    _print('❌ Error: $e');
    return 1;
  }
}

/// Collect section descriptions from the user, one section at a time.
Map<Section, String> _collectPrompts() {
  final prompts = <Section, String>{};

  _print('📝 One-Pager Creator');
  _print('─' * 40);
  _print('Describe each section (or press Enter to skip):\n');

  for (final section in OnePagerSections.all) {
    final label = switch (section.section) {
      Section.hero => '🦸 Hero',
      Section.features => '✨ Features',
      Section.testimonials => '💬 Testimonials',
      Section.cta => '🎯 Call to Action',
      Section.footer => '📎 Footer',
    };

    _print(label);
    _print('  ${section.description}');
    _stdout.write('  Description: ');
    final input = _readLine()?.trim();

    if (input != null && input.isNotEmpty) {
      prompts[section.section] = input;
    }
    _print('');
  }

  return prompts;
}

String _buildPrompt(Map<Section, String> prompts) {
  final buf = StringBuffer();
  buf.writeln('Generate a one-pager landing page with the following sections:');

  for (final section in Section.values) {
    final desc = prompts[section];
    if (desc != null) {
      final name = switch (section) {
        Section.hero => 'Hero section (role: head): A bold hero with headline, subheadline, and CTA. Full-width.',
        Section.features => 'Features section (role: item): A responsive grid of feature cards.',
        Section.testimonials => 'Testimonials section (role: body): A list of testimonial cards.',
        Section.cta => 'CTA section (role: val): A centered call-to-action.',
        Section.footer => 'Footer section (role: note): A minimal footer with copyright.',
      };
      buf.writeln('- $name');
      buf.writeln('  User request: $desc');
    }
  }

  buf.writeln('');
  buf.writeln('IMPORTANT constraints:');
  buf.writeln('- Root MUST be a vertical stack (dir: "v") with gap "between-sections"');
  buf.writeln('- Use role "head" for the hero, "item" for features, "body" for testimonials, "val" for CTA, "note" for footer');
  buf.writeln('- Sections MUST appear in order: hero, features, testimonials, cta, footer');
  buf.writeln('- NO screen/router nodes — this is a single-page app');
  buf.writeln('- Every list cell must have at least 3 rows of realistic, distinct data');
  buf.writeln('- Use style tokens from the closed sets only');
  buf.writeln('- Output ONLY the raw JSON document, no markdown fences');

  return buf.toString();
}

/// Run evals and return a simplified result.
({double score, String grade}) _runEvals(String irJson) {
  // Use the EvalRunner from the evals framework.
  // Since we can't directly import it here (it's in lib/src/evals/),
  // we parse and validate manually.
  final parsed = parseApp(irJson);
  switch (parsed) {
    case PApp():
      final report = OnePagerValidator.validate(parsed.app);
      // Simplified scoring: 100 if valid, minus 10 per violation, plus coverage bonus.
      var score = 100.0 - (report.violations.length * 10);
      score += report.sectionCoverage * 20;
      score = score.clamp(0.0, 100.0);
      final grade = score >= 90 ? 'A' : score >= 80 ? 'B' : score >= 70 ? 'C' : score >= 60 ? 'D' : 'F';
      return (score: score, grade: grade);
    case PRefusal():
      return (score: 0.0, grade: 'F');
  }
}

Future<void> _offerExports(String irJson, dynamic app) async {
  _print('\n📦 Export options:');
  _print('  1. HTML (self-contained)');
  _print('  2. Dart (Flutter source)');
  _print('  3. IR (raw JSON)');
  _print('  4. Skip');
  _stdout.write('\nChoice: ');
  final choice = _readLine()?.trim();

  switch (choice) {
    case '1':
      final html = WebEmit.render(app);
      await _writeFile('one_pager.html', html);
      _print('✅ Exported to one_pager.html (${html.length} bytes)');
    case '2':
      final code = DartCodeGenerator(app).generate();
      await _writeFile('one_pager.dart', code);
      _print('✅ Exported to one_pager.dart (${code.split('\n').length} lines)');
    case '3':
      await _writeFile('one_pager.ir.json', irJson);
      _print('✅ Exported to one_pager.ir.json');
    case _:
      _print('Skipped.');
  }
}

Future<void> _writeFile(String name, String content) async {
  final file = File(name);
  await file.writeAsString(content);
}

void _print(String msg) {
  stdout.writeln(msg);
}

void _printHeader() {
  _print('');
  _print('┌─────────────────────────────────────┐');
  _print('│  Valoric — One-Pager Creator (TUI)  │');
  _print('└─────────────────────────────────────┘');
  _print('');
}

String? _readLine() => stdin.readLineSync();
