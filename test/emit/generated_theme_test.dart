// Generated-app design-system proof: the generated app renders inside a cohesive
// light theme seeded from the paint palette's blue-deep (so ripples, focus rings and
// borders inherit one palette), and buttons render as the two intentional variants
// the style algebra drives — filled (bg set) and ghost (border, no bg).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/emit/emit.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';

Future<App> _appFrom(String prompt) async {
  final generated = await const MockGenerator().generate(Prompt(prompt));
  final parsed = parseApp(generated.json);
  switch (parsed) {
    case PRefusal(refusal: final r):
      fail('parse refused: gate ${r.gate} at "${r.path}": ${r.msg}');
    case PApp(app: final app):
      return app;
  }
}

void main() {
  testWidgets('generated app mounts inside the seeded light theme', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a landing page'))));
    await tester.pumpAndSettle();

    // The Scaffold sits inside the GeneratedAppTheme, so resolving the theme at the
    // Scaffold yields the seeded light scheme — not the MaterialApp's default.
    final ctx = tester.element(find.byType(Scaffold).first);
    final scheme = Theme.of(ctx).colorScheme;
    final expected = const GeneratedAppTheme().light.colorScheme;

    expect(scheme.primary, expected.primary);
    expect(scheme.brightness, Brightness.light);
    expect(Theme.of(ctx).scaffoldBackgroundColor, const Color(0xFFFFFFFF));
  });

  testWidgets('a filled CTA button renders with its label', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a landing page'))));
    await tester.pumpAndSettle();

    // "Get Started" is a filled button (bg:"blue-mid") in the nav.
    expect(find.widgetWithText(InkWell, 'Get Started'), findsOneWidget);
  });

  testWidgets('a ghost button (border, no bg) renders after a row is added',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a todo list'))));
    await tester.pumpAndSettle();

    // No rows yet → the ghost "Drop" button (border hair, fg red-mid, no bg) is absent.
    expect(find.widgetWithText(InkWell, 'Drop'), findsNothing);

    await tester.enterText(find.byType(TextField), 'buy milk');
    await tester.pump();
    await tester.tap(find.widgetWithText(InkWell, 'Add'));
    await tester.pumpAndSettle();

    // After appending a row, the ghost "Drop" button renders once per row.
    expect(find.widgetWithText(InkWell, 'Drop'), findsOneWidget);
  });

  testWidgets('the tabbed app switches screens via the screen router', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('an app with tabs'))));
    await tester.pumpAndSettle();

    // The `view` cell opens on "home" → the Home screen is the only body shown.
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget); // the tab button, not the screen
    expect(find.text('Pick a section to dive in.'), findsOneWidget);

    // Tapping the Stats tab sets the `view` cell to "stats" → Stats replaces Home.
    await tester.tap(find.widgetWithText(InkWell, 'Stats'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('MRR'), findsOneWidget); // a stat card unique to the Stats screen
  });

  testWidgets('the landing page feature cards render their title and body',
      (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a landing page'))));
    await tester.pumpAndSettle();

    // The headline app's three feature cards are fed by field edges, so each
    // title and its body are present.
    expect(find.text('Fast'), findsOneWidget);
    expect(find.text('Honest'), findsOneWidget);
    expect(find.text('Yours'), findsOneWidget);
    expect(
        find.text(
            'Builds in seconds, not minutes. Describe it, see it, ship it.'),
        findsOneWidget);
  });

  testWidgets('tapping Vote increments that option count by exactly one',
      (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a poll'))));
    await tester.pumpAndSettle();

    // Seeded counts: Dark mode 12, Inline AI 9, Offline sync 4.
    expect(find.text('12'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    // Tap the first option's Vote button (Dark mode, seeded 12).
    await tester.tap(find.widgetWithText(InkWell, 'Vote').first);
    await tester.pumpAndSettle();

    // That option increments 12 -> 13; the others are unchanged.
    expect(find.text('13'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('moving a book unread -> read updates both live counts',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ValoricApp(app: await _appFrom('a reading list'))));
    await tester.pumpAndSettle();

    // Seeded: all three books on the unread shelf, none on read.
    expect(find.text('3'), findsOneWidget); // unread count
    expect(find.text('0'), findsOneWidget); // read count

    // The move button is labeled with the book title. It lives OUTSIDE the
    // each (move's key is a literal string), so it's the only InkWell carrying
    // that label — the row title is a plain Text, not an InkWell.
    await tester.tap(find.widgetWithText(InkWell, 'Atomic Habits'));
    await tester.pumpAndSettle();

    // One book left unread (3 -> 2), one arrived on the read shelf (0 -> 1).
    // The count is the unambiguous signal here: the move buttons (outside the
    // each) always carry every title as a label, so title text alone can't
    // distinguish shelves. The live counters prove the move landed.
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('tapping favorite flips the per-row indicator', (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ValoricApp(app: await _appFrom('a reading list'))));
    await tester.pumpAndSettle();

    // Three rows, all fav=false -> three "false" indicators, no "true" yet.
    expect(find.text('true'), findsNothing);
    expect(find.text('false'), findsNWidgets(3));

    // The ♥ favorite button is row-scoped via toggle on a path. There's one
    // per row; tap the first.
    await tester.tap(find.widgetWithText(InkWell, '♥').first);
    await tester.pumpAndSettle();

    // Exactly one row flipped true; the other two stay false.
    expect(find.text('true'), findsOneWidget);
    expect(find.text('false'), findsNWidgets(2));
  });

  testWidgets('a filterable list filters by category and updates a live count',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ValoricApp(app: await _appFrom('an inbox'))));
    await tester.pumpAndSettle();

    // Seeded: cur="work" -> three work titles, count badge reads "3".
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Write the brief'), findsOneWidget);
    expect(find.text('Call the plumber'), findsNothing); // a home title, filtered out

    // Tap "Home" (a `set` button outside the each) -> cur becomes "home",
    // shown re-derives, two home titles render, count reads "2".
    await tester.tap(find.widgetWithText(InkWell, 'Home'));
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget);
    expect(find.text('Call the plumber'), findsOneWidget);
    expect(find.text('Write the brief'), findsNothing); // a work title, now gone

    // Tap "Leisure" -> one leisure title, count reads "1".
    await tester.tap(find.widgetWithText(InkWell, 'Leisure'));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Read the new book'), findsOneWidget);
  });

  testWidgets('the kanban board seeds three live column counts', (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a kanban board'))));
    await tester.pumpAndSettle();

    // Seeded: two cards in To Do, one in In Progress, none in Done. The three
    // count() derived cells feed the column badges via show-int.
    expect(find.text('2'), findsOneWidget); // To Do badge
    expect(find.text('1'), findsOneWidget); // In Progress badge
    expect(find.text('0'), findsOneWidget); // Done badge
  });

  testWidgets('moving a card todo -> doing updates both column counts',
      (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a kanban board'))));
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget); // To Do
    expect(find.text('1'), findsOneWidget); // In Progress
    expect(find.text('0'), findsOneWidget); // Done

    // The move button lives OUTSIDE each (move's key is a literal string), so
    // it's the only InkWell carrying its label — card titles are plain Text.
    await tester.tap(find.widgetWithText(InkWell, 'Start Write specs'));
    await tester.pumpAndSettle();

    // One card left To Do (2 -> 1), one arrived In Progress (1 -> 2). The
    // counts are the unambiguous signal: move buttons always carry every card
    // title, so title text alone can't distinguish columns.
    expect(find.text('1'), findsOneWidget); // To Do
    expect(find.text('2'), findsOneWidget); // In Progress
    expect(find.text('0'), findsOneWidget); // Done, unchanged
  });

  testWidgets('a move button is a no-op when its card is not in `from`',
      (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a kanban board'))));
    await tester.pumpAndSettle();

    // d1 ("Review design") starts in In Progress, NOT Done. The "Revert" button
    // declares from:done — so its key isn't in `from` and move is a safe no-op.
    await tester.tap(find.widgetWithText(InkWell, 'Revert Review design'));
    await tester.pumpAndSettle();

    // All three counts unchanged.
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('tapping a star flips only that row', (tester) async {
    await tester
        .pumpWidget(MaterialApp(home: ValoricApp(app: await _appFrom('a kanban board'))));
    await tester.pumpAndSettle();

    // Three cards (two To Do + one In Progress), all star=false -> three
    // "false" indicators, no "true" yet.
    expect(find.text('true'), findsNothing);
    expect(find.text('false'), findsNWidgets(3));

    // The ★ star button is row-scoped via toggle on a path. One per row; tap
    // the first.
    final starFinder = find.widgetWithText(InkWell, '★').first;
    await tester.ensureVisible(starFinder);
    await tester.tap(starFinder);
    await tester.pumpAndSettle();

    // Exactly one row flipped true; the other two stay false.
    expect(find.text('true'), findsOneWidget);
    expect(find.text('false'), findsNWidgets(2));
  });

  // --- Reorder list: the first document using `before` for single-list reorder.
  // Order is asserted vertically — a title lower on screen (larger dy) ranks
  // below the ones above it, so the dy sequence reads the current order. ---

  testWidgets('the ranked list seeds in order a,b,c,d', (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ValoricApp(app: await _appFrom('a ranked list'))));
    await tester.pumpAndSettle();

    // Seeded order: Write specs, Prototype, Review design, Ship it.
    final a = tester.getTopLeft(find.text('Write specs')).dy;
    final b = tester.getTopLeft(find.text('Prototype')).dy;
    final c = tester.getTopLeft(find.text('Review design')).dy;
    final d = tester.getTopLeft(find.text('Ship it')).dy;

    expect(a, lessThan(b));
    expect(b, lessThan(c));
    expect(c, lessThan(d));
  });

  testWidgets('moving b before a reorders to b,a,c,d', (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ValoricApp(app: await _appFrom('a ranked list'))));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(InkWell, 'Move Prototype up'));
    await tester.pumpAndSettle();

    // Prototype now leads, ahead of Write specs; the tail is unchanged.
    final b = tester.getTopLeft(find.text('Prototype')).dy;
    final a = tester.getTopLeft(find.text('Write specs')).dy;
    final c = tester.getTopLeft(find.text('Review design')).dy;
    final d = tester.getTopLeft(find.text('Ship it')).dy;

    expect(b, lessThan(a));
    expect(a, lessThan(c));
    expect(c, lessThan(d));
  });

  testWidgets('moving c before a brings c to the front', (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ValoricApp(app: await _appFrom('a ranked list'))));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(InkWell, 'Move Review design to top'));
    await tester.pumpAndSettle();

    // Review design now leads; Write specs and Prototype keep their relative
    // order behind it, Ship it stays last.
    final c = tester.getTopLeft(find.text('Review design')).dy;
    final a = tester.getTopLeft(find.text('Write specs')).dy;
    final b = tester.getTopLeft(find.text('Prototype')).dy;
    final d = tester.getTopLeft(find.text('Ship it')).dy;

    expect(c, lessThan(a));
    expect(a, lessThan(b));
    expect(b, lessThan(d));
  });
}
