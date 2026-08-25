// The composition engine — design knowledge as executable code.
//
// The kernel is a closed algebra (9 atoms, exhaustive switches). The emitter
// renders IR through Material 3. The DesignSystem configures the aesthetic.
// This file is the layer *between* them: it owns design knowledge as code.
//
// Each composition method encodes a composition pattern — what nodes to create,
// how to style them, what spacing/typography/color to apply — and returns a
// valid IR [App] the emitter renders beautifully. The methods encode *why*
// decisions are made (Scandinavian principles), not just *what* the output is.
//
// This is the long-term moat. Templates are additive (each new template is a
// file). Knowledge is multiplicative (each new composition teaches the system
// about patterns that apply everywhere). Anyone can copy templates; copying
// encoded design judgment requires copying the entire philosophy.

import '../ir/ir.dart';
import '../scale/style.dart';

/// One content item for a reading-list composition.
class ReadingItem {
  final String key;
  final String title;
  final String author;
  final String tag;
  final String coverUrl;

  const ReadingItem({
    required this.key,
    required this.title,
    required this.author,
    required this.tag,
    required this.coverUrl,
  });
}

/// Owns design knowledge as executable code. Each method produces IR from
/// high-level intent, encoding Scandinavian design principles as decisions.
class DesignKnowledge {
  const DesignKnowledge();

  /// Compose an editorial reading list: header, responsive grid of book cards
  /// (cover + title + author + tag), tap opens detail.
  ///
  /// Encodes these design decisions:
  /// - TypeStep.Ts5 + WtBold for the page title: the largest step, maximum
  ///   weight, establishes the typographic hierarchy in one glance.
  /// - TypeStep.Ts1 + rSub for the subtitle: one step up from body, role "sub"
  ///   maps to titleMedium — clearly secondary but still prominent.
  /// - SpaceRank.between for the page gap: 20px between major sections.
  ///   Generous whitespace is the Scandinavian signature — it breathes.
  /// - NGrid c3 + SpaceRank.between for the card grid: 3 columns, 20px gap.
  ///   Cards need room; cramming them kills the editorial feel.
  /// - PPaper(paperSoft) + RaM + SkThin + ElSoft per card: white background,
  ///   8px radius, 1px border, soft shadow. A card looks like a card — honest.
  /// - SpaceRank.within for card internal padding: 8px keeps content tight
  ///   against the card edge without touching it.
  /// - PBlue(blueDeep) for tags: the ONE accent color. Never two. Lagom.
  App composeReadingList({required List<ReadingItem> items}) {
    final cells = <Cell>[
      const Cell('view', TStr(), init: VStr('list')),
      Cell(
        'books',
        const TList(TRec([
          Field('key', TStr()),
          Field('title', TStr()),
          Field('author', TStr()),
          Field('tag', TStr()),
          Field('cover', TStr()),
        ])),
        init: VList(
          const TRec([
            Field('key', TStr()),
            Field('title', TStr()),
            Field('author', TStr()),
            Field('tag', TStr()),
            Field('cover', TStr()),
          ]),
          [
            for (final item in items)
              VRec({
                'key': VStr(item.key),
                'title': VStr(item.title),
                'author': VStr(item.author),
                'tag': VStr(item.tag),
                'cover': VStr(item.coverUrl),
              }),
          ],
        ),
      ),
    ];

    // Header: title + subtitle. Ts5/bold = headline, Ts1/sub = supporting text.
    final header = ChildEntry('header', '0', NStack(Dir.dv, SpaceRank.within, [
      ChildEntry('title', '0', const NText('Reading List'),
          style: const Style(step: TypeStep.Ts5, weight: Weight.WtBold), role: Role.rHead),
      ChildEntry('subtitle', '1', const NText('Books that shaped how I think about design.'),
          style: const Style(fg: PInk(InkTone.inkSoft), step: TypeStep.Ts0), role: Role.rSub),
    ]));

    // Card grid: 3 columns, 20px gap. Each card is a stack with surface props.
    final grid = ChildEntry('grid', '1', NGrid(Cols.c3, SpaceRank.between, [
      for (final item in items) _bookCard(item),
    ]));

    return App(0, cells, [], Node('app', NStack(Dir.dv, SpaceRank.between, [header, grid])));
  }

  /// One book card: cover image + title + author + tag, in a styled stack.
  ///
  /// The card is an NStack with surface properties (bg, radius, border,
  /// shadow) — the emitter renders it as a Material 3 Card. The card is the
  /// atomic unit of editorial layout: a bounded surface that groups related
  /// content visually.
  ChildEntry _bookCard(ReadingItem item) {
    return ChildEntry(item.key, item.key, NStack(Dir.dv, SpaceRank.within, [
      ChildEntry('${item.key}_img', '0', NImg(item.coverUrl, '${item.title} cover')),
      ChildEntry('${item.key}_title', '1', NText(item.title),
          style: const Style(weight: Weight.WtBold, step: TypeStep.Ts1), role: Role.rSub),
      ChildEntry('${item.key}_author', '2', NText(item.author),
          style: const Style(fg: PInk(InkTone.inkSoft), step: TypeStep.TsM1)),
      ChildEntry('${item.key}_tag', '3', NText(item.tag),
          style: const Style(fg: PBlue(BlueTone.blueDeep), step: TypeStep.TsM1, weight: Weight.WtMedium)),
    ]),
        style: const Style(
          bg: PPaper(PaperTone.paperSoft),
          radius: Radius.RaM,
          border: Stroke.SkThin,
          shadow: Elev.ElSoft,
          pad: Measure.MsSnug,
        ));
  }
}
