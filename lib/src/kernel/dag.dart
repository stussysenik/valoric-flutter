// The Valoric DAG — the data-flow graph that drives evaluation.
//
// The IR's [EdgeData] list defines a directed graph: cells are nodes, edges
// are data-flow dependencies. Derived cells (those with `from` expressions)
// read other cells; edges connect source cells to the slots they feed. The
// evaluator folds over this graph in topological order — that's what makes
// glitch-freedom a measured property rather than an assertion.
//
// This module makes the DAG explicit: build it from an [App], query it
// (dependencies, dependents, sources, sinks), topologically sort it, detect
// cycles, and render it as a compact text graph for debugging and AI nav.
//
// The DAG is the bridge between the IR (data) and the evaluator (computation).
// Gate 2 guarantees acyclicity before a document reaches the evaluator, so
// [Dag.topoOrder] always yields a total order.

import '../ir/ir.dart';

/// A node in the DAG — either a cell or a node slot.
///
/// The DAG has two kinds of nodes:
///   - **Cell nodes** — hold state (authored or derived)
///   - **Slot nodes** — the text/label sinks that edges write to
///
/// An edge `src → dst` means "when `src` changes, recompute `dst`".
sealed class DagNode {
  const DagNode();
}

/// A cell node — holds a single value.
class DagCell extends DagNode {
  final String id;
  final Ty ty;
  final bool isDerived;

  const DagCell(this.id, this.ty, {this.isDerived = false});

  @override
  String toString() => 'cell:$id';
}

/// A slot node — the text or label of a UI node.
class DagSlot extends DagNode {
  final String nodeId;
  final Slot slot;

  const DagSlot(this.nodeId, this.slot);

  @override
  String toString() => 'slot:$nodeId.${slot.name}';
}

/// A directed edge in the DAG — "when src changes, recompute dst".
class DagEdge {
  final DagNode src;
  final DagNode dst;
  final Fn? fn; // optional transformation

  const DagEdge(this.src, this.dst, {this.fn});

  @override
  String toString() => '$src → $dst';
}

/// The data-flow graph — built from an [App], queried by the evaluator.
class Dag {
  final App app;
  final List<DagEdge> edges;
  final Map<String, DagNode> nodes;

  Dag._(this.app, this.edges, this.nodes);

  /// Build the DAG from an [App].
  ///
  /// Walks every edge in the IR and creates the corresponding graph edges.
  /// Also seeds the graph with all cell nodes (so isolated cells appear).
  factory Dag.fromApp(App app) {
    final edges = <DagEdge>[];
    final nodes = <String, DagNode>{};

    // Seed cell nodes.
    for (final c in app.cells) {
      nodes[c.id] = DagCell(c.id, c.ty, isDerived: c.from != null);
    }

    // Build edges from IR edge data.
    for (final e in app.edges) {
      final srcNode = switch (e.src) {
        SCell(id: final id) => nodes[id] ?? DagCell(id, const TStr()),
        SField(name: final name) => DagCell('.field:$name', const TStr()),
      };

      final dstNode = DagSlot(e.dst, e.slot);
      nodes[e.dst] = dstNode;

      edges.add(DagEdge(srcNode, dstNode, fn: e.fn));
    }

    // Build edges from derived cells (their `from` expression).
    for (final c in app.cells) {
      if (c.from != null) {
        final derived = nodes[c.id] as DagCell;
        for (final dep in Ir.exprCells(c.from!)) {
          final srcNode = nodes[dep] ?? DagCell(dep, const TStr());
          edges.add(DagEdge(srcNode, derived));
        }
      }
    }

    return Dag._(app, edges, nodes);
  }

  /// All source nodes — nodes with no incoming edges (authored cells).
  List<DagNode> get sources =>
      nodes.values.where((n) => !_hasIncoming(n)).toList();

  /// All sink nodes — nodes with no outgoing edges (UI slots).
  List<DagNode> get sinks =>
      nodes.values.where((n) => !_hasOutgoing(n)).toList();

  /// All derived cell nodes.
  List<DagCell> get derivedCells =>
      nodes.values.whereType<DagCell>().where((c) => c.isDerived).toList();

  /// Dependencies of [nodeId] — the cells it reads.
  List<String> dependencies(String nodeId) {
    final deps = <String>[];
    for (final e in edges) {
      if (e.dst.toString().contains(nodeId)) {
        deps.add(e.src.toString());
      }
    }
    return deps;
  }

  /// Dependents of [nodeId] — the cells/slots that read it.
  List<String> dependents(String nodeId) {
    final deps = <String>[];
    for (final e in edges) {
      if (e.src.toString().contains(nodeId)) {
        deps.add(e.dst.toString());
      }
    }
    return deps;
  }

  /// Topological order of derived cells — Kahn's algorithm.
  ///
  /// Gate 2 guarantees acyclicity, so this always yields a total order.
  /// The order is what the evaluator uses to recompute derived cells after
  /// a write, ensuring no observer sees a stale-mixed state.
  List<String> topoOrder() {
    final inDegree = <String, int>{};
    final adj = <String, List<String>>{};

    // Initialize.
    for (final c in derivedCells) {
      inDegree[c.id] = 0;
      adj[c.id] = [];
    }

    // Count in-degrees.
    for (final e in edges) {
      if (e.dst is DagCell) {
        final dstId = (e.dst as DagCell).id;
        final srcId = switch (e.src) {
          DagCell(id: final id) => id,
          DagSlot() => null,
        };
        if (srcId != null && inDegree.containsKey(dstId)) {
          inDegree[dstId] = inDegree[dstId] + 1;
          adj.putIfAbsent(srcId, () => []).add(dstId);
        }
      }
    }

    // Kahn's algorithm.
    final queue = <String>[];
    for (final entry in inDegree.entries) {
      if (entry.value == 0) queue.add(entry.key);
    }

    final order = <String>[];
    var i = 0;
    while (i < queue.length) {
      final cid = queue[i++];
      order.add(cid);
      for (final next in adj[cid] ?? []) {
        final deg = inDegree[next]! - 1;
        inDegree[next] = deg;
        if (deg == 0) queue.add(next);
      }
    }

    return order;
  }

  /// Detect cycles — returns the first cycle found, or null if acyclic.
  ///
  /// This is what gate 2 runs before a document reaches the evaluator.
  /// A cycle means a derived cell transitively depends on itself, which
  /// would cause infinite re-evaluation.
  List<String>? detectCycle() {
    final adj = <String, List<String>>{};
    for (final c in derivedCells) {
      adj[c.id] = [];
    }
    for (final e in edges) {
      if (e.dst is DagCell && e.src is DagCell) {
        final srcId = (e.src as DagCell).id;
        final dstId = (e.dst as DagCell).id;
        if (adj.containsKey(srcId) && adj.containsKey(dstId)) {
          adj[srcId]!.add(dstId);
        }
      }
    }

    // DFS-based cycle detection.
    final visited = <String, bool>{}; // false = in progress, true = done
    final path = <String>[];

    bool visit(String node) {
      if (visited[node] == true) return false;
      if (visited[node] == false) {
        // Found a cycle — extract it.
        final cycleStart = path.indexOf(node);
        return true;
      }
      visited[node] = false;
      path.add(node);
      for (final next in adj[node] ?? []) {
        if (visit(next)) return true;
      }
      path.removeLast();
      visited[node] = true;
      return false;
    }

    for (final node in adj.keys) {
      if (visit(node)) {
        final cycleStart = path.indexOf(node);
        return path.sublist(cycleStart)..add(node);
      }
    }

    return null;
  }

  /// Render the DAG as a compact text graph.
  String render() {
    final buf = StringBuffer();
    buf.writeln('DAG: ${nodes.length} nodes, ${edges.length} edges');
    buf.writeln('─' * 40);

    buf.writeln('Sources: ${sources.map(_nodeLabel).join(", ")}');
    buf.writeln('Sinks:   ${sinks.map(_nodeLabel).join(", ")}');
    buf.writeln('Derived: ${derivedCells.map((c) => c.id).join(", ")}');
    buf.writeln('');

    buf.writeln('Topo order: ${topoOrder().join(" → ")}');
    buf.writeln('');

    buf.writeln('Edges:');
    for (final e in edges) {
      final fnLabel = e.fn != null ? ' [${Ir.fnName(e.fn!)}]' : '';
      buf.writeln('  ${_nodeLabel(e.src)} → ${_nodeLabel(e.dst)}$fnLabel');
    }

    final cycle = detectCycle();
    if (cycle != null) {
      buf.writeln('');
      buf.writeln('⚠️ CYCLE: ${cycle.join(" → ")}');
    }

    return buf.toString();
  }

  String _nodeLabel(DagNode n) => switch (n) {
        DagCell(id: final id, isDerived: final d) => d ? '$id*' : id,
        DagSlot(nodeId: final id, slot: final s) => '$id.${Ir.slotName(s)}',
      };

  bool _hasIncoming(DagNode node) =>
      edges.any((e) => _sameNode(e.dst, node));

  bool _hasOutgoing(DagNode node) =>
      edges.any((e) => _sameNode(e.src, node));

  bool _sameNode(DagNode a, DagNode b) {
    return switch ((a, b)) {
      (DagCell(id: final aId), DagCell(id: final bId)) => aId == bId,
      (DagSlot(nodeId: aId, slot: aSlot), DagSlot(nodeId: bId, slot: bSlot)) =>
        aId == bId && aSlot == bSlot,
      _ => false,
    };
  }
}
