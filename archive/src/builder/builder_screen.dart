// The builder — the product surface. A three-panel layout inspired by Zed,
// Penpot, and Onlook:
//
//   Left   (200px): Navigation + context — file tree, layers, mode switch
//   Center (flex):  The canvas — the generated app, the hero
//   Right  (320px): Inspector — chat, generation info, properties
//
// Design: Minimal essentialist B2B aesthetic. Every element earns its place.
// 60/30/10 color rule. 8px grid spacing. Thin borders. Subtle shadows.
// No repeated elements. Declarative structure — the UI describes what it is.
//
// The builder owns: the prompt, the last generated document, the generation
// status, and the chat conversation. The generator seam is injected so this
// screen never knows or cares whether a document came from the mock or Cerebras.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../cloud/convex_client.dart';
import '../cloud/credit_system.dart';
import '../canonical/canonical.dart';
import '../canonical/json_value.dart';
import '../ai/cerebras_generator.dart';
import '../ai/composition_rules.dart';
import '../ai/enhanced_mock_generator.dart';
import '../ai/generator.dart';
import 'buy_credits_sheet.dart';
import 'convex_session.dart';
import 'credit_balance_widget.dart';
import 'transaction_history.dart';
import 'sign_in_gate.dart';
import '../emit/dart_code_gen.dart';
import '../emit/project_emitter.dart';
import '../emit/web_emit.dart';
import 'project_export.dart';
import 'project_store.dart';
import 'preview_canvas.dart';
import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart' hide Path;
import '../ir/parse.dart';
import '../design/design_system.dart';
import 'dart:ui' as ui;
import 'app_theme.dart';
import 'chat_ai_panel.dart';
import 'semantic_inspector.dart';
import 'dashboard_overview.dart';
import 'component_library.dart';
import 'drag_canvas.dart';
import 'motion.dart';
import 'properties_panel.dart';
import 'saas/models.dart';
import 'saas/workspace_store_stub.dart' if (dart.library.html) 'saas/workspace_store.dart';
import 'template_gallery.dart';
import 'ide/command_palette.dart';
import 'ide/architecture_graph.dart';
import 'ide/graph_canvas.dart';
import 'ide/graph_scope.dart';
import 'ide/valoric_graph.dart';

class BuilderScreen extends StatefulWidget {
  final Generator generator;
  final String? initialPrompt;
  final String? projectName;
  final SaasWorkspaceStore? saasStore;
  final String? saasProjectId;
  final ProjectStore? projectStore;
  final String? initialRawJson;

  const BuilderScreen({
    super.key,
    required this.generator,
    this.initialPrompt,
    this.projectName,
    this.saasStore,
    this.saasProjectId,
    this.projectStore,
    this.initialRawJson,
    this.hideSignIn = false,
  });

  /// When embedded in a host that owns its own account sign-in (RootScaffold),
  /// suppress the top-bar Convex sign-in button so the two never collide.
  final bool hideSignIn;

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  final _promptController = TextEditingController();
  GenerationStatus _status = GenerationStatus.idle;
  String? _rawJson;
  PApp? _parsed;
  String? _refusalText;
  DeviceFrame _device = DeviceFrame.desktop;

  // Data-first ledger: every generate/press/edit/teleport is an immutable step.
  RtHistory? _rtHistory;

  bool _isDark = false;

  // --- IDE surface state -----
  String? _selectedNodeId;
  late ArchitectureGraph _graph = valoricGraph;

  // The center is split into projections of the generated app. A segmented tab
  // strip switches between them; selecting one clears the others (mutually
  // exclusive). Preview (the canvas) is the default.
  bool _showGraph = false;
  bool _showWeb = false;
  bool _showEditor = false; // semantic inspector (content tree + state machine)
  bool _showDashboard = false; // app overview

  // Visual mode (default) vs Code mode.
  bool _codeMode = false;

  // Drag mode (default) vs Advanced (three-panel IDE). Drag is the primary
  // build surface; the IDE is a power-user toggle.
  bool _dragMode = true;
  final TextEditingController _codeController = TextEditingController();
  String? _codeError;

  // Content mode: text nodes as inline-editable fields.
  final bool _contentEditEnabled = false;
  final Map<String, String> _contentOverrides = {};

  // Design philosophy for the whole IDE surface.
  DesignMode _designMode = DesignMode.carbon;

  // --- Chat conversation + brownfield diffing ---
  final List<ChatMessage> _messages = [];
  App? _previousApp;

  // --- Convex credit/Stripe integration (web-only) ---
  ConvexClient? _convex;
  final _session = ConvexSession();
  int? _balance;
  bool _creditsLoading = false;
  bool _showSignInGate = false;

  bool get _isLiveGenerator => widget.generator is CerebrasGenerator;

  // A single string describing which center projection is showing — the
  // AnimatedSwitcher keys off it, so switching modes cross-fades fluidly.
  String get _centerModeKey => _codeMode
      ? 'code'
      : _showWeb
          ? 'web'
          : _showGraph
              ? 'graph'
              : _showEditor
                  ? 'editor'
                  : _showDashboard
                      ? 'dashboard'
                      : 'preview';

  @override
  void initState() {
    super.initState();

    // Convex integration (web-only). Create client from dart-define, restore
    // session from localStorage, and detect Stripe success-route redirect.
    const convexUrl = String.fromEnvironment(
      'CONVEX_SITE_URL',
      defaultValue: 'http://127.0.0.1:3211',
    );
    if (convexUrl.isNotEmpty) {
      _convex = ConvexClient(siteUrl: convexUrl);
      _restoreSession();
    }

    // If an initial raw IR JSON is provided (from dashboard "Open"), load it directly.
    if (widget.initialRawJson != null && widget.initialRawJson!.isNotEmpty) {
      final parsed = parseApp(widget.initialRawJson!);
      if (mounted) {
        switch (parsed) {
          case PApp(app: final app):
            final initialRt = Eval.init(app);
            setState(() {
              _status = GenerationStatus.ready;
              _rawJson = widget.initialRawJson!;
              _parsed = PApp(app);
              _rtHistory = RtHistory.initial(initialRt);
            });
          case PRefusal(refusal: final r):
            setState(() {
              _status = GenerationStatus.refused;
              _refusalText = r.render();
            });
        }
      }
    } else if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      // If an initial prompt is provided (from DecisionScreen), auto-generate on first load
      _promptController.text = widget.initialPrompt!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _generate();
      });
    }
  }

  @override
  void dispose() {
    _promptController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  // ── Convex helpers ──────────────────────────────────────────────────────────

  Future<void> _restoreSession() async {
    final userId = _session.userId;
    if (userId == null) return;
    setState(() => _creditsLoading = true);
    try {
      final balance = await _convex!.getBalance(userId: userId);
      if (mounted) setState(() => _balance = balance);
    } catch (_) {
      // Convex unreachable — keep going, balance stays null.
    } finally {
      if (mounted) setState(() => _creditsLoading = false);
    }
    // Check for Stripe success-route redirect.
    final sessionId = _session.sessionIdFromUrl();
    if (sessionId != null && sessionId.isNotEmpty) {
      _session.clearSessionIdFromUrl();
      _handleSuccessRoute(sessionId);
    }
  }

  Future<void> _refreshBalance() async {
    final userId = _session.userId;
    final client = _convex;
    if (userId == null || client == null) return;
    setState(() => _creditsLoading = true);
    try {
      final balance = await client.getBalance(userId: userId);
      if (mounted) setState(() => _balance = balance);
    } catch (_) {
      // Ignore transient errors.
    } finally {
      if (mounted) setState(() => _creditsLoading = false);
    }
  }

  Future<void> _showBuyCredits() async {
    final userId = _session.userId;
    final client = _convex;
    if (userId == null || client == null) return;
    const baseUrl = String.fromEnvironment(
      'APP_BASE_URL',
      defaultValue: 'http://localhost:8080',
    );
    if (!mounted) return;
    await showBuyCreditsSheet(
      context,
      client: client,
      userId: userId,
      email: _session.email ?? '',
      baseUrl: baseUrl,
    );
  }

  Future<void> _showTransactionHistory() async {
    final client = _convex;
    if (client == null) return;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (ctx, scrollController) => Container(
          decoration: BoxDecoration(
            color: BuilderTheme.panelBgOf(ctx),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: BuilderTheme.borderOf(ctx),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Text(
                      'Transaction history',
                      style: TextStyle(
                        color: BuilderTheme.fgOf(ctx),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.close,
                          size: 18, color: BuilderTheme.fgMutedOf(ctx)),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: TransactionHistory(
                  client: client,
                  session: _session,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSuccessRoute(String sessionId) async {
    final client = _convex;
    if (client == null) return;
    try {
      // Verify session and poll balance until it increments (webhook latency).
      await client.verifySession(stripeSessionId: sessionId);
      for (var i = 0; i < 10; i++) {
        await _refreshBalance();
        if (!mounted) return;
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Credits added to your account!')),
        );
      }
    } catch (_) {
      // Verification failed — still refresh balance once.
      await _refreshBalance();
    }
  }

  void _onSignedIn() {
    setState(() => _showSignInGate = false);
    _restoreSession();
  }

  void _signIn() {
    setState(() => _showSignInGate = true);
  }



  Future<void> _generate() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;

    // Credit gating: live generator costs credits, mock is free.
    if (_isLiveGenerator) {
      final userId = _session.userId;
      if (userId == null) {
        // Not signed in — show sign-in gate instead of generating.
        setState(() => _showSignInGate = true);
        return;
      }
      final client = _convex;
      if (client != null) {
        try {
          final canAfford = await client.canAfford(
            userId: userId,
            operation: 'generate',
          );
          if (!canAfford) {
            setState(() {
              _status = GenerationStatus.error;
              _refusalText = 'Not enough credits. You have ${_balance ?? 0} credits. '
                  'Generation costs ${CreditCost.generate} credits.';
            });
            return;
          }
        } catch (_) {
          // Convex unreachable — fall through to local balance check.
          if ((_balance ?? 0) < CreditCost.generate) {
            setState(() {
              _status = GenerationStatus.error;
              _refusalText = 'Not enough credits. You have ${_balance ?? 0} credits. '
                  'Generation costs ${CreditCost.generate} credits.';
            });
            return;
          }
        }
      }
    }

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

    try {
      final generated = await widget.generator.generate(
        Prompt(text, prior: _rawJson ?? ''),
      );
      final parsed = parseApp(generated.json);
      if (!mounted) return;
      switch (parsed) {
        case PApp(app: final app):
          // D4: populate the optional architecture annotation from the
          // composition algorithm when the generator didn't emit one. The
          // mock generator (and a live run that omits the key) produce no
          // annotation, so every export still carries a real, prompt-derived
          // architecture — Riverpod by default, BLoC where the prompt earns it.
          final appWithArch = app.architecture == null
              ? Ir.withArchitecture(
                  app,
                  CompositionRules.toIrArchitecture(
                      CompositionRules.analyze(text)),
              )
              : app;
          final initialRt = Eval.init(appWithArch);
          final diffSummary = _computeDiff(_previousApp, appWithArch);
          final nodeCount = _countNodes(appWithArch);

          // B2B: persist the IR to ProjectStore + link to the SaaS project so
          // the dashboard's project card can reopen this exact document and
          // track outputs. Local-first: every store is a no-op offline.
          final ps = widget.projectStore;
          final createdProject = ps?.create(
            name: widget.projectName ?? (text.length > 40 ? '${text.substring(0, 40)}…' : text),
            prompt: text,
            rawJson: generated.json,
            status: GenerationStatus.ready,
          );
          if (createdProject != null && widget.saasProjectId != null) {
            widget.saasStore?.linkProject(widget.saasProjectId!, createdProject.id);
          }

          final assistantMsg = ChatMessage(
            role: 'assistant',
            content: 'App generated successfully. '
                '${appWithArch.cells.length} cells, $nodeCount nodes.',
            timestamp: DateTime.now(),
            cellCount: appWithArch.cells.length,
            nodeCount: nodeCount,
            diffSummary: diffSummary,
          );
          setState(() {
            _status = GenerationStatus.ready;
            _rawJson = generated.json;
            _parsed = PApp(appWithArch);
            _previousApp = appWithArch;
            _refusalText = null;
            _rtHistory = (_rtHistory ?? RtHistory.initial(initialRt))
                .push(
                  'Generated: ${text.length > 40 ? '${text.substring(0, 40)}…' : text}',
                  initialRt,
                  event: DevGenerated(text),
                );
            _messages[_messages.length - 1] = assistantMsg;
          });

          // Burn credits for a successful live generation.
          if (_isLiveGenerator) {
            final userId = _session.userId;
            final client = _convex;
            if (userId != null && client != null) {
              try {
                final result = await client.burnCredits(
                  userId: userId,
                  operation: 'generate',
                );
                if (mounted) {
                  setState(() => _balance = result['newBalance'] as int?);
                }
              } catch (_) {
                // Burn failed (e.g. race) — refresh balance to get ground truth.
                _refreshBalance();
              }
            }
          }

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

  /// Summaries of saved projects (most recent first) for the empty-state
  /// strip. Capped at 8, skipped entirely when the store is empty.
  List<ProjectSummary> get _recentProjectSummaries {
    final ps = widget.projectStore;
    if (ps == null || ps.projects.isEmpty) return [];
    final sorted = [...ps.projects]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return sorted
        .take(8)
        .map(ProjectSummary.fromProject)
        .toList();
  }

  /// Loads a saved project into the editor: parse its IR JSON, rebuild the
  // runtime history, and reflect the change in the chat.
  void _loadProject(String projectId) {
    final ps = widget.projectStore;
    if (ps == null) return;
    final project = ps.findById(projectId);
    if (project == null) return;

    final parsed = parseApp(project.rawJson);
    if (!mounted) return;
    switch (parsed) {
      case PApp(app: final app):
        final initialRt = Eval.init(app);
        setState(() {
          _status = GenerationStatus.ready;
          _rawJson = project.rawJson;
          _parsed = PApp(app);
          _previousApp = app;
          _refusalText = null;
          _rtHistory = RtHistory.initial(initialRt);
          _promptController.text = project.prompt;
          _messages.add(ChatMessage(
            role: 'system',
            content: 'Loaded project "${project.displayName}".',
            timestamp: DateTime.now(),
          ));
        });
      case PRefusal(refusal: final r):
        setState(() {
          _status = GenerationStatus.refused;
          _refusalText = r.render();
        });
    }
  }

  void _tryExample(String prompt) {
    _promptController.text = prompt;
    _promptController.selection = TextSelection.collapsed(offset: prompt.length);
    _generate();
  }

  void _exportHtml() {
    final app = _parsed?.app;
    if (app == null) return;
    final html = WebEmit.render(app);
    Clipboard.setData(ClipboardData(text: html));
    _addOutputToProject('HTML export', 'html', html);
    final msg = ChatMessage(
      role: 'system',
      content: 'Exported self-contained HTML (${html.length} bytes) — copied to clipboard',
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(msg));
  }

  void _exportDart() {
    final app = _parsed?.app;
    if (app == null) return;
    final code = DartCodeGenerator(app).generate();
    Clipboard.setData(ClipboardData(text: code));
    _addOutputToProject('Dart export', 'flutter', code);
    final msg = ChatMessage(
      role: 'system',
      content: 'Exported Flutter/Dart code (${code.split('\n').length} lines) — copied to clipboard. Paste into lib/main.dart.',
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(msg));
  }

  /// Exports the full architecture-aware Flutter project as a zip. Credit-gated
  /// on the live generator (same cost as a generation); mock is free.
  void _exportProject() {
    final app = _parsed?.app;
    if (app == null) return;

    const cost = CreditCost.generate; // Export is one generation's worth.

    if (_isLiveGenerator) {
      final userId = _session.userId;
      if (userId == null) {
        setState(() => _showSignInGate = true);
        return;
      }
      if ((_balance ?? 0) < cost) {
        setState(() {
          _status = GenerationStatus.error;
          _refusalText = 'Not enough credits. You have ${_balance ?? 0} credits. '
              'Export costs $cost credits.';
        });
        return;
      }
    }

    final zipData = ProjectExport.buildZip(app);
    if (zipData.isEmpty) return;
    ProjectExport.downloadZip(app);
    _addOutputToProject('Project export', 'zip', '${zipData.length} bytes');
    final fileCount = ProjectEmitter(app).emit().length;
    final msg = ChatMessage(
      role: 'system',
      content: 'Exported Flutter project ($fileCount files) — downloaded as a zip. '
          'Unzip and run `flutter run`.',
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(msg));

    // Burn credits for a successful live export (mirrors _generate's burn).
    if (_isLiveGenerator) {
      final userId = _session.userId;
      final client = _convex;
      if (userId != null && client != null) {
        client
            .burnCredits(userId: userId, operation: 'export_project')
            .then((result) {
          if (mounted) setState(() => _balance = result['newBalance'] as int?);
        }).catchError((_) {
          _refreshBalance();
        });
      }
    }
  }

  /// Re-annotates the current document with a tweaked [app] (inspector
  /// pattern-swap, T8) and re-renders — no LLM round-trip. Patches the
  /// `architecture` key in the raw JSON so the next generation's `prior`
  /// carries the tweak, then re-parses and re-projects into state.
  void _reannotate(App app) {
    final prevRaw = _rawJson;
    String? newRaw;
    if (prevRaw != null) {
      try {
        final doc = Canonical.parse(prevRaw);
        if (doc is JsonObject) {
          final map = Map<String, JsonValue>.from(doc.map);
          if (app.architecture != null) {
            map['architecture'] = app.architecture!.toJsonValue();
          } else {
            map.remove('architecture');
          }
          newRaw = Canonical.serialize(JsonObject(map));
        }
      } catch (_) {
        // If the prior raw JSON can't be patched (e.g. it predates the
        // annotation), fall back to re-serializing is not possible without a
        // full encoder — leave rawJson as-is; the preview still updates.
      }
    }

    final parsed = parseApp(newRaw ?? prevRaw ?? '');
    switch (parsed) {
      case PApp(app: final reApp):
        if (!mounted) return;
        setState(() {
          _parsed = PApp(reApp);
          if (newRaw != null) _rawJson = newRaw;
          _refusalText = null;
        });

        // Reflect the tweak in the chat as a system event.
        final arch = reApp.architecture;
        final summary = arch == null
            ? 'Architecture annotation removed.'
            : 'Architecture set to ${arch.primary} (${arch.patterns.length} feature(s)).';
        _messages.add(ChatMessage(
          role: 'system',
          content: 'Tweak applied: $summary',
          timestamp: DateTime.now(),
        ));
      case PRefusal():
        // Re-parse failed (shouldn't happen — we edited a previously valid
        // document); leave state untouched so the user can keep working.
    }
  }

  /// Records an emitted asset to the active SaaS project's output list. No-op
  /// when the builder was opened outside a SaaS project (standalone mode).
  void _addOutputToProject(String name, String emitTarget, String content) {
    final saas = widget.saasStore;
    final projectId = widget.saasProjectId;
    if (saas == null || projectId == null) return;
    final output = ProjectOutput(
      id: 'out${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      emitTarget: emitTarget,
      derivedFromGraphVersion: _rawJson ?? '',
      createdAt: DateTime.now(),
      content: content,
    );
    saas.addOutput(projectId, output);
  }

  void _openTemplates() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => TemplateGallery(
        onSelect: _loadTemplate,
      ),
    );
  }

  void _loadTemplate(String name, String irJson, [App? app]) {
    final parsed = app != null ? PApp(app) : parseApp(irJson);
    switch (parsed) {
      case PApp(app: final app):
        final initialRt = Eval.init(app);
        setState(() {
          _status = GenerationStatus.ready;
          _rawJson = irJson;
          _parsed = PApp(app);
          _refusalText = null;
          _rtHistory = RtHistory.initial(initialRt);
          _messages.add(ChatMessage(
            role: 'system',
            content: 'Loaded template "$name" — describe changes to iterate.',
            timestamp: DateTime.now(),
          ));
        });
      case PRefusal(refusal: final r):
        setState(() {
          _status = GenerationStatus.refused;
          _refusalText = r.render();
        });
    }
  }

  void _insertComponent(String promptSnippet) {
    final current = _promptController.text.trim();
    if (current.isEmpty) {
      _promptController.text = 'Add $promptSnippet';
    } else {
      _promptController.text = '$current and add $promptSnippet';
    }
  }

  // --- Brownfield diffing --------------------------------------------------
  List<String> _computeDiff(App? previous, App current) {
    if (previous == null) return ['First generation — greenfield'];
    final diff = <String>[];
    final prevCells = previous.cells.length;
    final currCells = current.cells.length;
    final cellDelta = currCells - prevCells;
    if (cellDelta != 0) {
      diff.add('Cells: $prevCells → $currCells ${cellDelta > 0 ? "+" : ""}$cellDelta');
    } else {
      diff.add('$currCells cells (unchanged)');
    }
    return diff.isEmpty ? ['No structural changes'] : diff;
  }

  int _countNodes(App app) {
    var count = 0;
    void walk(NodeKind k) {
      count++;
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
    return count;
  }

  // --- Data-first ledger + outcome-based navigation -------------------------
  String _labelFor(DevEvent event) => switch (event) {
        DevGenerated(prompt: final p) =>
          'Generated: ${p.length > 40 ? '${p.substring(0, 40)}…' : p}',
        DevPressed(label: final l) => 'Tap "$l"',
        DevEdited(nodeId: final id, text: final t) =>
          '$id ← "${t.length > 24 ? '${t.substring(0, 24)}…' : t}"',
        DevTeleported(viewId: final v) => 'Teleport → $v',
        DevInitial() => 'Initial State',
      };

  void _record(DevEvent event, Stepped result) {
    final h = _rtHistory;
    if (h == null) return;
    switch (result) {
      case SOk(rt: final next):
        setState(() => _rtHistory = h.push(_labelFor(event), next, event: event));
      case SRefusal():
        break;
    }
  }

  void _teleport(String viewId) {
    final h = _rtHistory;
    final at = (h != null) ? _routerAtCell(viewId) : null;
    if (h == null || at == null) return;
    final stepped = Eval.pulse(h.current, [Write(at, VStr(viewId))]);
    _record(DevTeleported(viewId), stepped);
  }

  // Fires a semantic transition: a button (by id) is pressed through the same
  // Eval.press the canvas uses, so navigating from the semantic inspector or the
  // dashboard's state-machine view behaves identically to tapping the button.
  void _fireTransition(String buttonId, String label) {
    final h = _rtHistory;
    if (h == null) return;
    final stepped = Eval.press(h.current, buttonId);
    _record(DevPressed(buttonId, label), stepped);
  }

  void _jumpHistory(int index) {
    final h = _rtHistory;
    if (h == null) return;
    setState(() => _rtHistory = h.jumpTo(index));
  }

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
              NGrid(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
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
        brightness: _isDark ? Brightness.dark : Brightness.light,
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
                  body: _showSignInGate
                      ? _buildSignInGate()
                      : Column(
                    children: [
                      // ── Top Bar (48px) — always visible, carries the mode
                      // toggle so the user can move between drag and advanced.
                      _TopBar(
                        status: _status,
                        isDark: _isDark,
                        onToggleTheme: () => setState(() => _isDark = !_isDark),
                        onOpenPalette: _openPalette,
                        onExport: _parsed != null ? _exportHtml : null,
                        onExportDart: _parsed != null ? _exportDart : null,
                        onExportProject: _parsed != null ? _exportProject : null,
                        onOpenTemplates: _openTemplates,
                        balance: _balance,
                        creditsLoading: _creditsLoading,
                        isSignedIn: _session.isSignedIn,
                        isLiveGenerator: _isLiveGenerator,
                        isDragMode: _dragMode,
                        onBuyCredits:
                            _session.isSignedIn ? _showBuyCredits : null,
                        onShowHistory:
                            _session.isSignedIn ? _showTransactionHistory : null,
                        onSignIn: widget.hideSignIn
                            ? null
                            : _session.isSignedIn
                                ? null
                                : () => _signIn(),
                        onToggleMode: () => setState(() => _dragMode = !_dragMode),
                      ),
                      const Divider(height: 1),
                      // ── Body ──────────────────────────────────────────
                      // Drag mode (default) surfaces the drag canvas; Advanced
                      // reveals the three-panel IDE. The top bar's toggle switches.
                      Expanded(
                        child: _dragMode
                            ? DragCanvas(isDark: _isDark)
                            : Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left Panel: Component library + Properties
                            SlideIn(
                              delay: const Duration(milliseconds: 80),
                              beginX: -20,
                              child: _LeftPanel(
                                selectedNodeId: _selectedNodeId,
                                parsed: _parsed,
                                onSelectNode: (id) => setState(() => _selectedNodeId = id),
                                onInsertComponent: _insertComponent,
                                onReannotate: _reannotate,
                              ),
                            ),
                            const VerticalDivider(width: 1),
                            // Center: The Canvas (Hero)
                            Expanded(
                              child: Column(
                                children: [
                                  _CenterTabStrip(
                                    hasDocument: _rtHistory != null,
                                    showGraph: _showGraph,
                                    onToggle: (g) => setState(() {
                                      _showGraph = g;
                                      if (g) {
                                        _showWeb = false;
                                        _showEditor = false;
                                        _showDashboard = false;
                                      }
                                    }),
                                    showWeb: _showWeb,
                                    onToggleWeb: (v) => setState(() {
                                      _showWeb = v;
                                      if (v) {
                                        _showGraph = false;
                                        _showEditor = false;
                                        _showDashboard = false;
                                      }
                                    }),
                                    showEditor: _showEditor,
                                    onToggleEditor: (v) => setState(() {
                                      _showEditor = v;
                                      if (v) {
                                        _showGraph = false;
                                        _showWeb = false;
                                        _showDashboard = false;
                                      }
                                    }),
                                    showDashboard: _showDashboard,
                                    onToggleDashboard: (v) => setState(() {
                                      _showDashboard = v;
                                      if (v) {
                                        _showGraph = false;
                                        _showWeb = false;
                                        _showEditor = false;
                                      }
                                    }),
                                    codeMode: _codeMode,
                                    onToggleCodeMode: () {
                                      setState(() {
                                        _codeMode = !_codeMode;
                                        if (!_codeMode) _codeError = null;
                                      });
                                    },
                                    device: _device,
                                    onDeviceChanged: (d) => setState(() => _device = d),
                                  ),
                                  Expanded(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 280),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      transitionBuilder: (child, animation) {
                                        final offset = Tween<Offset>(
                                          begin: const Offset(0.02, 0),
                                          end: Offset.zero,
                                        ).animate(animation);
                                        return SlideTransition(
                                          position: offset,
                                          child: FadeTransition(
                                            opacity: animation,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: KeyedSubtree(
                                        key: ValueKey(_centerModeKey),
                                        child: _codeMode
                                            ? _buildCodeEditor()
                                            : _showWeb
                                                ? _buildWebPreview()
                                                : _showGraph
                                                    ? GraphCanvas(
                                                        selectedId: _selectedNodeId,
                                                        onSelectNode: (id) => setState(
                                                            () => _selectedNodeId = id),
                                                      )
                                                    : _showEditor
                                                        ? SemanticInspector(
                                                            rt: _rtHistory?.current,
                                                            selectedNodeId:
                                                                _selectedNodeId,
                                                            onSelect: (id) => setState(
                                                                () =>
                                                                    _selectedNodeId =
                                                                        id),
                                                            onFireTransition:
                                                                _fireTransition,
                                                          )
                                                        : _showDashboard
                                                            ? DashboardOverview(
                                                                rt: _rtHistory
                                                                    ?.current,
                                                                history: _rtHistory,
                                                                onTeleport: _teleport,
                                                                onJumpHistory:
                                                                    _jumpHistory,
                                                              )
                                                            : PreviewCanvas(
                                                                device: _device,
                                                                status: _status,
                                                                parsed: _parsed,
                                                                refusalText: _refusalText,
                                                                onTry: _tryExample,
                                                                recentProjects:
                                                                    _recentProjectSummaries,
                                                                onLoadProject:
                                                                    _loadProject,
                                                                rt: _rtHistory?.current,
                                                                onStepped: _record,
                                                                brightness: _isDark
                                                                    ? Brightness.dark
                                                                    : Brightness.light,
                                                                contentEditEnabled:
                                                                    _contentEditEnabled,
                                                                contentOverrides:
                                                                    _contentOverrides,
                                                                onContentTextChanged:
                                                                    (id, text) => setState(
                                                                        () =>
                                                                            _contentOverrides[
                                                                                id] =
                                                                                text),
                                                              ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const VerticalDivider(width: 1),
                            // Right Panel: Inspector (Chat)
                            SlideIn(
                              delay: const Duration(milliseconds: 160),
                              beginX: 20,
                              child: ChatAIPanel(
                                messages: _messages,
                                promptController: _promptController,
                                onGenerate: _generate,
                                status: _status,
                                history: _rtHistory,
                                refusalText: _refusalText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      // ── Bottom Status Bar (24px) ────────────────────────
                      _BottomBar(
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

  Widget _buildSignInGate() {
    final client = _convex;
    if (client == null) {
      return const Center(
        child: Text(
          'Convex backend not configured. Set CONVEX_SITE_URL to enable live generation.',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
        ),
      );
    }
    return SignInGate(
      client: client,
      session: _session,
      onSignedIn: _onSignedIn,
    );
  }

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
    final html = WebEmit.render(app);
    return Center(child: Text('Web Preview (${html.length} bytes)', style: TextStyle(color: BuilderTheme.fg)));
  }

  String _prettyPrintJson(String raw) {
    try {
      final parsed = jsonDecode(raw);
      return const JsonEncoder.withIndent('  ').convert(parsed);
    } catch (_) {
      return raw;
    }
  }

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
            content: 'Applied code changes — passed both gates',
            timestamp: DateTime.now(),
          ));
        case PRefusal(refusal: final r):
          _codeError = '${r.gate}: ${r.msg}';
      }
    });
  }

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
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2E),
            border: Border(bottom: BorderSide(color: const Color(0xFF2A2A3E))),
          ),
          child: Row(
            children: [
              Icon(Icons.data_object_outlined, size: 14, color: fgMuted),
              const SizedBox(width: 6),
              Text('IR Source', style: TextStyle(color: fgMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
              Text(' • valoric.ir.json', style: TextStyle(color: fg, fontSize: 11.5, fontFamily: 'monospace')),
              const Spacer(),
              if (_codeError != null)
                Text(_codeError!, style: TextStyle(color: errorColor, fontSize: 11)),
              if (_codeError != null) const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  try {
                    final parsed = jsonDecode(_codeController.text);
                    setState(() {
                      _codeController.text = const JsonEncoder.withIndent('  ').convert(parsed);
                      _codeError = null;
                    });
                  } catch (_) {
                    setState(() => _codeError = 'Invalid JSON');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFF2A2A3E), borderRadius: BorderRadius.circular(4)),
                  child: Text('Format', style: TextStyle(color: fgMuted, fontSize: 11, fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: _applyCode,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4)),
                  child: const Text('Apply', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: TextField(
            controller: _codeController,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: fg, height: 1.5),
            decoration: InputDecoration(
              fillColor: const Color(0xFF1E1E2E),
              filled: true,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
              hintText: '{\n  "v": 0,\n  "cells": [...],\n  "edges": [...],\n  "root": {...}\n}',
              hintStyle: TextStyle(fontFamily: 'monospace', fontSize: 12, color: fgMuted.withValues(alpha: 0.4), height: 1.5),
            ),
            onChanged: (_) {
              if (_codeError != null) setState(() => _codeError = null);
            },
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// Top Bar — 48px, essential actions only
// ============================================================================
class _TopBar extends StatelessWidget {
  final GenerationStatus status;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenPalette;
  final VoidCallback? onExport;
  final VoidCallback? onExportDart;
  final VoidCallback? onExportProject;
  final VoidCallback onOpenTemplates;
  final int? balance;
  final bool creditsLoading;
  final bool isSignedIn;
  final bool isLiveGenerator;
  final bool isDragMode;
  final VoidCallback? onBuyCredits;
  final VoidCallback? onShowHistory;
  final VoidCallback? onSignIn;
  final VoidCallback onToggleMode;

  const _TopBar({
    required this.status,
    required this.isDark,
    required this.onToggleTheme,
    required this.onOpenPalette,
    this.onExport,
    this.onExportDart,
    this.onExportProject,
    required this.onOpenTemplates,
    this.balance,
    this.creditsLoading = false,
    this.isSignedIn = false,
    this.isLiveGenerator = false,
    this.isDragMode = true,
    this.onBuyCredits,
    this.onShowHistory,
    this.onSignIn,
    required this.onToggleMode,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;
    final isGenerating = status == GenerationStatus.generating;
    final hasApp = status == GenerationStatus.ready;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          // Brand
          SizedBox(
            width: 20,
            height: 20,
            child: CustomPaint(painter: _ValoricMark(color: accent, scale: 0.85)),
          ),
          const SizedBox(width: 10),
          Text(
            'Valoric',
            style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: -0.3),
          ),
          const SizedBox(width: 12),
          // View mode — drag (default) vs advanced IDE. Persists in-session.
          _modeChip('Drag', Icons.auto_awesome_outlined, isDragMode, fg, fgMuted, accent, border, () => onToggleMode()),
          const SizedBox(width: 4),
          _modeChip('Advanced', Icons.tune_outlined, !isDragMode, fg, fgMuted, accent, border, () => onToggleMode()),
          const SizedBox(width: 16),
          // Status indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _statusColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isGenerating)
                  SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: _statusColor),
                  )
                else
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(color: _statusColor, shape: BoxShape.circle),
                  ),
                const SizedBox(width: 6),
                Text(
                  _statusLabel,
                  style: TextStyle(color: _statusColor, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Theme toggle
          _iconButton(Icons.brightness_6_outlined, fgMuted, onToggleTheme),
          const SizedBox(width: 8),
          // Command palette
          _iconButton(Icons.search_outlined, fgMuted, onOpenPalette),
          const SizedBox(width: 8),
          // Templates
          _iconButton(Icons.dashboard_customize_outlined, fgMuted, onOpenTemplates),
          const SizedBox(width: 8),
          // Export
          if (hasApp)
            _iconButton(Icons.download_outlined, fgMuted, onExport),
          if (hasApp) const SizedBox(width: 8),
          // Export Dart
          if (hasApp)
            _iconButton(Icons.code_outlined, fgMuted, onExportDart),
          // Export full Flutter project (zip)
          if (hasApp)
            _iconButton(Icons.folder_zip_outlined, fgMuted, onExportProject),
          // Credit balance + buy button (live generator only).
          if (isLiveGenerator) ...[
            const SizedBox(width: 12),
            Container(
              width: 1,
              height: 20,
              color: border,
            ),
            const SizedBox(width: 12),
            if (isSignedIn)
              CreditBalanceWidget(
                balance: balance,
                loading: creditsLoading,
                onBuyCredits: onBuyCredits,
                onShowHistory: onShowHistory,
                onRefresh: onBuyCredits != null ? () {} : null,
              )
            else
              SizedBox(
                height: 28,
                child: OutlinedButton.icon(
                  onPressed: onSignIn,
                  icon: const Icon(Icons.login, size: 14),
                  label: const Text('Sign in'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: Size.zero,
                    textStyle: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Color get _statusColor {
    return switch (status) {
      GenerationStatus.idle => const Color(0xFF8E8E99),
      GenerationStatus.generating => const Color(0xFF5C7CFF),
      GenerationStatus.ready => const Color(0xFF34D399),
      GenerationStatus.refused => const Color(0xFFFF5C5C),
      GenerationStatus.error => const Color(0xFFFF5C5C),
    };
  }

  String get _statusLabel {
    return switch (status) {
      GenerationStatus.idle => 'Ready',
      GenerationStatus.generating => 'Generating',
      GenerationStatus.ready => 'Generated',
      GenerationStatus.refused => 'Refused',
      GenerationStatus.error => 'Error',
    };
  }

  Widget _iconButton(IconData icon, Color color, VoidCallback? onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  // A compact two-state chip (Drag | Advanced). [active] highlights the current
  // mode; either side toggles — the whole control is the mode switch.
  Widget _modeChip(String label, IconData icon, bool active, Color fg,
      Color fgMuted, Color accent, Color border, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: active ? accent.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
                color: active ? accent.withValues(alpha: 0.4) : border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: active ? accent : fgMuted),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      color: active ? accent : fgMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Left Panel — 200px, component library + properties (tabbed)
// ============================================================================
class _LeftPanel extends StatelessWidget {
  final String? selectedNodeId;
  final PApp? parsed;
  final ValueChanged<String?> onSelectNode;
  final void Function(String promptSnippet) onInsertComponent;
  final void Function(App) onReannotate;

  const _LeftPanel({
    required this.selectedNodeId,
    required this.parsed,
    required this.onSelectNode,
    required this.onInsertComponent,
    required this.onReannotate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      color: BuilderTheme.panelBgOf(context),
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabBar(
              labelColor: BuilderTheme.fgOf(context),
              unselectedLabelColor: BuilderTheme.fgMutedOf(context),
              indicatorColor: BuilderTheme.accent,
              labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(fontSize: 11),
              tabs: const [
                Tab(text: 'Components'),
                Tab(text: 'Properties'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ComponentLibraryPanel(onInsert: onInsertComponent),
                  PropertiesPanel(
                    selectedNodeId: selectedNodeId,
                    parsed: parsed,
                    onReannotate: onReannotate,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Bottom Bar — 24px, minimal status
// ============================================================================
class _BottomBar extends StatelessWidget {
  final String? selectedNodeId;
  final int evalCount;

  const _BottomBar({required this.selectedNodeId, required this.evalCount});

  @override
  Widget build(BuildContext context) {
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          // Live connection indicator
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFF059669),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'Live',
            style: TextStyle(color: fgFaint, fontSize: 10),
          ),
          const SizedBox(width: 12),
          Text(
            '$evalCount cells',
            style: TextStyle(color: fgFaint, fontSize: 10),
          ),
          const Spacer(),
          if (selectedNodeId != null)
            Text(
              'Selected: $selectedNodeId',
              style: TextStyle(color: fgFaint, fontSize: 10),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// Center Tab Strip — minimal, essential
// ============================================================================
class _CenterTabStrip extends StatelessWidget {
  final bool hasDocument;
  final bool showGraph;
  final bool showWeb;
  final bool showEditor;
  final bool showDashboard;
  final ValueChanged<bool> onToggle;
  final ValueChanged<bool> onToggleWeb;
  final ValueChanged<bool> onToggleEditor;
  final ValueChanged<bool> onToggleDashboard;
  final bool codeMode;
  final VoidCallback onToggleCodeMode;
  final DeviceFrame device;
  final ValueChanged<DeviceFrame> onDeviceChanged;

  const _CenterTabStrip({
    required this.hasDocument,
    required this.showGraph,
    required this.showWeb,
    required this.showEditor,
    required this.showDashboard,
    required this.onToggle,
    required this.onToggleWeb,
    required this.onToggleEditor,
    required this.onToggleDashboard,
    required this.codeMode,
    required this.onToggleCodeMode,
    required this.device,
    required this.onDeviceChanged,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: BuilderTheme.panelBgOf(context),
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const SizedBox(width: 8),
            _chip('Visual', Icons.visibility_outlined, !codeMode, fg, fgMuted, accent, border, onToggleCodeMode),
            _chip('Code', Icons.code_outlined, codeMode, fg, fgMuted, accent, accent, () {
              if (!codeMode) onToggleCodeMode();
            }),
            if (!codeMode) ...[
              const SizedBox(width: 8),
              _chip('Preview', Icons.play_circle_outlined, !showGraph && !showWeb && !showEditor && !showDashboard, fg, fgMuted, accent, border, () {
                onToggle(false);
                onToggleWeb(false);
                onToggleEditor(false);
                onToggleDashboard(false);
              }),

              // Inspection modes (Graph/Web/Editor/Dashboard) only once an app
              // exists to inspect — they'd otherwise collide with the empty
              // state's example-prompt chips (e.g. "Dashboard").
              if (hasDocument) ...[
                _chip('Graph', Icons.hub_outlined, showGraph, fg, fgMuted, accent, border, () => onToggle(true)),
                _chip('Web', Icons.language_outlined, showWeb, fg, fgMuted, accent, border, () => onToggleWeb(true)),
                _chip('Editor', Icons.account_tree_outlined, showEditor, fg, fgMuted, accent, border, () => onToggleEditor(true)),
                _chip('Overview', Icons.dashboard_outlined, showDashboard, fg, fgMuted, accent, border, () => onToggleDashboard(true)),
              ],
            ],
            const SizedBox(width: 8),
            // Device frame toggle — preview at the shape the app is meant for
            _deviceBtn(DeviceFrame.mobile, Icons.smartphone_outlined, fgMuted, accent, border),
            _deviceBtn(DeviceFrame.tablet, Icons.tablet_outlined, fgMuted, accent, border),
            _deviceBtn(DeviceFrame.desktop, Icons.desktop_windows_outlined, fgMuted, accent, border),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _deviceBtn(DeviceFrame frame, IconData icon, Color fgMuted, Color accent, Color border) {
    final active = device == frame;
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onDeviceChanged(frame),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: active ? accent.withValues(alpha: 0.4) : border),
            ),
            child: Icon(icon, size: 14, color: active ? accent : fgMuted),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, IconData icon, bool active, Color fg, Color fgMuted, Color accent, Color border, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: active ? accent.withValues(alpha: 0.4) : border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: active ? accent : fgMuted),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(color: active ? accent : fgMuted, fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// Intents
// ============================================================================
class _OpenPaletteIntent extends Intent {
  const _OpenPaletteIntent();
}

class _ExportHtmlIntent extends Intent {
  const _ExportHtmlIntent();
}

// ============================================================================
// Valoric Mark (shared painter)
// ============================================================================
class _ValoricMark extends CustomPainter {
  final Color color;
  final double scale;

  _ValoricMark({required this.color, this.scale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.42 * scale;

    final path = ui.Path();
    for (var i = 0; i < 6; i++) {
      final angle = (i * 60 - 90) * 3.14159 / 180;
      final hx = cx + r * _cos(angle);
      final hy = cy + r * _sin(angle);
      if (i == 0) {
        path.moveTo(hx, hy);
      } else {
        path.lineTo(hx, hy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    final vPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - r * 0.3, cy - r * 0.15), Offset(cx, cy + r * 0.35), vPaint);
    canvas.drawLine(Offset(cx, cy + r * 0.35), Offset(cx + r * 0.3, cy - r * 0.15), vPaint);
  }

  static double _cos(double rad) {
    const cosTable = [0.0, 0.866, 0.866, 0.0, -0.866, -0.866];
    final idx = ((rad + 10).round()) % 6;
    return cosTable[idx < 0 ? idx + 6 : idx];
  }

  static double _sin(double rad) {
    const sinTable = [-1.0, -0.5, 0.5, 1.0, 0.5, -0.5];
    final idx = ((rad + 10).round()) % 6;
    return sinTable[idx < 0 ? idx + 6 : idx];
  }

  @override
  bool shouldRepaint(covariant _ValoricMark oldDelegate) =>
      oldDelegate.color != color || oldDelegate.scale != scale;
}

// ============================================================================
// Generator resolution
// ============================================================================
Generator resolveGenerator({String? cerebrasKey, http.Client? client}) {
  if (cerebrasKey != null && cerebrasKey.isNotEmpty) {
    return CerebrasGenerator(apiKey: cerebrasKey, client: client);
  }
  return const EnhancedMockGenerator();
}
