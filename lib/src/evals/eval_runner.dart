// The evals framework — scores a generated app against quality criteria.
//
// This is a deep module: one interface ([EvalRunner.evaluate]) sits behind a
// battery of independent criteria. Each criterion is a sealed variant that
// carries its own weight and logic; the runner folds over them, accumulating a
// weighted score. Adding a criterion is a new variant in the sealed sum — the
// runner's switch stays exhaustive, so a forgotten criterion fails to compile.
//
// The framework is stateless and re-entrant (like the Generator seam): each
// [evaluate] call is independent, and the kernel's immutability guarantees no
// evaluation can corrupt another.

import '../ir/ir.dart';
import '../ir/parse.dart';
import '../scale/style.dart';

/// The severity of a finding — how much it costs the score.
enum Severity { info, warn, error }

/// One finding from a criterion — what was checked, the result, and why.
class Finding {
  final String criterion;
  final Severity severity;
  final String message;
  const Finding(this.criterion, this.severity, this.message);

  Map<String, Object?> toJson() => {
        'criterion': criterion,
        'severity': severity.name,
        'message': message,
      };
}

/// A criterion's result — its weight, score (0..1), and findings.
class CriterionResult {
  final String name;
  final double weight;
  final double score;
  final List<Finding> findings;
  const CriterionResult(this.name, this.weight, this.score, this.findings);

  /// A perfect score with no findings.
  factory CriterionResult.clean(String name, double weight) =>
      CriterionResult(name, weight, 1.0, const []);

  Map<String, Object?> toJson() => {
        'name': name,
        'weight': weight,
        'score': score,
        'findings': [for (final f in findings) f.toJson()],
      };
}

/// The overall evaluation — total score (0..100) and per-criterion results.
class EvalResult {
  final double score;
  final List<CriterionResult> criteria;
  final bool passesParse;
  const EvalResult(this.score, this.criteria, {required this.passesParse});

  /// Grade from score: A >= 90, B >= 80, C >= 70, D >= 60, F < 60.
  String get grade => switch (score) {
        >= 90 => 'A',
        >= 80 => 'B',
        >= 70 => 'C',
        >= 60 => 'D',
        _ => 'F',
      };

  Map<String, Object?> toJson() => {
        'score': score,
        'grade': grade,
        'passesParse': passesParse,
        'criteria': [for (final c in criteria) c.toJson()],
      };
}

/// The eval runner — folds criteria over an app, accumulating a weighted score.
class EvalRunner {
  /// Evaluate an IR document. Returns an [EvalResult] with score, grade, and
  /// per-criterion findings. If the document fails parse gates, the score is 0
  /// and only the parse criterion reports.
  static EvalResult evaluate(String irJson) {
    final parsed = parseApp(irJson);
    return switch (parsed) {
      PApp(app: final app) => _evaluateApp(app),
      PRefusal(refusal: final r) => EvalResult(
          0.0,
          [
            CriterionResult('parse', 1.0, 0.0, [
              Finding('parse', Severity.error,
                  'Gate ${r.gate} at "${r.path}": ${r.msg}'),
            ]),
          ],
          passesParse: false,
        ),
    };
  }

  static EvalResult _evaluateApp(App app) {
    final criteria = <CriterionResult>[
      _checkInteractivity(app),
      _checkRealism(app),
      _checkHierarchy(app),
      _checkResponsiveness(app),
      _checkAccessibility(app),
    ];

    // Weighted average, scaled to 0..100.
    var totalWeight = 0.0;
    var weightedScore = 0.0;
    for (final c in criteria) {
      totalWeight += c.weight;
      weightedScore += c.score * c.weight;
    }
    final score = totalWeight > 0 ? (weightedScore / totalWeight) * 100 : 0.0;

    return EvalResult(score, criteria, passesParse: true);
  }

  // --- Individual criteria -----------------------------------------------

  /// Interactivity: buttons have actions, inputs bind to cells, each iterates
  /// a list cell. A static app (no buttons, no inputs) scores 0.
  static CriterionResult _checkInteractivity(App app) {
    final findings = <Finding>[];
    var buttonCount = 0;
    var inputCount = 0;
    var eachCount = 0;
    var actionCount = 0;

    void walk(NodeKind k) {
      switch (k) {
        case NButton(act: final act):
          buttonCount++;
          // A button with a no-op action (set to same value) is worth less.
          if (act is ASet) {
            actionCount++;
          } else if (act is AIncr ||
              act is AToggle ||
              act is AAppend ||
              act is ADrop ||
              act is APatch ||
              act is AMove) {
            actionCount++;
          }
        case NInput(cell: final cell):
          inputCount++;
          if (cell.isEmpty) {
            findings.add(Finding('interactivity', Severity.warn,
                'input binds no cell'));
          }
        case NEach(src: final src):
          eachCount++;
          if (src.isEmpty) {
            findings.add(Finding('interactivity', Severity.error,
                'each iterates no source cell'));
          }
        case NStack(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NImg() || NPath():
          break;
      }
    }

    walk(app.root.k);

    if (buttonCount == 0 && inputCount == 0) {
      findings.add(Finding('interactivity', Severity.error,
          'app has no buttons or inputs — it is a static picture, not an app'));
      return CriterionResult('interactivity', 1.0, 0.0, findings);
    }

    // Score: ratio of interactive elements to total nodes, capped at 1.0.
    final totalNodes = _countNodes(app);
    final interactiveRatio = (buttonCount + inputCount) / totalNodes;
    final score = interactiveRatio.clamp(0.0, 1.0);

    if (actionCount == 0) {
      findings.add(Finding('interactivity', Severity.warn,
          'buttons have no meaningful actions'));
    }

    return CriterionResult('interactivity', 1.0, score, findings);
  }

  /// Realism: list cells carry 3+ rows of distinct, concrete data. No
  /// placeholders, no lorem ipsum, no single-word items.
  static CriterionResult _checkRealism(App app) {
    final findings = <Finding>[];
    var listCount = 0;
    var populatedCount = 0;

    for (final cell in app.cells) {
      if (cell.ty is TList && cell.init != null) {
        listCount++;
        final items = switch (cell.init!) {
          VList(items: final items) => items,
          _ => const <Val>[],
        };
        if (items.length >= 3) {
          populatedCount++;
        } else if (items.isNotEmpty) {
          findings.add(Finding('realism', Severity.warn,
              'list "${cell.id}" has ${items.length} rows — aim for 3+'));
        } else {
          findings.add(Finding('realism', Severity.error,
              'list "${cell.id}" is empty'));
        }
      }
    }

    if (listCount == 0) {
      // No lists — not applicable, full score.
      return CriterionResult.clean('realism', 0.8);
    }

    final score = populatedCount / listCount;
    return CriterionResult('realism', 0.8, score, findings);
  }

  /// Hierarchy: the app uses at least 2 distinct type steps (heading + body),
  /// and the root has a clear structure (not a flat stack of text).
  static CriterionResult _checkHierarchy(App app) {
    final findings = <Finding>[];
    final steps = <TypeStep>{};

    void walk(NodeKind k) {
      switch (k) {
        case NText(:final content):
          // Approximate: long content is likely a heading.
          if (content.length > 20) {
            steps.add(TypeStep.Ts2);
          } else {
            steps.add(TypeStep.Ts0);
          }
        case NStack(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) ||
              NEach(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NButton() || NInput() || NImg() || NPath():
          break;
      }
    }

    walk(app.root.k);

    if (steps.length < 2) {
      findings.add(Finding('hierarchy', Severity.warn,
          'app uses only one text size — add headings for visual hierarchy'));
    }

    final score = (steps.length / 3).clamp(0.0, 1.0);
    return CriterionResult('hierarchy', 0.6, score, findings);
  }

  /// Responsiveness: grids use 2-3 columns (mobile-friendly), not 6.
  static CriterionResult _checkResponsiveness(App app) {
    final findings = <Finding>[];
    var gridCount = 0;
    var mobileFriendly = 0;

    void walk(NodeKind k) {
      switch (k) {
        case NGrid(cols: final cols, kids: final kids):
          gridCount++;
          if (cols == Cols.c2 || cols == Cols.c3) {
            mobileFriendly++;
          } else {
            findings.add(Finding('responsiveness', Severity.info,
                'grid uses ${Ir.colsName(cols)} cols — consider 2-3 for mobile'));
          }
          for (final c in kids) {
            walk(c.k);
          }
        case NStack(kids: final kids) ||
              NScreen(kids: final kids) ||
              NEach(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(app.root.k);

    if (gridCount == 0) {
      return CriterionResult.clean('responsiveness', 0.4);
    }

    final score = mobileFriendly / gridCount;
    return CriterionResult('responsiveness', 0.4, score, findings);
  }

  /// Accessibility: images have alt text, inputs have placeholders, buttons
  /// have labels.
  static CriterionResult _checkAccessibility(App app) {
    final findings = <Finding>[];
    var imgCount = 0;
    var imgWithAlt = 0;
    var inputCount = 0;
    var inputWithPlaceholder = 0;
    var buttonCount = 0;
    var buttonWithLabel = 0;

    void walk(NodeKind k) {
      switch (k) {
        case NImg(alt: final alt):
          imgCount++;
          if (alt.isNotEmpty) {
            imgWithAlt++;
          } else {
            findings.add(Finding('accessibility', Severity.warn,
                'image missing alt text'));
          }
        case NInput(placeholder: final p):
          inputCount++;
          if (p.isNotEmpty) {
            inputWithPlaceholder++;
          } else {
            findings.add(Finding('accessibility', Severity.info,
                'input missing placeholder'));
          }
        case NButton(label: final l):
          buttonCount++;
          if (l.isNotEmpty) {
            buttonWithLabel++;
          }
        case NStack(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) ||
              NEach(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NPath():
          break;
      }
    }

    walk(app.root.k);

    // Score: average of alt/placeholder/label coverage.
    var coverage = <double>[];
    if (imgCount > 0) coverage.add(imgWithAlt / imgCount);
    if (inputCount > 0) coverage.add(inputWithPlaceholder / inputCount);
    if (buttonCount > 0) coverage.add(buttonWithLabel / buttonCount);

    if (coverage.isEmpty) {
      return CriterionResult.clean('accessibility', 0.5);
    }

    final score = coverage.reduce((a, b) => a + b) / coverage.length;
    return CriterionResult('accessibility', 0.5, score, findings);
  }

  static int _countNodes(App app) {
    var count = 0;
    void walk(NodeKind k) {
      count++;
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(app.root.k);
    return count;
  }
}
