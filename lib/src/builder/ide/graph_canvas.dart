// The centerpiece: the Valoric architecture as an interactive node graph.
// Three columns (KERNEL / GUI / PATTERNS) with draggable, tappable nodes and
// directed edges. Pan and zoom via a transform the whole canvas shares; a node
// drag edits only that node's pixel offset (its canonical column/rank lives in
// the immutable graph). Tapping a node selects it — the parent wires that to
// the properties inspector and the file tree highlight.
//
// Rendering is a CustomPaint over a GestureDetector stack: paint is pure
// (graph + view state → pixels); hit-testing resolves a tap to a node by the
// same rect math the painter uses, so what you see is exactly what you hit.

import 'package:flutter/material.dart';

import '../app_theme.dart';
import 'architecture_graph.dart';
import 'valoric_graph.dart';

/// Pixel geometry of one node. Kept const; the canvas derives hit-rects from it.
const double kNodeW = 156;
const double kNodeH = 56;
const double kColGap = 64;
const double kRowGap = 28;
const double kColHeaderH = 40;
const double kPadX = 48;
const double kPadTop = 64;
const double kPadBottom = 48;

/// Pan/zoom + selection state for the canvas. Held by the parent so the
/// inspector can read the selection; the offsets are per-node drag deltas.
class GraphViewState {
  final double scale;
  final Offset pan;
  final String? selectedId;
  final Map<String, Offset> nodeOffsets;

  const GraphViewState({
    this.scale = 1.0,
    this.pan = Offset.zero,
    this.selectedId,
    this.nodeOffsets = const {},
  });

  GraphViewState copyWith({
    double? scale,
    Offset? pan,
    String? selectedId,
    bool clearSelection = false,
    Map<String, Offset>? nodeOffsets,
  }) =>
      GraphViewState(
        scale: scale ?? this.scale,
        pan: pan ?? this.pan,
        selectedId: clearSelection ? null : (selectedId ?? this.selectedId),
        nodeOffsets: nodeOffsets ?? this.nodeOffsets,
      );
}

class GraphCanvas extends StatefulWidget {
  final ValueChanged<String?> onSelectNode;

  /// Drives the canvas highlight from outside (e.g. a file-tree tap). When it
  /// changes the canvas adopts it, so the three projections stay in lockstep.
  final String? selectedId;

  const GraphCanvas({
    super.key,
    required this.onSelectNode,
    this.selectedId,
  });

  @override
  State<GraphCanvas> createState() => _GraphCanvasState();
}

class _GraphCanvasState extends State<GraphCanvas> {
  final _graph = valoricGraph;
  GraphViewState _view = const GraphViewState();

  // The parent owns selection; when it changes from outside (file tree, etc.)
  // adopt it so the canvas highlight matches the other two surfaces.
  @override
  void didUpdateWidget(GraphCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedId != null && widget.selectedId != _view.selectedId) {
      setState(() => _view = _view.copyWith(selectedId: widget.selectedId));
    }
  }

  // Drag bookkeeping.
  String? _dragId;
  Offset _dragStartLocal = Offset.zero;
  Offset _dragStartNode = Offset.zero;

  // The base (un-offset) center position of a node from its column + rank.
  Offset _basePos(ArchNode n) {
    final colX = kPadX + _colIndex(n.col).toDouble() * (kNodeW + kColGap);
    final rowY = kPadTop + kColHeaderH + n.rank * (kNodeH + kRowGap);
    return Offset(colX + kNodeW / 2, rowY + kNodeH / 2);
  }

  int _colIndex(ArchColumn c) => ArchColumn.values.indexOf(c);

  Offset _nodeCenter(ArchNode n) =>
      _basePos(n) + (_view.nodeOffsets[n.id] ?? Offset.zero);

  Rect _nodeRect(ArchNode n) {
    final c = _nodeCenter(n);
    return Rect.fromCenter(center: c, width: kNodeW, height: kNodeH);
  }

  ArchNode? _hitNode(Offset local) {
    // Walk in reverse paint order (later columns paint on top) so the topmost
    // node wins a tie.
    for (final n in _graph.nodes.reversed) {
      if (_nodeRect(n).contains(local)) return n;
    }
    return null;
  }

  Offset _toLocal(Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return global;
    return box.globalToLocal(global);
  }

  void _onScaleStart(ScaleStartDetails d) {
    final local = _toLocal(d.localFocalPoint);
    final hit = _hitNode(local);
    _dragId = hit?.id;
    _dragStartLocal = local;
    _dragStartNode = hit == null ? Offset.zero : _view.nodeOffsets[hit.id] ?? Offset.zero;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (_dragId != null) {
      // A single-finger drag on a node moves just that node.
      final local = _toLocal(d.localFocalPoint);
      final delta = local - _dragStartLocal;
      final offsets = Map<String, Offset>.from(_view.nodeOffsets);
      offsets[_dragId!] = _dragStartNode + delta;
      setState(() => _view = _view.copyWith(nodeOffsets: offsets));
      return;
    }
    // Otherwise pan + zoom the whole canvas.
    setState(() {
      _view = _view.copyWith(
        scale: (_view.scale * d.scale).clamp(0.4, 2.0),
        pan: _view.pan + d.focalPointDelta,
      );
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final wasNode = _dragId;
    _dragId = null;
    // A drag that didn't move (a tap) on a node selects it.
    if (wasNode != null) {
      final moved = _view.nodeOffsets[wasNode] ?? Offset.zero;
      final tapped = (moved - _dragStartNode).distance < 2.0;
      if (tapped) {
        setState(() => _view = _view.copyWith(selectedId: wasNode));
        widget.onSelectNode(wasNode);
      }
    }
  }

  void _onDoubleTap() {
    // Reset view — the forgiving "I got lost" gesture.
    setState(() => _view = const GraphViewState());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onScaleStart: _onScaleStart,
      onScaleUpdate: _onScaleUpdate,
      onScaleEnd: _onScaleEnd,
      onDoubleTap: _onDoubleTap,
      child: Container(
        color: BuilderTheme.bgDeepOf(context),
        child: ClipRect(
          child: CustomPaint(
            painter: _GraphPainter(
              graph: _graph,
              view: _view,
              nodeCenter: _nodeCenter,
              nodeRect: _nodeRect,
              bgDeep: BuilderTheme.bgDeepOf(context),
              border: BuilderTheme.borderOf(context),
              fg: BuilderTheme.fgOf(context),
              fgMuted: BuilderTheme.fgMutedOf(context),
              fgFaint: BuilderTheme.fgFaintOf(context),
              accent: BuilderTheme.accent,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  final ArchitectureGraph graph;
  final GraphViewState view;
  final Offset Function(ArchNode) nodeCenter;
  final Rect Function(ArchNode) nodeRect;
  final Color bgDeep;
  final Color border;
  final Color fg;
  final Color fgMuted;
  final Color fgFaint;
  final Color accent;

  _GraphPainter({
    required this.graph,
    required this.view,
    required this.nodeCenter,
    required this.nodeRect,
    required this.bgDeep,
    required this.border,
    required this.fg,
    required this.fgMuted,
    required this.fgFaint,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // World transform: pan + zoom about the canvas center, applied to everything.
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(view.scale);
    canvas.translate(-size.width / 2 + view.pan.dx, -size.height / 2 + view.pan.dy);

    _paintColumns(canvas);
    _paintEdges(canvas);
    for (final n in graph.nodes) {
      _paintNode(canvas, n);
    }

    canvas.restore();
  }

  void _paintColumns(Canvas canvas) {
    for (var i = 0; i < ArchColumn.values.length; i++) {
      final col = ArchColumn.values[i];
      final x = kPadX + i * (kNodeW + kColGap);
      final colRect = Rect.fromLTWH(x - 16, kPadTop - 24, kNodeW + 32, 1000);
      canvas.drawRRect(
        RRect.fromRectAndRadius(colRect, const Radius.circular(12)),
        Paint()..color = col.color.withValues(alpha: 0.05),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: col.title,
          style: TextStyle(
            color: col.color.withValues(alpha: 0.8),
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x, kPadTop - 18));
    }
  }

  void _paintEdges(Canvas canvas) {
    final paint = Paint()
      ..color = fgFaint.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final selPaint = Paint()
      ..color = accent.withValues(alpha: 0.7)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (final e in graph.edges) {
      final from = graph.node(e.from);
      final to = graph.node(e.to);
      if (from == null || to == null) continue;
      final a = nodeCenter(from);
      final b = nodeCenter(to);
      final selected = view.selectedId == e.from || view.selectedId == e.to;
      // Exit right edge of `from`, enter left edge of `to` — clean connectors.
      final start = Offset(a.dx + kNodeW / 2, a.dy);
      final end = Offset(b.dx - kNodeW / 2, b.dy);
      final ctrl = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
      canvas.drawPath(path, selected ? selPaint : paint);
      _paintArrowhead(canvas, end, selected ? selPaint : paint);
    }
  }

  void _paintArrowhead(Canvas canvas, Offset tip, Paint paint) {
    const s = 5.0;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - s, tip.dy - s / 2)
      ..lineTo(tip.dx - s, tip.dy + s / 2)
      ..close();
    canvas.drawPath(path, paint..style = PaintingStyle.fill);
  }

  void _paintNode(Canvas canvas, ArchNode n) {
    final rect = nodeRect(n);
    final selected = view.selectedId == n.id;
    final col = n.col.color;

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    // Shadow as a soft blurred dark rounded rect behind the card.
    canvas.drawRRect(
      rrect.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(rrect, Paint()..color = bgDeep);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = selected ? col : border
        ..strokeWidth = selected ? 2.0 : 1.0
        ..style = PaintingStyle.stroke,
    );
    // Left accent bar = column color, the quick column read.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(rect.left, rect.top, 3, rect.height),
        topLeft: const Radius.circular(8),
        bottomLeft: const Radius.circular(8),
      ),
      Paint()..color = col,
    );

    final textLeft = rect.left + 12;
    final titleStyle = TextStyle(
      color: selected ? col : fg,
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
    );
    final subStyle = TextStyle(color: fgMuted, fontSize: 10.5);
    final tpTitle = TextPainter(
      text: TextSpan(text: n.title, style: titleStyle),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: kNodeW - 20);
    tpTitle.paint(canvas, Offset(textLeft, rect.top + 12));
    final tpSub = TextPainter(
      text: TextSpan(text: n.subtitle, style: subStyle),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: kNodeW - 20);
    tpSub.paint(canvas, Offset(textLeft, rect.top + 31));
  }

  @override
  bool shouldRepaint(covariant _GraphPainter old) =>
      old.view.scale != view.scale ||
      old.view.pan != view.pan ||
      old.view.selectedId != view.selectedId ||
      old.view.nodeOffsets != view.nodeOffsets;
}
