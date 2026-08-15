// The builder — the product surface. A v0-style prompt-and-preview: a prompt
// rail on the left, the live generated app in the center, the IR inspector on
// the right. State is minimal and owned here: the prompt, the last generated
// document, and the generation status. The generator seam is injected so this
// screen never knows or cares whether a document came from the mock or Cerebras.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../ai/cerebras_generator.dart';
import '../ai/enhanced_mock_generator.dart';
import '../ai/generator.dart';
import '../emit/web_emit.dart';
import '../realtime/presence.dart';
import '../realtime/realtime_bus.dart';
import '../realtime/simulator_transport.dart';
import 'web_preview.dart';
import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'store_screen.dart';
import '../design/design_system.dart';
import 'app_theme.dart';
import 'chat_ai_panel.dart';
import 'nav_sidebar.dart';
import 'preview_canvas.dart';
import 'time_travel_toolbar.dart';
import 'ide/command_palette.dart';
import 'ide/architecture_graph.dart';
import 'ide/graph_canvas.dart';
import 'ide/graph_scope.dart';
import 'ide/ide_panels.dart';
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

  // The center is split into two projections of the same kernel: the live
  // generated app (Preview, the default — what the user came here to see) and
  // the architecture node graph (Graph) — the new IDE map. A tab strip switches.
  // Web preview shows the generated HTML rendered in-app.
  bool _showGraph = false;
  bool _showWeb = false;

  // Visual mode (default) vs Code mode. Visual = the rendered app (Preview/Web).
  // Code = the IR JSON source — editable, re-parsable. A clear, top-level split
  // so the user always knows whether they're looking at the surface or the source.
  bool _codeMode = false;
  final TextEditingController _codeController = TextEditingController();
  String? _codeError;

  // Content mode: the preview renders text nodes as inline-editable fields so
  // the user can rewrite the generated app's wording without touching layout.
  // Edits live in [_contentOverrides] (nodeId → text); the IR kernel is never
  // mutated. Toggling it off restores the original wording.
  bool _contentEditEnabled = false;
  final Map<String, String> _contentOverrides = {};

  // The active design philosophy for the whole IDE surface. Provided to the tree
  // through DesignModeScope so the chrome + wizard restyle live on toggle.
  DesignMode _designMode = DesignMode.carbon;

  // Imported JS/CSS assets — added via the Store. Embedded in the web export
  // and executed in the in-app web preview.
  final List<String> _importedJs = [];
  final List<String> _importedCss = [];

  // --- Multiplayer presence -----------------------------------------------
  // The realtime bus folds a transport's event stream into live presence. The
  // offline [SimulatorTransport] is the default, so the canvas shows roaming
  // ghost collaborators on day one with no backend — swap in a live transport
  // (SSE) for production. The roster feeds the canvas presence overlay.
  late final RealtimeBus _bus;

  // --- Chat conversation + brownfield diffing ---------------------------------
  // Every prompt and response goes into [_messages] so the chat panel can
  // render a full conversation. [_previousApp] is the last successfully
  // parsed IR — the next generation diffs against it for brownfield work.
  final List<ChatMessage> _messages = [];
  App? _previousApp;
  NavDestination _navDestination = NavDestination.generate;

  @override
  void initState() {
    super.initState();
    // Offline default: two ghosts roam the canvas so multiplayer is visible
    // with no backend. The roster is a ValueNotifier the canvas listens to.
    _bus = RealtimeBus(
      transport: SimulatorTransport(ghostCount: 2, seed: 1),
      localUserId: 'local-user',
      localName: 'You',
    );
    _bus.start();
  }

  @override
  void dispose() {
    _promptController.dispose();
    _codeController.dispose();
    _bus.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;

    final userMsg = ChatMessage(
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );
    final generatingMsg = ChatMessage(
      role: 'assistant',
      content: 'Generating…',
      timestamp: DateTime.now(),
      isGenerating: true,
    );
    setState(() {
      _status = GenerationStatus.generating;
      _refusalText = null;
      _messages.add(userMsg);
      _messages.add(generatingMsg);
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
          final diffSummary = _computeDiff(_previousApp, app);
          final nodeCount = _countNodes(app);
          final assistantMsg = ChatMessage(
            role: 'assistant',
            content: 'App generated successfully. '
                '${app.cells.length} cells, $nodeCount nodes.',
            timestamp: DateTime.now(),
            cellCount: app.cells.length,
            nodeCount: nodeCount,
            diffSummary: diffSummary,
          );
          setState(() {
            _status = GenerationStatus.ready;
            _rawJson = generated.json;
            _parsed = PApp(app);
            _previousApp = app;
            _refusalText = null;
            _rtHistory = (_rtHistory ?? RtHistory.initial(initialRt))
                .push(
                  'Generated: ${text.length > 40 ? '${text.substring(0, 40)}…' : text}',
                  initialRt,
                  event: DevGenerated(text),
                );
            _messages[_messages.length - 1] = assistantMsg;
          });
          // Verify visual quality and surface results
          final verifyIssues = WebEmit.verify(app);
          final verifyMsg = ChatMessage(
            role: 'system',
            content: verifyIssues.isEmpty
                ? '✓ Visual quality: passed all gates (contrast, hierarchy)'
                : '⚠ Visual quality: ${verifyIssues.length} issue(s)\n${verifyIssues.join('\n')}',
            timestamp: DateTime.now(),
          );
          setState(() => _messages.add(verifyMsg));
        case PRefusal(refusal: final r):
          final refusalMsg = ChatMessage(
            role: 'assistant',
            content: 'Generation refused by gate ${r.gate}',
            timestamp: DateTime.now(),
            refusalText: '${r.gate} @ "${r.path}": ${r.msg}',
          );
          setState(() {
            _status = GenerationStatus.refused;
            _rawJson = generated.json;
            _parsed = null;
            _refusalText = 'Gate ${r.gate} at "${r.path}": ${r.msg}';
            _messages[_messages.length - 1] = refusalMsg;
          });
      }
    } catch (e) {
      final errorMsg = ChatMessage(
        role: 'system',
        content: 'Error: $e',
        timestamp: DateTime.now(),
      );
      if (!mounted) return;
      setState(() {
        _status = GenerationStatus.error;
        _refusalText = e.toString();
        _messages[_messages.length - 1] = errorMsg;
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

  /// Exports the current app as a self-contained HTML file. The file is
  /// generated by the Web Emit target and copied to the clipboard.
  /// Imported JS/CSS assets from the Store are embedded in the output.
  void _exportHtml() {
    final app = _parsed?.app;
    if (app == null) return;
    final html = WebEmit.render(
      app,
      importedJs: _importedJs,
      importedCss: _importedCss,
    );
    Clipboard.setData(ClipboardData(text: html));
    final assetInfo = _importedJs.isEmpty && _importedCss.isEmpty
        ? ''
        : ' [${_importedJs.length} JS, ${_importedCss.length} CSS assets]';
    final msg = ChatMessage(
      role: 'system',
      content: 'Exported self-contained HTML (${html.length} bytes)$assetInfo — copied to clipboard',
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(msg));
  }

  // --- Brownfield diffing --------------------------------------------------

  /// Computes a human-readable diff summary between the previous and current
  /// app. Returns an empty list when there is no previous app (greenfield).
  List<String> _computeDiff(App? previous, App current) {
    if (previous == null) {
      return ['First generation — greenfield'];
    }
    final diff = <String>[];
    // Cell count delta
    final prevCells = previous.cells.length;
    final currCells = current.cells.length;
    final cellDelta = currCells - prevCells;
    if (cellDelta != 0) {
      diff.add('Cells: $prevCells → $currCells '
          '${cellDelta > 0 ? "+" : ""}$cellDelta');
    } else {
      diff.add('$currCells cells (unchanged)');
    }
    // Edge count delta
    final prevEdges = previous.edges.length;
    final currEdges = current.edges.length;
    final edgeDelta = currEdges - prevEdges;
    if (edgeDelta != 0) {
      diff.add('Edges: $prevEdges → $currEdges '
          '${edgeDelta > 0 ? "+" : ""}$edgeDelta');
    }
    // Node type counts
    final currCounts = _nodeTypeCounts(current);
    final prevCounts = _nodeTypeCounts(previous);
    for (final type in currCounts.keys) {
      final currCount = currCounts[type]!;
      final prevCount = prevCounts[type] ?? 0;
      if (currCount != prevCount) {
        final delta = currCount - prevCount;
        diff.add('$type: $prevCount → $currCount '
            '${delta > 0 ? "+" : ""}$delta');
      }
    }
    for (final type in prevCounts.keys) {
      if (!currCounts.containsKey(type)) {
        diff.add('$type: ${prevCounts[type]} → 0 (removed)');
      }
    }
    return diff.isEmpty ? ['No structural changes'] : diff;
  }

  /// Counts the total nodes (recursively) in an app.
  int _countNodes(App app) {
    var count = 0;
    void walk(NodeKind k) {
      count++;
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg():
          break;
      }
    }

    walk(app.root.k);
    return count;
  }

  /// Counts nodes by their runtime type for diffing.
  Map<String, int> _nodeTypeCounts(App app) {
    final counts = <String, int>{};
    String label(NodeKind k) => switch (k) {
          NScreen() => 'screens',
          NStack() => 'stacks',
          NText() => 'texts',
          NButton() => 'buttons',
          NInput() => 'inputs',
          NGrid() => 'grids',
          NEach() => 'lists',
          NImg() => 'images',
        };
    void walk(NodeKind k) {
      counts[label(k)] = (counts[label(k)] ?? 0) + 1;
      switch (k) {
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) ||
              NScreen(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg():
          break;
      }
    }

    walk(app.root.k);
    return counts;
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
          SingleActivator(LogicalKeyboardKey.keyE, meta: true, shift: true): const _ExportHtmlIntent(),
          SingleActivator(LogicalKeyboardKey.keyE, control: true, shift: true): const _ExportHtmlIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _OpenPaletteIntent: CallbackAction<_OpenPaletteIntent>(
              onInvoke: (_) {
                _openPalette();
                return null;
              },
            ),
            _ExportHtmlIntent: CallbackAction<_ExportHtmlIntent>(
              onInvoke: (_) {
                _exportHtml();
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
                  NavSidebar(
                    selectedNodeId: _selectedNodeId,
                    onSelectNode: (id) => setState(() => _selectedNodeId = id),
                    activeDestination: _navDestination,
                    onNavigate: (dest) => setState(() => _navDestination = dest),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: Column(
                      children: [
                        _CenterTabStrip(
                          showGraph: _showGraph,
                          onToggle: (g) => setState(() {
                            _showGraph = g;
                            if (g) _showWeb = false;
                          }),
                          contentEdit: _contentEditEnabled,
                          onToggleContentEdit: (v) =>
                              setState(() => _contentEditEnabled = v),
                          showWeb: _showWeb,
                          onToggleWeb: (v) => setState(() {
                            _showWeb = v;
                            if (v) _showGraph = false;
                          }),
                          codeMode: _codeMode,
                          onToggleCodeMode: () {
                            setState(() {
                              _codeMode = !_codeMode;
                              if (!_codeMode) {
                                _codeError = null;
                              }
                            });
                          },
                        ),
                        Expanded(
                          child: _navDestination == NavDestination.store
                              ? StoreScreen(
                                  onImportTemplate: (json) {
                                    final parsed = parseApp(json);
                                    if (parsed case PApp(app: final app)) {
                                      final rt = Eval.init(app);
                                      setState(() {
                                        _rawJson = json;
                                        _parsed = PApp(app);
                                        _previousApp = app;
                                        _status = GenerationStatus.ready;
                                        _rtHistory =
                                            RtHistory.initial(rt);
                                        _navDestination =
                                            NavDestination.generate;
                                      });
                                    }
                                  },
                                  onImportAsset: (asset) {
                                    setState(() {
                                      if (asset.isJs) {
                                        _importedJs.add(asset.content);
                                      } else {
                                        _importedCss.add(asset.content);
                                      }
                                    });
                                    final msg = ChatMessage(
                                      role: 'system',
                                      content:
                                          'Imported ${asset.name} (${asset.isJs ? "JS" : "CSS"}) — embedded in web export',
                                      timestamp: DateTime.now(),
                                    );
                                    setState(() => _messages.add(msg));
                                  },
                                )
                              : _codeMode
                                  ? _buildCodeEditor()
                                  : _showWeb
                                      ? _buildWebPreview()
                                      : _showGraph
                                      ? ValueListenableBuilder<
                                          Map<String, Presence>>(
                                          valueListenable: _bus.presences,
                                          builder: (context, roster, _) =>
                                              GraphCanvas(
                                            selectedId: _selectedNodeId,
                                            onSelectNode: (id) => setState(
                                                () => _selectedNodeId = id),
                                            presences: roster,
                                          ),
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
                                      contentEditEnabled:
                                          _contentEditEnabled,
                                      contentOverrides: _contentOverrides,
                                      onContentTextChanged:
                                          (id, text) => setState(
                                              () => _contentOverrides[
                                                  id] = text),
                                    ),
                        ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  ChatAIPanel(
                    messages: _messages,
                    promptController: _promptController,
                    onGenerate: _generate,
                    status: _status,
                    history: _rtHistory,
                    refusalText: _refusalText,
                  ),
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

  /// Builds the web preview — shows the generated HTML rendered in-app
  /// using HtmlElementView. This is where imported JS/CSS assets come alive.
  Widget _buildWebPreview() {
    final app = _parsed?.app;
    if (app == null) {
      return const Center(
        child: Text(
          'Generate an app first, then switch to the Web tab to see it rendered.',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
        ),
      );
    }
    final html = WebEmit.render(
      app,
      importedJs: _importedJs,
      importedCss: _importedCss,
    );
    return SplitWebPreview(html: html);
  }

  /// Pretty-prints IR JSON for the code editor.
  String _prettyPrintJson(String raw) {
    try {
      final parsed = jsonDecode(raw);
      return const JsonEncoder.withIndent('  ').convert(parsed);
    } catch (_) {
      return raw;
    }
  }

  /// Re-parses the code editor contents and applies them if valid.
  void _applyCode() {
    final text = _codeController.text.trim();
    if (text.isEmpty) return;
    final parsed = parseApp(text);
    setState(() {
      switch (parsed) {
        case PApp(app: final app):
          final initialRt = Eval.init(app);
          _rawJson = text;
          _parsed = PApp(app);
          _previousApp = app;
          _status = GenerationStatus.ready;
          _codeError = null;
          _rtHistory = RtHistory.initial(initialRt);
          _messages.add(ChatMessage(
            role: 'system',
            content: 'Applied code changes \u2014 passed both gates',
            timestamp: DateTime.now(),
          ));
        case PRefusal(refusal: final r):
          _codeError = '${r.gate}: ${r.msg}';
      }
    });
  }

  /// Builds the code editor \u2014 the IR JSON source, editable, re-parsable.
  Widget _buildCodeEditor() {
    final raw = _rawJson ?? '';
    if (_codeController.text.isEmpty && raw.isNotEmpty) {
      _codeController.text = _prettyPrintJson(raw);
    }
    final fg = const Color(0xFFE5E5E8);
    final fgMuted = const Color(0xFF8E8E99);
    final accent = const Color(0xFF5C7CFF);
    final errorColor = const Color(0xFFDC2626);
    return Column(
      children: [
        // Toolbar
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2E),
            border: Border(
                bottom: BorderSide(color: const Color(0xFF2A2A3E))),
          ),
          child: Row(
            children: [
              Icon(Icons.data_object_outlined, size: 14, color: fgMuted),
              const SizedBox(width: 6),
              Text(
                'IR Source',
                style: TextStyle(
                  color: fgMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                ' \u2022 valoric.ir.json',
                style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  fontFamily: 'monospace',
                ),
              ),
              const Spacer(),
              if (_codeError != null)
                Text(
                  _codeError!,
                  style: TextStyle(
                    color: errorColor,
                    fontSize: 11,
                  ),
                ),
              if (_codeError != null) const SizedBox(width: 8),
              // Format button
              InkWell(
                onTap: () {
                  try {
                    final parsed = jsonDecode(_codeController.text);
                    setState(() {
                      _codeController.text =
                          const JsonEncoder.withIndent('  ').convert(parsed);
                      _codeError = null;
                    });
                  } catch (_) {
                    setState(() => _codeError = 'Invalid JSON');
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2A3E),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Format',
                    style: TextStyle(
                      color: fgMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Apply button
              InkWell(
                onTap: _applyCode,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Apply',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Editor
        Expanded(
          child: TextField(
            controller: _codeController,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: fg,
              height: 1.5,
            ),
            decoration: InputDecoration(
              fillColor: const Color(0xFF1E1E2E),
              filled: true,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
              hintText:
                  '{\n  "v": 0,\n  "cells": [...],\n  "edges": [...],\n  "root": {...}\n}',
              hintStyle: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: fgMuted.withValues(alpha: 0.4),
                height: 1.5,
              ),
            ),
            onChanged: (_) {
              if (_codeError != null) {
                setState(() => _codeError = null);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _OpenPaletteIntent extends Intent {
  const _OpenPaletteIntent();
}

class _ExportHtmlIntent extends Intent {
  const _ExportHtmlIntent();
}

/// The center's tab strip: the live app (Preview, default) vs. the
/// architecture node graph (Graph) vs. the web preview (Web). A segmented
/// control so the switch is one tap and the active choice is unmistakable.
class _CenterTabStrip extends StatelessWidget {
  final bool showGraph;
  final bool showWeb;
  final ValueChanged<bool> onToggle;
  final ValueChanged<bool> onToggleWeb;
  final bool contentEdit;
  final ValueChanged<bool> onToggleContentEdit;
  final bool codeMode;
  final VoidCallback onToggleCodeMode;
  const _CenterTabStrip({
    required this.showGraph,
    required this.showWeb,
    required this.onToggle,
    required this.onToggleWeb,
    required this.contentEdit,
    required this.onToggleContentEdit,
    required this.codeMode,
    required this.onToggleCodeMode,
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
          // Visual mode: the rendered surface
          _chip('Visual', Icons.visibility_outlined, !codeMode, fg, fgMuted, accent,
              border, () {
            if (codeMode) onToggleCodeMode();
          }),
          // Code mode: the IR source
          _chip('Code', Icons.code_outlined, codeMode, fg, fgMuted, accent,
              border, () {
            if (!codeMode) onToggleCodeMode();
          }),
          // Visual sub-modes only
          if (!codeMode) ...[
            const SizedBox(width: 8),
            _chip('Preview', Icons.play_circle_outlined, !showGraph && !showWeb, fg, fgMuted, accent,
                border, () {
              onToggle(false);
            }),
            _chip('Graph', Icons.hub_outlined, showGraph, fg, fgMuted, accent,
                border, () {
              onToggle(true);
            }),
            _chip('Web', Icons.language_outlined, showWeb, fg, fgMuted, accent,
                border, () {
              onToggleWeb(true);
            }),
            // Content mode: edit the generated app's wording in place. Only live
            // in Preview — the graph projection has no text to edit.
            if (!showGraph && !showWeb) ...[
              const SizedBox(width: 8),
              _chip('Content', Icons.text_fields, contentEdit, fg, fgMuted, accent,
                  border, () => onToggleContentEdit(!contentEdit)),
            ],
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
  return const EnhancedMockGenerator();
}
