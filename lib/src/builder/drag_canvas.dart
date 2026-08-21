// The drag-and-drop canvas — the primary build surface.
//
// Drag a component from the palette and it lands in the live app: a valid IR
// node is constructed (correct cells, edges, unique id), appended to the root
// stack, re-evaluated through the real kernel, and rendered with motion. No LLM
// round-trip, no prompt detour — the thing you drag is the thing you get.
//
// The canvas owns the IR it builds (an [App] whose root is always a vertical
// NStack). Empty → a designed empty stage with real copy. Non-empty → the live
// app via [PreviewCanvas]. Every drop is a new immutable [App]; the kernel folds
// over it; the screen is a pure projection of the result.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../eval/eval.dart';
import '../ir/ir.dart';
import 'app_theme.dart';
import 'component_library.dart';
import 'motion.dart';
import 'preview_canvas.dart';

/// The kind of component that can be dragged onto the canvas. Each maps to a
/// concrete [NodeKind] the kernel understands.
enum DragKind { text, button, image, input, stack, grid }

/// A node ready to drop: the typed [NodeKind] plus any cells/edges it needs to
/// be valid IR (gate 1: every cell states exactly one origin).
class _DropSpec {
  final NodeKind kind;
  final List<Cell> cells;
  final List<EdgeData> edges;
  const _DropSpec(this.kind, this.cells, this.edges);
}

class DragCanvas extends StatefulWidget {
  final bool isDark;
  const DragCanvas({super.key, this.isDark = false});

  @override
  State<DragCanvas> createState() => _DragCanvasState();
}

class _DragCanvasState extends State<DragCanvas> {
  App? _app;
  Rt? _rt;

  // Monotonic id sources — seeded by what's already in the document so repeated
  // drops never collide.
  int _nodeSeq = 0;
  int _cellSeq = 0;

  (int, int) _countNodes(App? app) {
    if (app == null) return (0, 0);
    var nodes = 0;
    final cells = app.cells.length;
    void walk(NodeKind k) {
      nodes++;
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }
    walk(app.root.k);
    return (nodes, cells);
  }

  void _onDrop(DragKind kind) {
    final counts = _countNodes(_app);
    _nodeSeq = counts.$1;
    _cellSeq = counts.$2;
    final spec = _specFor(kind);
    final nodeId = 'n${_nodeSeq++}';

    // The dropped node becomes a child of the root stack. Build a fresh,
    // immutable App — never mutate the previous one.
    final base = _app ??
        const App(0, [], [], Node('root', NStack(Dir.dv, SpaceRank.between, [])));
    final rootStack = base.root.k as NStack;

    final kids = [...rootStack.kids, ChildEntry(nodeId, '', spec.kind)];
    final positioned = _withPositions(kids);

    final newApp = App(
      0,
      [...base.cells, ...spec.cells],
      [...base.edges, ...spec.edges],
      Node('root', NStack(rootStack.dir, rootStack.gap, positioned),
          style: base.root.style, role: base.root.role),
    );

    final rt = Eval.init(newApp);
    setState(() {
      _app = newApp;
      _rt = rt;
    });
  }

  // Assign valid ascending positions to children via the kernel's own spread,
  // rebuilding each entry with its new pos. Position is the only field that
  // changes on reorder, so the rest pass through unchanged.
  List<ChildEntry> _withPositions(List<ChildEntry> kids) {
    final pos = Ir.spread(kids.length);
    return [
      for (var i = 0; i < kids.length; i++)
        ChildEntry(kids[i].id, pos[i], kids[i].k,
            style: kids[i].style, role: kids[i].role, x: kids[i].x, y: kids[i].y)
    ];
  }

  _DropSpec _specFor(DragKind kind) {
    switch (kind) {
      case DragKind.text:
        return _DropSpec(const NText('Your text here'), [], []);
      case DragKind.button:
        final cellId = 'c${_cellSeq++}';
        return _DropSpec(
          NButton('Button', AIncr(cellId)),
          [Cell(cellId, const TInt(), init: const VInt(0))],
          [],
        );
      case DragKind.image:
        return _DropSpec(const NImg('', 'Image'), [], []);
      case DragKind.input:
        final cellId = 'c${_cellSeq++}';
        return _DropSpec(
          NInput(cellId, 'Type here'),
          [Cell(cellId, const TStr(), init: const VStr(''))],
          [],
        );
      case DragKind.stack:
        return _DropSpec(const NStack(Dir.dh, SpaceRank.inline, []), [], []);
      case DragKind.grid:
        return _DropSpec(const NGrid(Cols.c2, SpaceRank.inline, []), [], []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final built = _app;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Palette(),
        const VerticalDivider(width: 1),
        Expanded(
          child: DragTarget<DragKind>(
            onWillAcceptWithDetails: (_) => true,
            onAcceptWithDetails: (d) => _onDrop(d.data),
            builder: (context, candidate, rejected) {
              final hovering = candidate.isNotEmpty;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: BuilderTheme.panelBgOf(context),
                  border: hovering
                      ? Border.all(color: BuilderTheme.accent, width: 1.5)
                      : null,
                ),
                child: built == null
                    ? const _EmptyStage()
                    : PreviewCanvas(
                        device: DeviceFrame.desktop,
                        status: GenerationStatus.ready,
                        parsed: PApp(built),
                        rt: _rt,
                        onStepped: (event, result) {
                          if (result case SOk(rt: final next)) {
                            setState(() => _rt = next);
                          }
                        },
                        brightness:
                            widget.isDark ? Brightness.dark : Brightness.light,
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The component palette — a column of draggable tiles. Each tile is a drag
/// source for one [DragKind]; dragging one onto the canvas drops it.
class _Palette extends StatelessWidget {
  const _Palette();

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final raised = BuilderTheme.panelRaisedOf(context);

    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: border))),
            child: Row(
              children: [
                Icon(Icons.widgets_outlined, size: 14, color: fgMuted),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('Components',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: fgMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: [
                for (final entry in componentLibrary)
                  _tileFor(context, entry, fg, raised, border),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tileFor(BuildContext context, ComponentEntry entry, Color fg,
      Color raised, Color border) {
    final kind = _kindFor(entry.label);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Draggable<DragKind>(
        data: kind,
        feedback: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: raised,
              borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
              border: Border.all(color: BuilderTheme.accent),
            ),
            child: Text(entry.label,
                style: TextStyle(color: fg, fontSize: 12)),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Icon(entry.icon, size: 15, color: fg),
              const SizedBox(width: 8),
              Flexible(
                child: Text(entry.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  DragKind _kindFor(String label) => switch (label) {
        'Text' => DragKind.text,
        'Button' => DragKind.button,
        'Image' => DragKind.image,
        'Input' => DragKind.input,
        'Stack' => DragKind.stack,
        'Grid' => DragKind.grid,
        _ => DragKind.text,
      };
}

/// Honest empty stage — real copy, not a fake success. The gesture hint names
/// the action the user actually takes.
class _EmptyStage extends StatelessWidget {
  const _EmptyStage();

  @override
  Widget build(BuildContext context) {
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Entrance(
            child: Icon(Icons.auto_awesome_outlined,
                size: 40, color: fgFaint.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 14),
          Entrance(
            delay: const Duration(milliseconds: 80),
            child: Text('Build by dragging',
                style: TextStyle(
                    color: fgMuted, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 6),
          Entrance(
            delay: const Duration(milliseconds: 160),
            child: Text('Drag a component from the left into this canvas.',
                style: TextStyle(
                    color: fgFaint.withValues(alpha: 0.7), fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
