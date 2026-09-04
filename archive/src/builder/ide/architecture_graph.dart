// The Valoric architecture as data — a node graph the IDE canvas renders and
// the file tree + properties panel read. One immutable model drives every
// projection (canvas, tree, inspector), so they can never drift: select a node
// in the graph and the inspector shows the same record the tree highlights.
//
// The graph is a faithful map of lib/src: every artifact the kernel, the GUI
// walk, and the pattern/tooling layers own is a node; every "reads / yields /
// folds into" relationship is an edge. Positions are column + rank, laid out by
// the canvas, never hand-tuned per node — adding a file means adding a row.

import 'package:flutter/material.dart';

/// The three columns of the architecture. Order is the left→right canvas order.
enum ArchColumn {
  kernel('KERNEL', Color(0xFF8B5CF6)), // violet — the substrate
  gui('GUI', Color(0xFF5C7CFF)), // electric blue — the live projection
  patterns('PATTERNS', Color(0xFF34D399)); // emerald — the tooling + seams

  final String title;
  final Color color;
  const ArchColumn(this.title, this.color);
}

/// What kind of artifact a node represents — drives the tree icon, the canvas
//  glyph, and which property fields the inspector shows.
enum ArchKind {
  kernelCore, // the fold/eval core (ir, eval, history)
  emitWalk, // the IR→widget projection
  parser, // the two-gate judge
  scaleStyle, // the paint/measure vocabulary
  generator, // LLM seam (cerebras / mock)
  corpus, // seeded example documents
  designSystem, // switchable chrome
  appShell, // the builder product surface
}

/// A single artifact in the architecture. [col] + [rank] place it in a column;
//  the canvas turns that into a pixel position, so the data never knows about
//  screen coordinates.
class ArchNode {
  final String id;
  final String title;
  final String subtitle;
  final ArchColumn col;
 final int rank;
  final ArchKind kind;

  /// The lib/src files that realize this node (tree + inspector read these).
  final List<String> files;

  /// One-line invariant the inspector surfaces as the node's "law".
  final String law;

  const ArchNode({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.col,
    required this.rank,
    required this.kind,
    this.files = const [],
    this.law = '',
  });

  /// Immutable edit — returns a copy with the named fields replaced. The graph
  /// itself never mutates; [ArchitectureGraph.withNode] swaps the node in, so
  /// every projection reading through [GraphScope] reprojects from one model.
  ArchNode copyWith({
    String? title,
    String? subtitle,
    ArchColumn? col,
    int? rank,
    ArchKind? kind,
    List<String>? files,
    String? law,
  }) =>
      ArchNode(
        id: id,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        col: col ?? this.col,
        rank: rank ?? this.rank,
        kind: kind ?? this.kind,
        files: files ?? this.files,
        law: law ?? this.law,
      );
}

/// A directed relationship: [from] reads/yields/folds into [to]. The canvas
/// draws it as an edge; the inspector lists a node's inbound + outbound edges.
class ArchEdge {
  final String from;
  final String to;
  final String label;
  const ArchEdge(this.from, this.to, {this.label = ''});
}

/// The whole architecture, immutable. Built once; the canvas lets a node's
/// *pixel* position be dragged, but the canonical column/rank lives here.
class ArchitectureGraph {
  final List<ArchNode> nodes;
  final List<ArchEdge> edges;

  const ArchitectureGraph(this.nodes, this.edges);

  Map<String, ArchNode> get _byId {
    final m = <String, ArchNode>{};
    for (final n in nodes) {
      m[n.id] = n;
    }
    return m;
  }

  ArchNode? node(String id) => _byId[id];

  /// Returns a new graph with [replaced] swapped in for the node of the same id.
  /// The original is untouched — callers (the property editor) treat the graph
  /// as immutable value and push the new copy up through [GraphScope].
  ArchitectureGraph withNode(ArchNode replaced) {
    return ArchitectureGraph(
      [for (final n in nodes) n.id == replaced.id ? replaced : n],
      edges,
    );
  }

  Map<ArchColumn, List<ArchNode>> get nodesByColumn {
    final out = <ArchColumn, List<ArchNode>>{};
    for (final c in ArchColumn.values) {
      out[c] = nodes.where((n) => n.col == c).toList()
        ..sort((a, b) => a.rank.compareTo(b.rank));
    }
    return out;
  }
}
