import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/templates.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

void main() {
  group('Editorial templates', () {
    test('reading-list template builds and has real content', () {
      final template = templateGallery.firstWhere((t) => t.id == 'reading-list');
      final app = template.appBuilder?.call();
      expect(app, isNotNull);
      final a = app!;

      // Must have cells for view + books.
      expect(a.cells.length, 2);

      // The books cell must have 6 items (real seed data).
      final booksCell = a.cells[1];
      expect(booksCell.id, 'books');
      final initVal = booksCell.init;
      expect(initVal, isA<VList>());
      final books = initVal as VList;
      expect(books.items.length, 6);

      // Every book must have a real title — no "Your text here" placeholders.
      for (final item in books.items) {
        expect(item, isA<VRec>());
        final rec = item as VRec;
        final title = rec.fields['title'] as VStr;
        expect(title.value.isNotEmpty, true);
        expect(title.value, isNot(contains('Your text')));
        expect(title.value, isNot(contains('Button')));
        expect(title.value, isNot(contains('[ Image ]')));
      }
    });

    test('product-catalog template builds and has real content', () {
      final template = templateGallery.firstWhere((t) => t.id == 'product-catalog');
      final app = template.appBuilder?.call();
      expect(app, isNotNull);
      final a = app!;

      // Has a view cell.
      expect(a.cells.length, 1);
      expect(a.cells[0].id, 'view');

      // Walk to the grid and verify 8 product cards with real names/prices.
      final rootStack = (a.root.k as NStack);
      final grid = (rootStack.kids[2].k as NGrid);
      expect(grid.kids.length, 8);

      for (final card in grid.kids) {
        final stack = card.k;
        expect(stack, isA<NStack>());
        final cardStack = stack as NStack;
        // Collect all text content in this card.
        final texts = <String>[];
        void walk(NodeKind k) {
          switch (k) {
            case NText(content: final c):
              texts.add(c);
            case NStack(kids: final kids):
              for (final kid in kids) {
                walk(kid.k);
              }
            case NGrid(kids: final kids):
              for (final kid in kids) {
                walk(kid.k);
              }
            default:
              break;
          }
        }
        walk(cardStack);

        // Must have a name (with uppercase) and a price (with \$).
        expect(texts.any((t) => t.contains(RegExp(r'[A-Z]'))), true);
        expect(texts.any((t) => t.startsWith('\$')), true);
        expect(texts.every((t) => !t.contains('Your text') && !t.contains('Button')), true);
      }
    });

    test('reading-list uses the full Style algebra on cards', () {
      final template = templateGallery.firstWhere((t) => t.id == 'reading-list');
      final a = template.appBuilder!.call();

      // Walk to the grid's first card.
      final rootStack = (a.root.k as NStack);
      final grid = (rootStack.kids[1].k as NGrid);
      final firstCard = (grid.kids.first.k as NStack);

      // Card style: bg + radius + border + shadow + pad (full Style surface).
      final cardStyle = grid.kids.first.style;
      expect(cardStyle.bg, isNotNull);
      expect(cardStyle.radius, isNotNull);
      expect(cardStyle.border, isNotNull);
      expect(cardStyle.shadow, isNotNull);
      expect(cardStyle.pad, isNotNull);

      // Card gap uses SpaceRank (not a raw pixel).
      expect(firstCard.gap, isA<SpaceRank>());
    });

    test('product-catalog hero uses a dark surface with ink-heavy bg', () {
      final template = templateGallery.firstWhere((t) => t.id == 'product-catalog');
      final a = template.appBuilder!.call();

      final rootStack = (a.root.k as NStack);
      final hero = (rootStack.kids.first.k as NStack);

      // Hero has ink-heavy background (dark surface).
      expect(rootStack.kids.first.style.bg, isNotNull);
      expect(hero.kids.length, 3); // title + sub + cta
    });
  });
}
