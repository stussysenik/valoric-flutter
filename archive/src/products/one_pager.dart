// The one-pager constraint — the creation envelope for Valoric's first product.
//
// A one-pager is a single scrollable page with named sections, no routing. This
// constraint is what makes the product sellable: every output is a focused,
// complete landing page — never a half-built multi-screen app. The constraint is
// enforced at the IR level (a validator), not the prompt level (a suggestion).
//
// Canonical section order:
//   hero (rHead) → features (rItem grid) → testimonials (rBody list) →
//   cta (rVal) → footer (rNote)
//
// The validator walks the IR tree once and reports every violation. A one-pager
// with no violations scores 100% on the layout criterion in the evals framework.

import '../ir/ir.dart';

/// The five canonical sections of a one-pager, in document order.
enum Section { hero, features, testimonials, cta, footer }

/// A violation of the one-pager constraint — what was found and what was expected.
class OnePagerViolation {
  final String path;
  final String message;
  const OnePagerViolation(this.path, this.message);

  String render() => '$path: $message';
}

/// Result of validating an app against the one-pager constraint.
class OnePagerReport {
  final List<OnePagerViolation> violations;
  final List<Section> sectionsFound;
  bool get isValid => violations.isEmpty;

  const OnePagerReport(this.violations, this.sectionsFound);

  /// The percentage of canonical sections present (0..1).
  double get sectionCoverage => sectionsFound.length / Section.values.length;
}

/// Validates an [App] against the one-pager constraint.
///
/// Checks:
/// 1. Root is a vertical NStack (the scroll container).
/// 2. No NScreen anywhere (no routing/multi-screen).
/// 3. Root gap is between-sections (visual rhythm between page regions).
/// 4. Sections use canonical roles (rHead, rItem, rBody, rVal, rNote).
/// 5. Sections appear in canonical order.
/// 6. Each section is non-empty (has children or content).
class OnePagerValidator {
  /// Validate [app] and return a report with all violations found.
  static OnePagerReport validate(App app) {
    final violations = <OnePagerViolation>[];
    final sections = <Section>[];

    final root = app.root.k;

    // 1. Root must be a vertical stack.
    switch (root) {
      case NStack(dir: final d, gap: final g, kids: final kids):
        if (d != Dir.dv) {
          violations.add(OnePagerViolation(
              'root', 'one-pager root must be a vertical stack, found "${Ir.dirName(d)}"'));
        }
        // 3. Root gap should be between-sections.
        if (g != SpaceRank.sections) {
          violations.add(OnePagerViolation('root.gap',
              'one-pager root gap should be "between-sections", found "${Ir.rankName(g)}"'));
        }
        // 4+6. Check sections.
        _checkSections(kids, violations, sections);
      case NText():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "text"'));
      case NButton():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "button"'));
      case NInput():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "input"'));
      case NEach():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "each"'));
      case NImg():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "img"'));
      case NGrid():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "grid"'));
      case NScreen():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "screen"'));
      case NPath():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "path"'));
      case NIf():
        violations.add(OnePagerViolation(
            'root', 'one-pager root must be a stack, found "if"'));
    }

    // 2. No NScreen anywhere.
    _checkNoScreen(app.root.k, 'root', violations);
    for (final c in _allChildren(app.root.k)) {
      _checkNoScreen(c.k, c.id, violations);
    }

    // 5. Check section order.
    _checkOrder(sections, violations);

    return OnePagerReport(violations, sections);
  }

  static void _checkSections(
      List<ChildEntry> kids, List<OnePagerViolation> violations, List<Section> sections) {
    for (var i = 0; i < kids.length; i++) {
      final kid = kids[i];
      final path = 'root.kids[$i]';

      // 6. Each section must be non-empty.
      _checkNonEmpty(kid, path, violations);

      // 4. Map role to section.
      final section = _sectionForRole(kid.role);
      if (section != null) {
        sections.add(section);
      } else {
        violations.add(OnePagerViolation(path,
            'section "${kid.id}" has role "${Ir.roleName(kid.role)}", '
            'expected one of: head, item, body, val, note'));
      }
    }
  }

  static void _checkNonEmpty(ChildEntry kid, String path, List<OnePagerViolation> violations) {
    switch (kid.k) {
      case NStack(kids: final sectionKids):
        if (sectionKids.isEmpty) {
          violations.add(OnePagerViolation(path, 'section "${kid.id}" is empty'));
        }
      case NText(content: final c):
        if (c.isEmpty) {
          violations.add(OnePagerViolation(path, 'section "${kid.id}" has empty text'));
        }
      case NGrid(kids: final gridKids):
        if (gridKids.isEmpty) {
          violations.add(OnePagerViolation(path, 'section "${kid.id}" grid is empty'));
        }
      case NImg(alt: final a):
        if (a.isEmpty) {
          violations.add(OnePagerViolation(
              path, 'section "${kid.id}" image has no alt text'));
        }
      case NButton() || NInput() || NEach() || NPath() || NScreen() || NIf():
        break;
    }
  }

  static Section? _sectionForRole(Role role) => switch (role) {
        Role.rHead => Section.hero,
        Role.rItem => Section.features,
        Role.rBody => Section.testimonials,
        Role.rVal => Section.cta,
        Role.rNote => Section.footer,
        Role.rSub || Role.rNav || Role.rMedia || Role.rNone => null,
      };

  static void _checkNoScreen(NodeKind k, String path, List<OnePagerViolation> violations) {
    switch (k) {
      case NScreen():
        violations.add(OnePagerViolation(
            path, 'one-pager cannot contain a screen (router) — use sections instead'));
      case NStack(kids: final kids) ||
            NEach(kids: final kids) ||
            NGrid(kids: final kids) || NIf(kids: final kids):
        for (final c in kids) {
          _checkNoScreen(c.k, '$path.kids[${c.id}]', violations);
        }
      case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
        break;
    }
  }

  static void _checkOrder(List<Section> sections, List<OnePagerViolation> violations) {
    for (var i = 1; i < sections.length; i++) {
      if (sections[i].index < sections[i - 1].index) {
        violations.add(OnePagerViolation('root.kids[$i]',
            'section "${sections[i].name}" appears after "${sections[i - 1].name}" — '
            'canonical order is: hero, features, testimonials, cta, footer'));
      }
    }
  }

  static List<ChildEntry> _allChildren(NodeKind k) {
    final out = <ChildEntry>[];
    switch (k) {
      case NStack(kids: final kids) ||
            NEach(kids: final kids) ||
            NGrid(kids: final kids) ||
            NScreen(kids: final kids) || NIf(kids: final kids):
        out.addAll(kids);
        for (final c in kids) {
          out.addAll(_allChildren(c.k));
        }
      case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
        break;
    }
    return out;
  }
}

/// The canonical section definitions — what each section should contain.
class OnePagerSections {
  static const hero = SectionDef(
    Section.hero,
    'hero',
    Role.rHead,
    'A bold headline, subheadline, and primary CTA button. Full-width.',
  );

  static const features = SectionDef(
    Section.features,
    'features',
    Role.rItem,
    'A responsive grid (2-3 cols) of feature cards. Each card: title + description.',
  );

  static const testimonials = SectionDef(
    Section.testimonials,
    'testimonials',
    Role.rBody,
    'A list of testimonial cards. Each: quote + author name + role.',
  );

  static const cta = SectionDef(
    Section.cta,
    'cta',
    Role.rVal,
    'A centered call-to-action section. Headline + button.',
  );

  static const footer = SectionDef(
    Section.footer,
    'footer',
    Role.rNote,
    'A minimal footer. Copyright + links.',
  );

  static const all = [hero, features, testimonials, cta, footer];
}

class SectionDef {
  final Section section;
  final String name;
  final Role role;
  final String description;
  const SectionDef(this.section, this.name, this.role, this.description);
}
