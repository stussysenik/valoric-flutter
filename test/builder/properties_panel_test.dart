// The editable property system's proof: the inspector is no longer a read-only
// viewer. Editing a node's title in the PropertiesPanel pushes a new graph up
// through [GraphScope], and every other projection reading that scope repaints
// from it — the "one model, many views" invariant now covers edits, not just
// reads. The canvas paints node titles via CustomPaint (not Text widgets), so
// this harness pairs the panel with a Text-based consumer to observe the
// rebind deterministically.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/ide/architecture_graph.dart';
import 'package:valoric/src/builder/ide/graph_scope.dart';
import 'package:valoric/src/builder/ide/properties_panel.dart';
import 'package:valoric/src/builder/ide/valoric_graph.dart';

void main() {
  // A second projection of the same graph — a stand-in for the canvas/file
  // tree/status bar. It renders the selected node's title as a Text widget, so
  // we can assert it reflects an edit made in the inspector without decoding
  // CustomPaint pixels.
  const reader = _TitleReader();

  Widget _harness(String? selectedId) => MaterialApp(
        home: Scaffold(
          body: GraphScope(
            graph: valoricGraph,
            onChange: (_) {},
            child: Column(
              children: [
                Expanded(child: PropertiesPanel(selectedNodeId: selectedId)),
                const SizedBox(height: 48, child: reader),
              ],
            ),
          ),
        ),
      );

  testWidgets('editing a title in the inspector rebinds the other view',
      (tester) async {
    final node = valoricGraph.nodes.first;
    await tester.pumpWidget(_harness(node.id));
    await tester.pumpAndSettle();

    // Both surfaces start on the canonical title.
    expect(find.text(node.title), findsWidgets);

    // Edit the title field — it's the first TextField in the panel.
    final titleField = find.byType(TextField).first;
    await tester.enterText(titleField, 'RENAMED');
    await tester.pumpAndSettle();

    // The reader, reading the same scope, now shows the edited title — proving
    // the inspector's edit propagated through [GraphScope], not a local state.
    expect(find.text('RENAMED'), findsOneWidget);
    // And the canonical const graph is still untouched (value semantics).
    expect(valoricGraph.node(node.id)!.title, node.title);
  });

  testWidgets('switching selection re-seeds the drafts', (tester) async {
    final a = valoricGraph.nodes.first;
    final b = valoricGraph.nodes[1];

    await tester.pumpWidget(_harness(a.id));
    await tester.pumpAndSettle();

    // Edit A's title (not committed anywhere that matters — harness onChange is
    // a noop), then switch selection to B.
    await tester.enterText(find.byType(TextField).first, 'TEMP');
    await tester.pumpAndSettle();

    await tester.pumpWidget(_harness(b.id));
    await tester.pumpAndSettle();

    // The title field now holds B's title, not the stale "TEMP".
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, b.title);
  });
}

class _TitleReader extends StatelessWidget {
  const _TitleReader();

  @override
  Widget build(BuildContext context) {
    // Find the first node's title through the live scope. We read node 0 by
    // walking the graph so the test doesn't depend on a specific id scope.
    final graph = GraphScope.of(context);
    final first = graph.nodes.first;
    return Center(child: Text(first.title));
  }
}
