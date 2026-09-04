// The architecture node graph's diagramming aids: the grid + rulers default on,
// and the floating canvas controls toggle each one. A toggle flip is observed by
// the icon color changing — active (accent) ↔ inactive (muted) — which only
// happens when the painter's view flag flips and the tree repaints. Also proves
// the canvas survives a drag (the same pan transform the grid + rulers project
// through) without throwing during paint. Plus the multiplayer presence overlay.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/ide/graph_canvas.dart';
import 'package:valoric/src/builder/ide/graph_scope.dart';
import 'package:valoric/src/builder/ide/valoric_graph.dart';
import 'package:valoric/src/realtime/presence.dart';

Color _iconColor(WidgetTester tester, IconData icon) =>
    (tester.widget<Icon>(find.byIcon(icon))).color!;

// The canvas reads its graph through [GraphScope], so the test harness must
// provide one — mirroring how [BuilderScreen] hosts it in the product.
Widget _harness({required GraphCanvas canvas}) => MaterialApp(
      home: Scaffold(
        body: GraphScope(
          graph: valoricGraph,
          onChange: (_) {},
          child: canvas,
        ),
      ),
    );

void main() {
  testWidgets('grid + rulers default on; toggles flip active state', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(canvas: const GraphCanvas(onSelectNode: _noop)),
    );
    await tester.pumpAndSettle();

    final grid = Icons.grid_on_outlined;
    final ruler = Icons.straighten_outlined;
    expect(find.byIcon(grid), findsOneWidget);
    expect(find.byIcon(ruler), findsOneWidget);

    final gridOn = _iconColor(tester, grid);
    final rulerOn = _iconColor(tester, ruler);

    // Toggle grid off → its icon color changes; ruler untouched.
    await tester.tap(find.byIcon(grid));
    await tester.pumpAndSettle();
    expect(_iconColor(tester, grid), isNot(equals(gridOn)));
    expect(_iconColor(tester, ruler), equals(rulerOn));

    // Toggle ruler off → its icon color changes.
    await tester.tap(find.byIcon(ruler));
    await tester.pumpAndSettle();
    expect(_iconColor(tester, ruler), isNot(equals(rulerOn)));

    // Both back on → original colors return.
    await tester.tap(find.byIcon(grid));
    await tester.tap(find.byIcon(ruler));
    await tester.pumpAndSettle();
    expect(_iconColor(tester, grid), equals(gridOn));
    expect(_iconColor(tester, ruler), equals(rulerOn));
  });

  testWidgets('canvas survives a pan gesture without throwing', (tester) async {
    await tester.pumpWidget(
      _harness(canvas: const GraphCanvas(onSelectNode: _noop)),
    );
    await tester.pumpAndSettle();

    final center = tester.getCenter(find.byType(GraphCanvas));
    await tester.timedDragFrom(
      center,
      const Offset(0, -40),
      const Duration(milliseconds: 100),
    );
    await tester.pumpAndSettle();

    // No exception + the surface still mounts.
    expect(find.byType(GraphCanvas), findsOneWidget);
  });

  // The presence overlay: the canvas paints a remote collaborator's cursor + the
  // node they have selected, fed by a roster. Verifies the painter accepts the
  // roster without throwing.
  testWidgets('presence overlay renders cursors + selection highlights', (
    tester,
  ) async {
    final node = valoricGraph.nodes.first;
    final roster = <String, Presence>{
      'ghost-a': Presence(
        userId: 'ghost-a',
        name: 'ada',
        color: const Color(0xFF8B5CF6),
        cursor: const Offset(120, 200),
        selectedNodeId: node.id,
        lastSeen: DateTime(2026),
      ),
      'ghost-b': Presence(
        userId: 'ghost-b',
        name: 'lin',
        color: const Color(0xFF34D399),
        cursor: const Offset(300, 400),
        lastSeen: DateTime(2026),
      ),
    };

    await tester.pumpWidget(
      _harness(
        canvas: GraphCanvas(
          onSelectNode: _noop,
          presences: roster,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Painted without throwing and the canvas still mounts.
    expect(find.byType(GraphCanvas), findsOneWidget);
  });
}

void _noop(String? _) {}
