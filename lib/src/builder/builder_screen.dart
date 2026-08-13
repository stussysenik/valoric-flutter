// The builder — the product surface. A v0-style prompt-and-preview: a prompt
// rail on the left, the live generated app in the center, the IR inspector on
// the right. State is minimal and owned here: the prompt, the last generated
// document, and the generation status. The generator seam is injected so this
// screen never knows or cares whether a document came from the mock or Cerebras.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../ai/cerebras_generator.dart';
import '../ai/generator.dart';
import '../ai/mock_generator.dart';
import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import '../design/design_system.dart';
import 'app_theme.dart';
import 'preview_canvas.dart';
import 'time_travel_toolbar.dart';
import 'ide/command_palette.dart';
import 'ide/architecture_graph.dart';
import 'ide/file_tree.dart';
import 'ide/graph_canvas.dart';
import 'ide/graph_scope.dart';
import 'ide/ide_panels.dart';
import 'ide/properties_panel.dart';
import 'ide/valoric_graph.dart';

class BuilderScreen extends StatefulWidget {
  final Generator generator;
  const BuilderScreen({super.key, required this.generator});

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  final _promptController = TextEditingController();
  GenerationStatus _status = GenerationStatus.idle;
  String? _rawJson;
  PApp? _parsed;
  String? _refusalText;
  final List<String> _history = [];
  DeviceFrame _device = DeviceFrame.desktop;

  // Data-first ledger: every generate/press/edit/teleport is an immutable step.
  // History never truncates — acting from a past step branches a new timeline,
  // so the full interaction dataset is always reachable (infinite history by
  // default). The canvas renders [_rtHistory.current].
  RtHistory? _rtHistory;

  // Light theme is the default surface; the toggle flips to dark.
  bool _isDark = false;

  // --- IDE surface state -----------------------------------------------------
  // Selection is owned here and projected to all three surfaces (graph canvas,
  // file tree, properties inspector) so they cannot drift.
  String? _selectedNodeId;

  // The architecture graph is owned here too, so the property inspector can edit
  // it. It starts as the canonical const and is rebound immutably on edit — see
  // [GraphScope]. Every projection reads through the scope, so edits repaint all.
  late ArchitectureGraph _graph = valoricGraph;
  BottomTab _bottomTab = BottomTab.console;
  final List<String> _consoleLog = [];

  // The center is split into two projections of the same kernel: the live
  // generated app (Preview, the default — what the user came here to see) and
  // the architecture node graph (Graph) — the new IDE map. A tab strip switches.
  bool _showGraph = false;

  // Content mode: the preview renders text nodes as inline-editable fields so
  // the user can rewrite the generated app's wording without touching layout.
  // Edits live in [_contentOverrides] (nodeId → text); the IR kernel is never
  // mutated. Toggling it off restores the original wording.
  bool _contentEditEnabled = false;
  final Map<String, String> _contentOverrides = {};

  // The active design philosophy for the whole IDE surface. Provided to the tree
  // through DesignModeScope so the chrome + wizard restyle live on toggle.
  DesignMode _designMode = DesignMode.carbon;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _status = GenerationStatus.generating;
      _refusalText = null;
      _consoleLog.add('› $text');
    });
    if (_history.isEmpty || _history.first != text) {
      _history.insert(0, text);
    }

    try {
      final generated = await widget.generator.generate(Prompt(text));
      final parsed = parseApp(generated.json);
      if (!mounted) return;
      switch (parsed) {
        case PApp(app: final app):
          final initialRt = Eval.init(app);
          setState(() {
            _status = GenerationStatus.ready;
            _rawJson = generated.json;
            _parsed = PApp(app);
            _refusalText = null;
            _rtHistory = RtHistory.initial(initialRt).push(
              'Generated: ${text.length > 40 ? '${text.substring(0, 40)}…' : text}',
              initialRt,
              event: DevGenerated(text),
            );
            _consoleLog.add('✓ parsed — ${_routerViews.length} routes');
          });
        case PRefusal(refusal: final r):
          setState(() {
            _status = GenerationStatus.refused;
            _rawJson = generated.json;
            _parsed = null;
            _refusalText = 'Gate ${r.gate} at "${r.path}": ${r.msg}';
            _consoleLog.add('✗ gate ${r.gate} refused at "${r.path}"');
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = GenerationStatus.error;
        _refusalText = e.toString();
        _consoleLog.add('error: $e');
      });
    }
  }

  /// An example prompt was tapped in the empty state: drop it into the console and
  /// run it, exactly as if the user had typed it and hit Generate.
  void _tryExample(String prompt) {
    _promptController.text = prompt;
    _promptController.selection = TextSelection.collapsed(offset: prompt.length);
    _generate();
  }

  // --- Data-first ledger + outcome-based navigation -------------------------

  /// A one-line human cause for a ledger step — what the timeline renders next
  /// to each tick. Pulls the meaningful payload out of each [DevEvent] case.
  String _labelFor(DevEvent event) => switch (event) {
        DevGenerated(prompt: final p) =>
          'Generated: ${p.length > 40 ? '${p.substring(0, 40)}…' : p}',
        DevPressed(label: final l) => 'Tap "$l"',
        DevEdited(nodeId: final id, text: final t) =>
          '$id ← "${t.length > 24 ? '${t.substring(0, 24)}…' : t}"',
        DevTeleported(viewId: final v) => 'Teleport → $v',
        DevInitial() => 'Initial State',
      };

  /// Every interaction the live app reports back funnels through here: append an
  /// immutable step to the ledger (branching a new timeline when applied from a
  /// past point) and repaint from the resulting runtime. This is the single
  /// funnel that keeps the timeline, the canvas, and the truth in lockstep.
  void _record(DevEvent event, Stepped result) {
    final h = _rtHistory;
    if (h == null) return;
    switch (result) {
      case SOk(rt: final next):
        setState(() => _rtHistory = h.push(_labelFor(event), next, event: event));
      case SRefusal():
        // A gate refused the action — the runtime is unchanged, so there is no
        // new state to record. The refusal surface already reports why.
        break;
    }
  }

  /// Jump straight to [viewId] without replaying the clicks that would reach it:
  /// rewrite the router's `at` cell to the target screen. The new runtime is
  /// recorded as a `DevTeleported` step so the ledger stays a faithful log.
  void _teleport(String viewId) {
    final h = _rtHistory;
    final at = (h != null) ? _routerAtCell(viewId) : null;
    if (h == null || at == null) return;
    final stepped = Eval.pulse(h.current, [Write(at, VStr(viewId))]);
    _record(DevTeleported(viewId), stepped);
  }

  /// Rewire the canvas to the historical runtime at [index] — outcome-based
  /// time travel. The timeline scrubber drives this; the canvas then renders
  /// exactly the state that existed at that step.
  void _jumpHistory(int index) {
    final h = _rtHistory;
    if (h == null) return;
    setState(() => _rtHistory = h.jumpTo(index));
  }

  /// The ordered route names across every router in the document — what the
  /// teleport strip offers. Derived from the parsed tree, so it only ever lists
  /// screens that actually exist. Sorted by each child's `pos` for stable order.
  List<String> get _routerViews {
    final app = _parsed?.app;
    if (app == null) return const [];
    final views = <String>[];
    void walk(NodeKind k) {
      switch (k) {
        case NScreen(kids: final kids):
          final sorted = [...kids]..sort((a, b) => a.pos.compareTo(b.pos));
          for (final c in sorted) {
            views.add(c.id);
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg():
          break;
      }
    }

    walk(app.root.k);
    return views;
  }

  /// Human labels for the teleport strip: the first text node inside each route's
  /// root, falling back to the route id. Lets the strip read "Dashboard" instead
  /// of "screen-1".
  Map<String, String> get _viewLabels {
    final app = _parsed?.app;
    if (app == null) return const {};
    final labels = <String, String>{};
    void walk(NodeKind k) {
      switch (k) {
        case NScreen(kids: final kids):
          final sorted = [...kids]..sort((a, b) => a.pos.compareTo(b.pos));
          for (final c in sorted) {
            labels[c.id] = Ir.firstText(c.k) ?? c.id;
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg():
          break;
      }
    }

    walk(app.root.k);
    return labels;
  }

  /// The route name currently shown, read straight from the live router cell —
  /// the source of truth for which teleport chip is active.
  String? get _currentView {
    final h = _rtHistory;
    final app = _parsed?.app;
    if (h == null || app == null) return null;
    String? found;
    void walk(NodeKind k) {
      if (found != null) return;
      switch (k) {
        case NScreen(at: final at, kids: final kids):
          final here = h.current.cells[at];
          if (here is VStr &&
              kids.any((c) => c.id == here.value)) {
            found = here.value;
            return;
          }
          for (final c in kids) {
            walk(c.k);
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg():
          break;
      }
    }

    walk(app.root.k);
    return found;
  }

  // --- Command palette: pull out what you need ------------------------------

  /// Opens the palette, the single search-and-jump surface over every node, file,
  /// route, and ledger step. Bound to Ctrl/Cmd+K and the top-bar glyph.
  void _openPalette() {
    final targets = buildTargets(
      graph: _graph,
      parsed: _parsed,
      rt: _rtHistory?.current,
      history: _rtHistory,
      onSelectNode: (id) => setState(() => _selectedNodeId = id),
      onTeleport: _teleport,
      onJumpHistory: _jumpHistory,
    );
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => CommandPalette(targets: targets),
    );
  }

  /// The `at` cell id of the router that owns [viewId] — the cell `_teleport`
  /// rewrites to jump to that screen.
  String? _routerAtCell(String viewId) {
    final app = _parsed?.app;
    if (app == null) return null;
    String? found;
    void walk(NodeKind k) {
      if (found != null) return;
      switch (k) {
        case NScreen(at: final at, kids: final kids):
          if (kids.any((c) => c.id == viewId)) {
            found = at;
            return;
          }
          for (final c in kids) {
            walk(c.k);
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg():
          break;
      }
    }

    walk(app.root.k);
    return found;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _isDark ? BuilderTheme.dark : BuilderTheme.light,
      child: DesignModeScope(
        mode: _designMode,
        brightness:
            _isDark ? Brightness.dark : Brightness.light,
        onModeChanged: (m) => setState(() => _designMode = m),
        child: Shortcuts(
        shortcuts: <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.keyK, meta: true): const _OpenPaletteIntent(),
          SingleActivator(LogicalKeyboardKey.keyK, control: true): const _OpenPaletteIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _OpenPaletteIntent: CallbackAction<_OpenPaletteIntent>(
              onInvoke: (_) {
                _openPalette();
                return null;
              },
            ),
          },
          child: Focus(
            autofocus: true,
            child: GraphScope(
              graph: _graph,
              onChange: (g) => setState(() => _graph = g),
              child: Scaffold(
              body: Column(
          children: [
            TimeTravelTopBar(
              status: _status,
              isDark: _isDark,
              designMode: _designMode,
              onDesignModeChanged: (m) => setState(() => _designMode = m),
              onToggleTheme: () => setState(() => _isDark = !_isDark),
              device: _device,
              onDeviceChanged: (d) => setState(() => _device = d),
              onCopyJson: _rawJson == null
                  ? null
                  : () => Clipboard.setData(ClipboardData(text: _rawJson!)),
              history: _rtHistory,
              onJumpHistory: _jumpHistory,
              views: _routerViews,
              currentView: _currentView,
              onTeleport: _teleport,
              viewLabels: _viewLabels,
              onOpenPalette: _openPalette,
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FileTree(
                    selectedNodeId: _selectedNodeId,
                    onSelectNode: (id) => setState(() => _selectedNodeId = id),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: Column(
                      children: [
                        _CenterTabStrip(
                          showGraph: _showGraph,
                          onToggle: (g) => setState(() => _showGraph = g),
                          contentEdit: _contentEditEnabled,
                          onToggleContentEdit: (v) =>
                              setState(() => _contentEditEnabled = v),
                        ),
                        Expanded(
                          child: _showGraph
                              ? GraphCanvas(
                                  selectedId: _selectedNodeId,
                                  onSelectNode: (id) =>
                                      setState(() => _selectedNodeId = id),
                                )
                              : PreviewCanvas(
                                  device: _device,
                                  status: _status,
                                  parsed: _parsed,
                                  refusalText: _refusalText,
                                  onTry: _tryExample,
                                  rt: _rtHistory?.current,
                                  onStepped: _record,
                                  brightness: _isDark
                                      ? Brightness.dark
                                      : Brightness.light,
                                  contentEditEnabled: _contentEditEnabled,
                                  contentOverrides: _contentOverrides,
                                  onContentTextChanged: (id, text) =>
                                      setState(() => _contentOverrides[id] =
                                          text),
                                ),
                        ),
                        const Divider(height: 1),
                        BottomPanel(
                          tab: _bottomTab,
                          onTabChanged: (t) => setState(() => _bottomTab = t),
                          refusalText: _refusalText,
                          history: _rtHistory,
                          onJumpHistory: _jumpHistory,
                          promptController: _promptController,
                          onGenerate: _generate,
                          consoleLog: _consoleLog,
                          status: _status,
                        ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  PropertiesPanel(selectedNodeId: _selectedNodeId),
                ],
              ),
            ),
            const Divider(height: 1),
            StatusBar(
              selectedNodeId: _selectedNodeId,
              evalCount: _rtHistory?.current.cells.length ?? 0,
            ),
          ],
        ),
      ),
      ),
      ),
      ),
      ),
      ),
    );
  }
}

class _OpenPaletteIntent extends Intent {
  const _OpenPaletteIntent();
}

/// The center's two-way tab strip: the live app (Preview, default) vs. the
/// architecture node graph (Graph). A segmented control so the switch is one tap
/// and the active choice is unmistakable.
class _CenterTabStrip extends StatelessWidget {
  final bool showGraph;
  final ValueChanged<bool> onToggle;
  final bool contentEdit;
  final ValueChanged<bool> onToggleContentEdit;
  const _CenterTabStrip({
    required this.showGraph,
    required this.onToggle,
    required this.contentEdit,
    required this.onToggleContentEdit,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: BuilderTheme.panelBgOf(context),
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          _chip('Preview', Icons.play_circle_outlined, !showGraph, fg, fgMuted, accent,
              border, () => onToggle(false)),
          _chip('Graph', Icons.hub_outlined, showGraph, fg, fgMuted, accent,
              border, () => onToggle(true)),
          // Content mode: edit the generated app's wording in place. Only live
          // in Preview — the graph projection has no text to edit.
          if (!showGraph) ...[
            const SizedBox(width: 8),
            _chip('Content', Icons.text_fields, contentEdit, fg, fgMuted, accent,
                border, () => onToggleContentEdit(!contentEdit)),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, IconData icon, bool active, Color fg,
      Color fgMuted, Color accent, Color border, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                  color: active ? accent.withValues(alpha: 0.5) : border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: active ? accent : fgMuted),
                const SizedBox(width: 5),
                Text(label,
                    style: TextStyle(
                        color: active ? accent : fgMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Resolves the generator from the runtime environment. `VALORIC_GENERATOR=cerebras`
/// uses the live Cerebras client (key from `CEREBRAS_API_KEY`); anything else falls
/// back to the offline mock so the builder always runs with no network. `main.dart`
/// reads the env and passes the key here — this function stays free of I/O so it's
/// trivially testable.
Generator resolveGenerator({String? cerebrasKey, http.Client? client}) {
  if (cerebrasKey != null && cerebrasKey.isNotEmpty) {
    return CerebrasGenerator(apiKey: cerebrasKey, client: client);
  }
  return const MockGenerator();
}
