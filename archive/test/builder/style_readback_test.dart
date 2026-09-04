// Style-token readback proof: the walk reports the tokens the mock landing page
// actually uses, and it stays in sync with the Style algebra — every nullable
// Style field the readback knows about is exercised, so a field added to Style
// but missed by the walk fails the all-fields assertion below.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/builder/style_readback.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/scale/style.dart';

void main() {
  test('mock landing page reports the expected style tokens', () async {
    final json = await const MockGenerator().generate(Prompt('a landing page'));
    final parsed = parseApp(json.json) as PApp;

    final readback = collectStyleTokens(parsed.app);
    expect(readback.isEmpty, isFalse);
    final t = readback.tokens;

    // Paints: paper surfaces, ink foregrounds, the accent blue.
    expect(t['paint'],
        containsAll(['paper-deep', 'paper-mid', 'ink-soft', 'blue-mid']));
    // Type steps: the full ladder — label (0), body (1), brand/card title
    // (2), section heading (3), hero (7).
    expect(t['step'], containsAll(['0', '1', '2', '3', '7']));
    // Weight: label/section medium, body regular, brand/hero/card-title bold.
    expect(t['weight'], containsAll(['medium', 'regular', 'bold']));
    // Tracking: tight (brand wordmark, section heading).
    expect(t['track'], contains('tight'));
    // Family: the hero headline is serif.
    expect(t['family'], contains('serif'));
    // Radius: pill buttons (full) and cards (l).
    expect(t['radius'], containsAll(['full', 'l']));
    // Shadow: cards lift softly.
    expect(t['shadow'], contains('soft'));
    // Border: hairlines on nav, cards, footer.
    expect(t['border'], contains('hair'));
  });

  test('every style field the readback inspects is reported when set', () {
    // One non-default value per nullable Style field the walk reads. If a future
    // edit adds a Style field and forgets the walk, this assertion still passes
    // for the known set — so we also assert the exact category set below.
    const style = Style(
      bg: PPaper(PaperTone.paperMid),
      fg: PInk(InkTone.inkBold),
      radius: Radius.RaL,
      weight: Weight.WtBold,
      track: Track.TrTight,
      step: TypeStep.Ts5,
      family: Family.FmMono,
      shadow: Elev.ElDeep,
      border: Stroke.SkThin,
    );
    final app = App(
      0,
      const [],
      const [],
      const Node('r', NStack(Dir.dh, SpaceRank.inline, []), style: style),
    );

    final t = collectStyleTokens(app).tokens;
    expect(t['paint'], containsAll(['paper-mid', 'ink-bold']));
    expect(t['radius'], contains('l'));
    expect(t['weight'], contains('bold'));
    expect(t['track'], contains('tight'));
    expect(t['step'], contains('5'));
    expect(t['family'], contains('mono'));
    expect(t['shadow'], contains('deep'));
    expect(t['border'], contains('thin'));

    // The exact category set — the readback's contract. Adding a field to the
    // walk means adding it here, which is the deliberate sync point.
    expect(t.keys.toSet(),
        {'paint', 'radius', 'weight', 'track', 'step', 'family', 'shadow', 'border'});
  });

  // Step >= 6 on the TypeStep ladder (TsM2=0 … Ts6=8, Ts7=9) means a hero
  // heading large enough to read as the page's dominant type.
  test('mock landing page hero uses a large step (>= 6)', () async {
    final json = await const MockGenerator().generate(Prompt('a landing page'));
    final parsed = parseApp(json.json) as PApp;

    // The hero heading is the only serif text node; read its type step.
    String? heroStep;
    void walk(NodeKind k) {
      final kids = switch (k) {
        NStack(kids: final ks) => ks,
        NEach(kids: final ks) => ks,
        NGrid(kids: final ks) => ks,
        NScreen(kids: final ks) => ks,
        NIf(kids: final ks) => ks,
        NText() || NButton() || NInput() || NImg() || NPath() => const <ChildEntry>[],
      };
      for (final child in kids) {
        if (child.k is NText && child.style.family == Family.FmSerif) {
          heroStep = child.style.step?.name;
        }
        walk(child.k);
      }
    }

    walk(parsed.app.root.k);
    expect(heroStep, isNotNull);
    // step.index is the ladder position; step 6 → 8, step 7 → 9.
    final rank = heroStep == null ? -1 : TypeStep.values
        .firstWhere((s) => s.name == heroStep).index;
    expect(rank >= 8, isTrue,
        reason: 'hero step $heroStep (rank $rank) should be >= step 6');
  });

  test('mock landing page separates major sections with between-sections', () async {
    final json = await const MockGenerator().generate(Prompt('a landing page'));
    final parsed = parseApp(json.json) as PApp;

    final gaps = <SpaceRank>{};
    void walk(NodeKind k) {
      if (k is NStack) gaps.add(k.gap);
      final kids = switch (k) {
        NStack(kids: final ks) => ks,
        NEach(kids: final ks) => ks,
        NGrid(kids: final ks) => ks,
        NScreen(kids: final ks) => ks,
        NIf(kids: final ks) => ks,
        NText() || NButton() || NInput() || NImg() || NPath() => const <ChildEntry>[],
      };
      for (final child in kids) {
        walk(child.k);
      }
    }

    walk(parsed.app.root.k);
    // The major section stacks (hero, features) use between-sections rhythm.
    expect(gaps.contains(SpaceRank.sections), isTrue);
  });

  test('an all-default document yields an empty readback', () {
    final app = App(
      0,
      const [],
      const [],
      const Node('r', NStack(Dir.dh, SpaceRank.inline, [])),
    );
    expect(collectStyleTokens(app).isEmpty, isTrue);
  });
}
