// The architecture graph is immutable value — the property editor's contract.
// [withNode] must return a *new* graph with the edited node swapped in and the
// original untouched, so an edit is a value the inspector pushes up through
// [GraphScope] instead of a mutation that silently corrupts the other views.
// [ArchNode.copyWith] is the per-node half of the same deal.

import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/ide/architecture_graph.dart';
import 'package:valoric/src/builder/ide/valoric_graph.dart';

void main() {
  group('ArchNode.copyWith', () {
    test('replaces only the named fields', () {
      const n = ArchNode(
        id: 'ir',
        title: 'IR',
        subtitle: 'the spine',
        col: ArchColumn.kernel,
        rank: 0,
        kind: ArchKind.kernelCore,
        files: ['lib/src/ir/ir.dart'],
        law: 'exhaustive switches',
      );
      final edited = n.copyWith(title: 'IR kernel', law: 'no dead code');

      expect(edited.title, 'IR kernel');
      expect(edited.law, 'no dead code');
      // Everything else carried over unchanged.
      expect(edited.id, 'ir');
      expect(edited.subtitle, 'the spine');
      expect(edited.col, ArchColumn.kernel);
      expect(edited.rank, 0);
      expect(edited.kind, ArchKind.kernelCore);
      expect(edited.files, ['lib/src/ir/ir.dart']);
    });

    test('is a value copy — original is untouched', () {
      const n = ArchNode(
          id: 'a', title: 'A', subtitle: 's', col: ArchColumn.gui, rank: 1, kind: ArchKind.appShell);
      n.copyWith(title: 'Z');
      expect(n.title, 'A');
    });
  });

  group('ArchitectureGraph.withNode', () {
    test('swaps the node of the same id, preserves order + edges', () {
      final g0 = valoricGraph;
      final target = g0.nodes.first;
      final edited = target.copyWith(title: 'RENAMED');

      final g1 = g0.withNode(edited);

      // New graph: same length, same edges, node replaced in place.
      expect(g1.nodes.length, g0.nodes.length);
      expect(g1.edges, g0.edges);
      expect(g1.nodes.first.id, target.id);
      expect(g1.nodes.first.title, 'RENAMED');

      // Original graph untouched (the inspector still holds the pre-edit value).
      expect(g0.nodes.first.title, target.title);
      expect(g0.nodes.first.title, isNot('RENAMED'));

      // It is a distinct instance — value semantics, not a shared mutation.
      expect(identical(g0, g1), isFalse);
    });

    test('node() resolves the edited record', () {
      final g0 = valoricGraph;
      final target = g0.nodes[2];
      final g1 = g0.withNode(target.copyWith(law: 'new law'));
      expect(g1.node(target.id)!.law, 'new law');
    });
  });
}
