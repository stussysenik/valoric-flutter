// The live architecture graph, shared across every projection the same way
// [DesignModeScope] shares the chrome: an InheritedWidget so the canvas, the
// file tree, the properties inspector, and the command palette all read one
// model and can never drift. Holding it here (instead of as a top-level const)
// is what makes the property inspector *editable* — an edit in the inspector
// rebinds this, and every other surface reprojects from the new graph.
//
// The graph is still treated as immutable value: edits produce a new
// [ArchitectureGraph] (see its `withNode`) and flow through [onChange]. Nothing
// mutates in place, so the "one model, many views" invariant holds.

import 'package:flutter/widgets.dart';

import 'architecture_graph.dart';
import 'valoric_graph.dart';

class GraphScope extends InheritedWidget {
  final ArchitectureGraph graph;
  final ValueChanged<ArchitectureGraph> onChange;

  const GraphScope({
    super.key,
    required this.graph,
    required this.onChange,
    required super.child,
  });

  /// The live graph for this subtree. Reading it subscribes the caller to
  /// rebinds, so an edit anywhere repaints every projection. Falls back to the
  /// canonical [valoricGraph] when there is no [GraphScope] ancestor (e.g. the
  /// sidebar file tree, which lives outside the builder's scope).
  static ArchitectureGraph of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GraphScope>()?.graph ??
      valoricGraph;

  /// Push an edited graph up to the owner (the builder screen). Rebinds the
  /// scope; all readers repaint. No-op when there is no [GraphScope] ancestor.
  static void update(BuildContext context, ArchitectureGraph graph) {
    final scope = context.dependOnInheritedWidgetOfExactType<GraphScope>();
    if (scope != null) scope.onChange(graph);
  }

  @override
  bool updateShouldNotify(GraphScope oldWidget) => graph != oldWidget.graph;
}
