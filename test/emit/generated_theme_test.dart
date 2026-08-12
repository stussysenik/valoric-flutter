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
    final expected = ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB), brightness: Brightness.light);

    expect(scheme.primary, expected.primary);
    expect(scheme.brightness, Brightness.light);
    expect(Theme.of(ctx).scaffoldBackgroundColor, const Color(0xFFF9FAFB));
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
}
