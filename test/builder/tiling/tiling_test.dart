import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/tiling/tiling.dart';

void main() {
  group('TilingModel.initial', () {
    test('three-column layout, preview focused', () {
      final m = TilingModel.initial();
      expect(m.leafCount, 3);
      expect(m.focusedId, 1);
      expect(m.leaves.map((l) => l.panel).toList(),
          [TilePanel.prompt, TilePanel.preview, TilePanel.inspector]);
      expect(m.signature, 'H0.23[prompt0 H0.69[preview1 inspector2]]');
    });

    test('ids are unique across splits and leaves', () {
      final m = TilingModel.initial();
      final ids = <int>[];
      void walk(TilingNode n) => switch (n) {
            TilingLeaf(:final id) => ids.add(id),
            TilingSplit(:final id, :final first, :final second) =>
              [ids.add(id), walk(first), walk(second)],
          };
      walk(m.root);
      expect(ids.toSet().length, ids.length);
    });
  });

  group('focus', () {
    test('moves focus to an existing leaf', () {
      final m = TilingModel.initial().focus(2);
      expect(m.focusedId, 2);
      expect(m.leafCount, 3); // structure untouched
    });

    test('focus to a non-existent leaf is a no-op', () {
      final m = TilingModel.initial().focus(99);
      expect(m.focusedId, 1);
    });

    test('focusNext / focusPrev wrap and preserve structure', () {
      var m = TilingModel.initial();
      expect(m.focusedId, 1);
      m = m.focusNext();
      expect(m.focusedId, 2);
      m = m.focusNext();
      expect(m.focusedId, 0); // wrap
      m = m.focusPrev();
      expect(m.focusedId, 2); // wrap back
      expect(m.leafCount, 3);
    });
  });

  group('resize', () {
    test('sets a split fraction', () {
      final m = TilingModel.initial().resize(4, 0.6);
      expect(m.signature, 'H0.23[prompt0 H0.60[preview1 inspector2]]');
      expect(m.leafCount, 3);
    });

    test('clamps fraction to [0.05, 0.95]', () {
      expect(TilingModel.initial().resize(3, 0.0).signature,
          'H0.05[prompt0 H0.69[preview1 inspector2]]');
      expect(TilingModel.initial().resize(3, 1.0).signature,
          'H0.95[prompt0 H0.69[preview1 inspector2]]');
    });

    test('unknown split id is a no-op', () {
      final m = TilingModel.initial().resize(99, 0.5);
      expect(m.signature, TilingModel.initial().signature);
    });
  });

  group('split', () {
    test('replaces a leaf with a 50/50 split holding a duplicate', () {
      final m = TilingModel.initial().split(0, TilingAxis.vertical);
      expect(m.leafCount, 4);
      // prompt (id 0) now sits in a new vertical split with a duplicate panel.
      expect(m.hasLeaf(0), true);
      final dup = m.leaves.where((l) => l.panel == TilePanel.prompt).toList();
      expect(dup.length, 2);
    });

    test('split minted two new ids and advanced nextId by 2', () {
      final m = TilingModel.initial().split(1, TilingAxis.horizontal);
      expect(m.nextId, 7); // initial nextId 5 + 2
    });

    test('split preserves focus', () {
      final m = TilingModel.initial().focus(2).split(0, TilingAxis.vertical);
      expect(m.focusedId, 2);
    });

    test('split on unknown leaf is a no-op', () {
      final m = TilingModel.initial().split(99, TilingAxis.vertical);
      expect(m.leafCount, 3);
      expect(m.nextId, 5);
    });
  });

  group('close', () {
    test('removes a leaf and promotes its sibling', () {
      final m = TilingModel.initial().close(0);
      expect(m.leafCount, 2);
      expect(m.hasLeaf(0), false);
      expect(m.leaves.map((l) => l.panel).toList(),
          [TilePanel.preview, TilePanel.inspector]);
    });

    test('closing the focused leaf moves focus to a survivor', () {
      final m = TilingModel.initial().focus(0).close(0);
      expect(m.hasLeaf(0), false);
      expect(m.hasLeaf(m.focusedId), true);
    });

    test('closing the only pane is a no-op', () {
      final single = TilingModel(
        root: const TilingLeaf(id: 0, panel: TilePanel.preview),
        focusedId: 0,
        nextId: 1,
      );
      final m = single.close(0);
      expect(m.leafCount, 1);
      expect(m.focusedId, 0);
    });

    test('focus survives a close elsewhere', () {
      final m = TilingModel.initial().focus(1).close(2);
      expect(m.focusedId, 1);
      expect(m.leafCount, 2);
    });
  });

  group('immutability', () {
    test('operations do not mutate the original', () {
      final base = TilingModel.initial();
      final sig = base.signature;
      base.focus(2).resize(4, 0.6).split(0, TilingAxis.vertical).close(1);
      expect(base.signature, sig);
      expect(base.focusedId, 1);
      expect(base.leafCount, 3);
    });
  });
}
