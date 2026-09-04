import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/composition_engine.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/scale/style.dart';

void main() {
  const sampleItems = [
    ReadingItem(
      key: 'b1',
      title: 'Design as Art',
      author: 'Bruno Munari',
      tag: 'Design',
      coverUrl: 'https://example.com/cover1.jpg',
    ),
    ReadingItem(
      key: 'b2',
      title: 'Grid Systems',
      author: 'Josef Müller-Brockmann',
      tag: 'Layout',
      coverUrl: 'https://example.com/cover2.jpg',
    ),
  ];

  group('DesignKnowledge.composeReadingList', () {
    test('produces a valid App with correct structure', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      // The App is built by the Dart API — correct by construction.
      expect(app.v, 0);
      expect(app.cells.length, 2);
      expect(app.cells[0].id, 'view');
      expect(app.cells[1].id, 'books');

      // Books cell must have 6 items (real seed data).
      final initVal = app.cells[1].init;
      expect(initVal, isA<VList>());
      final books = initVal as VList;
      expect(books.items.length, 2); // sampleItems has 2 entries
    });

    test('header uses Ts5 + WtBold for the title (hierarchy)', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      // Walk the root stack to find the header.
      final root = app.root;
      expect(root.k, isA<NStack>());
      final rootStack = root.k as NStack;
      final headerEntry = rootStack.kids.first;
      expect(headerEntry.id, 'header');
      expect(headerEntry.k, isA<NStack>());
      final headerStack = headerEntry.k as NStack;

      // First child is the title.
      final titleEntry = headerStack.kids.first;
      expect(titleEntry.style.step, TypeStep.Ts5);
      expect(titleEntry.style.weight, Weight.WtBold);
      expect(titleEntry.role, Role.rHead);
    });

    test('subtitle uses Ts0 + rSub + ink-soft (secondary)', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      final rootStack = (app.root.k as NStack);
      final headerStack = (rootStack.kids.first.k as NStack);
      final subtitleEntry = headerStack.kids[1];

      expect(subtitleEntry.style.step, TypeStep.Ts0);
      expect(subtitleEntry.role, Role.rSub);
      expect(subtitleEntry.style.fg, isA<PInk>());
    });

    test('card grid uses c3 + SpaceRank.between (generous whitespace)', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      final rootStack = (app.root.k as NStack);
      final gridEntry = rootStack.kids[1];
      expect(gridEntry.k, isA<NGrid>());
      final grid = gridEntry.k as NGrid;

      expect(grid.cols, Cols.c3);
      expect(grid.gap, SpaceRank.between);
    });

    test('each card has surface properties (bg, radius, border, shadow)', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      final rootStack = (app.root.k as NStack);
      final grid = (rootStack.kids[1].k as NGrid);

      for (final card in grid.kids) {
        expect(card.style.bg, isA<PPaper>());
        expect(card.style.radius, Radius.RaM);
        expect(card.style.border, Stroke.SkThin);
        expect(card.style.shadow, Elev.ElSoft);
        expect(card.style.pad, Measure.MsSnug);
      }
    });

    test('tag uses the accent color (PBlue) — one accent, lagom', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      final rootStack = (app.root.k as NStack);
      final grid = (rootStack.kids[1].k as NGrid);
      final firstCard = (grid.kids.first.k as NStack);

      // Last child of each card is the tag.
      final tagEntry = firstCard.kids.last;
      expect(tagEntry.style.fg, const PBlue(BlueTone.blueDeep));
    });

    test('produces IR with one cell per content field', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: sampleItems);

      // view (str) + books (list of rec with 5 fields)
      expect(app.cells.length, 2);
      expect(app.cells[0].id, 'view');
      expect(app.cells[1].id, 'books');

      final booksTy = app.cells[1].ty;
      expect(booksTy, isA<TList>());
      final listTy = booksTy as TList;
      expect(listTy.of, isA<TRec>());
      final recTy = listTy.of as TRec;
      expect(recTy.fields.length, 5); // key, title, author, tag, cover
    });

    test('empty items list produces a valid App with empty grid', () {
      const dk = DesignKnowledge();
      final app = dk.composeReadingList(items: const []);

      expect(app.v, 0);
      final rootStack = (app.root.k as NStack);
      final grid = (rootStack.kids[1].k as NGrid);
      expect(grid.kids, isEmpty);
    });
  });
}
