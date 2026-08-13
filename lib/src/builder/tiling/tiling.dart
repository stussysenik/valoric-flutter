// The tiling window engine — an immutable binary split-tree.
//
// The builder chrome is a real tiling WM (i3/sway-style): a binary tree whose
// leaves are panels and whose splits divide space between two children along an
// axis. Every operation returns a NEW tree; nothing mutates in place. The view is
// a pure projection of this model — change the model, the layout follows.
//
// Identity is by stable int id (not by tree position): a split or leaf keeps its
// id across structural changes, so focus and resize targets survive a split or
// close. Focus is an invariant — it always points at a leaf that exists.

/// Which way a split carves its space.
enum TilingAxis { horizontal, vertical }

/// The panel a leaf hosts. The view maps a [TilePanel] to its content; the engine
/// only cares that leaves are distinguishable.
enum TilePanel { prompt, preview, inspector }

sealed class TilingNode {
  const TilingNode();
}

/// A split divides its space between [first] and [second]: [first] gets
/// [fraction] of it (0..1, clamped on resize). Stable [id] lets the gutter
/// target this exact split.
class TilingSplit extends TilingNode {
  final int id;
  final TilingAxis axis;
  final double fraction;
  final TilingNode first;
  final TilingNode second;

  const TilingSplit({
    required this.id,
    required this.axis,
    required this.fraction,
    required this.first,
    required this.second,
  });

  TilingSplit copyWith({
    TilingAxis? axis,
    double? fraction,
    TilingNode? first,
    TilingNode? second,
  }) =>
      TilingSplit(
        id: id,
        axis: axis ?? this.axis,
        fraction: fraction ?? this.fraction,
        first: first ?? this.first,
        second: second ?? this.second,
      );
}

/// A leaf hosts one panel. Stable [id] is the focus + close handle.
class TilingLeaf extends TilingNode {
  final int id;
  final TilePanel panel;

  const TilingLeaf({required this.id, required this.panel});

  TilingLeaf copyWith({TilePanel? panel}) =>
      TilingLeaf(id: id, panel: panel ?? this.panel);
}

class TilingModel {
  final TilingNode root;
  final int focusedId;
  final int _nextId;

  const TilingModel({
    required this.root,
    required this.focusedId,
    required int nextId,
  }) : _nextId = nextId;

  int get nextId => _nextId;

  /// The three-column builder: prompt (left) | preview (center) | inspector
  /// (right). Mirrors the current chrome exactly — only the structure is new.
  factory TilingModel.initial() => TilingModel(
        root: const TilingSplit(
          id: 3,
          axis: TilingAxis.horizontal,
          fraction: 0.23,
          first: TilingLeaf(id: 0, panel: TilePanel.prompt),
          second: TilingSplit(
            id: 4,
            axis: TilingAxis.horizontal,
            fraction: 0.69,
            first: TilingLeaf(id: 1, panel: TilePanel.preview),
            second: TilingLeaf(id: 2, panel: TilePanel.inspector),
          ),
        ),
        focusedId: 1,
        nextId: 5,
      );

  // -- Queries ---------------------------------------------------------------

  /// Leaves in visual (left-to-right, top-to-bottom) order.
  List<TilingLeaf> get leaves => _inOrder(root);

  List<TilingLeaf> _inOrder(TilingNode node) => switch (node) {
        TilingLeaf() => [node],
        TilingSplit(first: final a, second: final b) =>
          [..._inOrder(a), ..._inOrder(b)],
      };

  int get leafCount => leaves.length;

  bool hasLeaf(int id) => leaves.any((l) => l.id == id);

  /// Canonical structure string — compact, order-stable, great for tests and
  /// debugging. Splits: `H`/`V` + fraction; leaves: panel initial + id.
  /// Example: `H0.23[pl0 H0.69[pl1 pl2]]`
  String get signature => _sig(root);

  String _sig(TilingNode node) => switch (node) {
        TilingLeaf(:final id, :final panel) => '${panel.name}$id',
        TilingSplit(:final axis, :final fraction, :final first, :final second) =>
          '${axis.name[0].toUpperCase()}${fraction.toStringAsFixed(2)}[${_sig(first)} ${_sig(second)}]',
      };

  // -- Operations (each returns a new model) ---------------------------------

  TilingModel focus(int leafId) => hasLeaf(leafId)
      ? TilingModel(root: root, focusedId: leafId, nextId: _nextId)
      : this;

  TilingModel focusNext() => _focusDelta(1);
  TilingModel focusPrev() => _focusDelta(-1);

  TilingModel _focusDelta(int delta) {
    final ls = leaves;
    final i = ls.indexWhere((l) => l.id == focusedId);
    final next = i == -1 ? 0 : (i + delta) % ls.length;
    return TilingModel(
        root: root, focusedId: ls[next].id, nextId: _nextId);
  }

  /// Resize the split [splitId] to [fraction], clamped so neither pane
  /// collapses below 5%.
  TilingModel resize(int splitId, double fraction) {
    final f = fraction.clamp(0.05, 0.95);
    return TilingModel(
      root: _edit(
        root,
        (n) => n is TilingSplit && n.id == splitId,
        (n) => (n as TilingSplit).copyWith(fraction: f),
      ),
      focusedId: focusedId,
      nextId: _nextId,
    );
  }

  /// Split leaf [leafId] along [axis]: replace it with a 50/50 split holding the
  /// original leaf and a duplicate of the same panel.
  TilingModel split(int leafId, TilingAxis axis) {
    if (!hasLeaf(leafId)) return this; // no-op: leaf not found
    final splitId = _nextId;
    final newLeafId = _nextId + 1;
    return TilingModel(
      root: _edit(
        root,
        (n) => n is TilingLeaf && n.id == leafId,
        (n) {
          final leaf = n as TilingLeaf;
          return TilingSplit(
            id: splitId,
            axis: axis,
            fraction: 0.5,
            first: leaf,
            second: TilingLeaf(id: newLeafId, panel: leaf.panel),
          );
        },
      ),
      focusedId: focusedId,
      nextId: _nextId + 2,
    );
  }

  /// Close leaf [leafId]: remove it, promote its sibling into its place. Closing
  /// the only pane is a no-op. Focus follows into the surviving subtree.
  TilingModel close(int leafId) {
    if (root is TilingLeaf) return this;
    final newRoot = _remove(root, leafId);
    var m = TilingModel(
        root: newRoot, focusedId: focusedId, nextId: _nextId);
    if (!m.hasLeaf(focusedId)) {
      m = TilingModel(
          root: newRoot,
          focusedId: m.leaves.first.id,
          nextId: _nextId);
    }
    return m;
  }

  // -- Tree transforms --------------------------------------------------------

  /// Rebuild the tree, applying [f] at the single node matching [test].
  TilingNode _edit(
    TilingNode node,
    bool Function(TilingNode) test,
    TilingNode Function(TilingNode) f,
  ) =>
      switch (node) {
        TilingLeaf() => test(node) ? f(node) : node,
        TilingSplit(:final id, :final axis, :final fraction, :final first, :final second) =>
          test(node)
              ? f(node)
              : TilingSplit(
                  id: id,
                  axis: axis,
                  fraction: fraction,
                  first: _edit(first, test, f),
                  second: _edit(second, test, f),
                ),
      };

  /// Return the tree with leaf [leafId] removed; its sibling takes its place.
  TilingNode _remove(TilingNode node, int leafId) => switch (node) {
        TilingLeaf() => node,
        TilingSplit(:final id, :final axis, :final fraction, :final first, :final second) =>
          _removeFromSplit(id, axis, fraction, first, second, leafId),
      };

  TilingNode _removeFromSplit(
    int sid,
    TilingAxis axis,
    double fraction,
    TilingNode first,
    TilingNode second,
    int leafId,
  ) {
    if (first is TilingLeaf && first.id == leafId) return second;
    if (second is TilingLeaf && second.id == leafId) return first;
    if (first is TilingSplit) {
      final newFirst = _remove(first, leafId);
      if (!identical(newFirst, first)) {
        return TilingSplit(
            id: sid,
            axis: axis,
            fraction: fraction,
            first: newFirst,
            second: second);
      }
    }
    if (second is TilingSplit) {
      final newSecond = _remove(second, leafId);
      if (!identical(newSecond, second)) {
        return TilingSplit(
            id: sid,
            axis: axis,
            fraction: fraction,
            first: first,
            second: newSecond);
      }
    }
    return TilingSplit(
        id: sid,
        axis: axis,
        fraction: fraction,
        first: first,
        second: second);
  }
}
