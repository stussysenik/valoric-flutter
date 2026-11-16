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

import '../../realtime/presence.dart';
import '../app_theme.dart';
import 'architecture_graph.dart';
import 'graph_scope.dart';

/// Pixel geometry of one node. Kept const; the canvas derives hit-rects from it.
const double kNodeW = 156;
const double kNodeH = 56;
const double kColGap = 64;
const double kRowGap = 28;
const double kColHeaderH = 40;
const double kPadX = 48;
const double kPadTop = 64;
const double kPadBottom = 48;

// Infinite-canvas diagramming aids. The grid is a world-space dot field that
// pans/zooms with the surface; the rulers are screen-fixed graduated strips
// along the top + left edges showing world coordinates. Together they turn the
// node graph from a doodle into a real design surface (Figma/Origami feel).
const double kGridSpacing = 40.0;
const double kRulerThickness = 24.0;
const double kRulerLabelEvery = 5; // label a tick every N grid lines (200px)

/// Pan/zoom + selection state for the canvas. Held by the parent so the
/// inspector can read the selection; the offsets are per-node drag deltas.
class GraphViewState {
  final double scale;
  final Offset pan;
  final String? selectedId;
  final Map<String, Offset> nodeOffsets;
  final bool showGrid;
  final bool showRulers;

  const GraphViewState({
    this.scale = 1.0,
    this.pan = Offset.zero,
    this.selectedId,
    this.nodeOffsets = const {},
    this.showGrid = true,
    this.showRulers = true,
  });

  GraphViewState copyWith({
    double? scale,
    Offset? pan,
    String? selectedId,
    bool clearSelection = false,
    Map<String, Offset>? nodeOffsets,
    bool? showGrid,
    bool? showRulers,
  }) => GraphViewState(
    scale: scale ?? this.scale,
    pan: pan ?? this.pan,
    selectedId: clearSelection ? null : (selectedId ?? this.selectedId),
    nodeOffsets: nodeOffsets ?? this.nodeOffsets,
    showGrid: showGrid ?? this.showGrid,
    showRulers: showRulers ?? this.showRulers,
  );
}

class GraphCanvas extends StatefulWidget {
  final ValueChanged<String?> onSelectNode;

  /// Drives the canvas highlight from outside (e.g. a file-tree tap). When it
  /// changes the canvas adopts it, so the three projections stay in lockstep.
  final String? selectedId;

  /// Live roster of remote collaborators. When supplied the canvas paints each
  /// collaborator's cursor + the node they have selected — the multiplayer
  /// "ghosting" overlay. World-space, so it tracks pan/zoom with the surface.
  final Map<String, Presence>? presences;

  const GraphCanvas({
    super.key,
    required this.onSelectNode,
    this.selectedId,
    this.presences,
  });

  @override
  State<GraphCanvas> createState() => _GraphCanvasState();
}

class _GraphCanvasState extends State<GraphCanvas> {
  // Read through [GraphScope] so an edit in the property inspector rebinds the
  // graph and the canvas repaints from the new model (and subscribes to edits).
  ArchitectureGraph get _graph => GraphScope.of(context);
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
    _dragStartNode = hit == null
        ? Offset.zero
        : _view.nodeOffsets[hit.id] ?? Offset.zero;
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
    // The Stack is outermost and the GestureDetector wraps *only* the canvas.
    // The controls are a sibling overlay on top — never a child of the scale
    // recognizer — so their taps never compete with canvas pan/zoom in the
    // gesture arena (a child InkWell's tap would otherwise lose to the parent
    // scale recognizer and the toggles would be dead).
    return Stack(
      children: [
        GestureDetector(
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
                  presences: widget.presences ?? const {},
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
        ),
        _CanvasControls(
          view: _view,
          onToggleGrid: () =>
              setState(() => _view = _view.copyWith(showGrid: !_view.showGrid)),
          onToggleRulers: () => setState(
            () => _view = _view.copyWith(showRulers: !_view.showRulers),
          ),
        ),
      ],
    );
  }
}

/// The floating chrome toggle for the diagramming aids — bottom-right, out of
/// the way of the graph. Opt-in: the grid + rulers default on, these let a user
/// who wants a clean look switch them off.
class _CanvasControls extends StatelessWidget {
  final GraphViewState view;
  final VoidCallback onToggleGrid;
  final VoidCallback onToggleRulers;

  const _CanvasControls({
    required this.view,
    required this.onToggleGrid,
    required this.onToggleRulers,
  });

  @override
  Widget build(BuildContext context) {
    final border = BuilderTheme.borderOf(context);
    final raised = BuilderTheme.panelRaisedOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;

    return Positioned(
      right: 12,
      bottom: 12,
      child: Container(
        decoration: BoxDecoration(
          color: raised,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _IconToggle(
              icon: Icons.grid_on_outlined,
              tooltip: 'Toggle grid',
              active: view.showGrid,
              color: view.showGrid ? accent : fgMuted,
              onTap: onToggleGrid,
            ),
            _IconToggle(
              icon: Icons.straighten_outlined,
              tooltip: 'Toggle rulers',
              active: view.showRulers,
              color: view.showRulers ? accent : fgMuted,
              onTap: onToggleRulers,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconToggle extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _IconToggle({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: color),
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
  final Map<String, Presence> presences;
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
    required this.presences,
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
    canvas.translate(
      -size.width / 2 + view.pan.dx,
      -size.height / 2 + view.pan.dy,
    );

    if (view.showGrid) _paintGrid(canvas, size);
    _paintColumns(canvas);
    _paintEdges(canvas);
    for (final n in graph.nodes) {
      _paintNode(canvas, n);
    }

    // Presence overlay — world-space, so it tracks pan/zoom with the surface.
    // Selection highlights first (on top of node bodies), then the cursors.
    _paintSelectionHighlights(canvas);
    _paintGhostCursors(canvas);

    canvas.restore();

    // Rulers are screen-space — painted after restore so they stay fixed to the
    // viewport edges while the world pans/zooms beneath them.
    if (view.showRulers) _paintRulers(canvas, size);
  }

  // World-space dot grid. Drawn inside the pan/zoom transform so the dots travel
  // with the surface; spacing is constant world units, so zoom changes density.
  void _paintGrid(Canvas canvas, Size size) {
    final paint = Paint()..color = fgFaint.withValues(alpha: 0.12);
    // The visible world rect, inverse-transformed from the viewport.
    final halfW = (size.width / 2) / view.scale;
    final halfH = (size.height / 2) / view.scale;
    final cx = size.width / 2 - view.pan.dx;
    final cy = size.height / 2 - view.pan.dy;
    final left = cx - halfW;
    final right = cx + halfW;
    final top = cy - halfH;
    final bottom = cy + halfH;
    final startX = (left / kGridSpacing).floor() * kGridSpacing;
    final startY = (top / kGridSpacing).floor() * kGridSpacing;
    for (var x = startX; x <= right; x += kGridSpacing) {
      for (var y = startY; y <= bottom; y += kGridSpacing) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  // Screen-space rulers along the top and left edges, graduated in world units.
  // We iterate grid-line *indices*, project each to a screen position with the
  // inverse world transform, and draw the tick there — so it's O(visible lines),
  // not O(pixels), and the numbers always match the grid the user is looking at.
  //
  // World→screen: sx = (wx - size.width/2 + pan.dx) * scale + size.width/2
  // (the inverse of the painter's world transform). Top ruler varies wx; left
  // ruler varies wy. The ruler strips occupy [0, kRulerThickness).
  void _paintRulers(Canvas canvas, Size size) {
    final bg = bgDeep.withValues(alpha: 0.92);
    final tick = fgFaint.withValues(alpha: 0.5);
    final labelStyle = TextStyle(color: fgMuted, fontSize: 9);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, kRulerThickness),
      Paint()..color = bg,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, kRulerThickness, size.height),
      Paint()..color = bg,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, kRulerThickness, kRulerThickness),
      Paint()..color = bg,
    );

    final s = view.scale;
    final originX = size.width / 2 - view.pan.dx;
    final originY = size.height / 2 - view.pan.dy;

    // Visible world bounds (inverse of the transform at the strip edges).
    final worldLeft = originX - (size.width / 2) / s;
    final worldTop = originY - (size.height / 2) / s;

    // Top ruler — one tick per vertical grid line that falls in the viewport.
    for (var idx = (worldLeft / kGridSpacing).floor(); ; idx++) {
      final wx = idx * kGridSpacing;
      final sx = (wx - originX) * s + size.width / 2;
      if (sx < kRulerThickness) continue;
      if (sx >= size.width) break;
      final major = idx % kRulerLabelEvery == 0;
      canvas.drawLine(
        Offset(sx, major ? 4.0 : 9.0),
        Offset(sx, kRulerThickness),
        Paint()
          ..color = tick
          ..strokeWidth = 0.5,
      );
      if (major) {
        _paintLabel(canvas, '${(wx).round()}', Offset(sx + 2, 2), labelStyle);
      }
    }

    // Left ruler — one tick per horizontal grid line that falls in the viewport.
    for (var idx = (worldTop / kGridSpacing).floor(); ; idx++) {
      final wy = idx * kGridSpacing;
      final sy = (wy - originY) * s + size.height / 2;
      if (sy < kRulerThickness) continue;
      if (sy >= size.height) break;
      final major = idx % kRulerLabelEvery == 0;
      canvas.drawLine(
        Offset(major ? 4.0 : 9.0, sy),
        Offset(kRulerThickness, sy),
        Paint()
          ..color = tick
          ..strokeWidth = 0.5,
      );
      if (major) {
        // Rotate the label to read up the left edge.
        canvas.save();
        canvas.translate(2, sy - 2);
        canvas.rotate(-1.5707963);
        _paintLabel(canvas, '${(wy).round()}', Offset.zero, labelStyle);
        canvas.restore();
      }
    }
  }

  void _paintLabel(Canvas canvas, String text, Offset at, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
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
      old.view.nodeOffsets != view.nodeOffsets ||
      old.view.showGrid != view.showGrid ||
      old.view.showRulers != view.showRulers ||
      !identical(old.presences, presences);

  // --- Presence overlay -------------------------------------------------
  // Each remote collaborator is rendered as a coloured ring around the node
  // they have selected (their "look at") plus a labelled cursor at their
  // world-space pointer. Both are drawn inside the world transform, so they pan
  // + zoom with the graph and land exactly where the collaborator sees them.

  void _paintSelectionHighlights(Canvas canvas) {
    if (presences.isEmpty) return;
    for (final p in presences.values) {
      final nodeId = p.selectedNodeId;
      if (nodeId == null) continue;
      final node = graph.node(nodeId);
      if (node == null) continue;
      final rect = nodeRect(node);
      final col = p.color;
      // A soft outer glow + a crisp ring in the collaborator's colour.
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(5), const Radius.circular(10)),
        Paint()
          ..color = col.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(4), const Radius.circular(9)),
        Paint()
          ..color = col.withValues(alpha: 0.85)
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke,
      );
    }
  }

  void _paintGhostCursors(Canvas canvas) {
    if (presences.isEmpty) return;
    for (final p in presences.values) {
      final c = p.cursor;
      if (c == null) continue;
      final col = p.color;
      // Pointer nub — a small filled triangle, tip at the world point.
      const s = 9.0;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx - s, c.dy - s)
        ..lineTo(c.dx - s * 0.4, c.dy - s)
        ..close();
      canvas.drawPath(path, Paint()..color = col);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..strokeWidth = 1.0
          ..style = PaintingStyle.stroke,
      );

      // Label pill just under the cursor.
      final label = p.name;
      final style = TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      );
      final tp = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final padX = 6.0;
      final pillH = 16.0;
      final pillW = tp.width + padX * 2;
      final pillTop = c.dy + s + 2;
      final pillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(c.dx, pillTop, pillW, pillH),
        Radius.circular(pillH / 2),
      );
      canvas.drawRRect(pillRect, Paint()..color = col);
      tp.paint(canvas, Offset(c.dx + padX, pillTop + 2));
    }
  }
}
