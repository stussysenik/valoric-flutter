// The minimal product surface — the pipeline.
//
//   prompt → generate → live preview → time-travel → export
//
// State is immutable data; the widget is a pure projection of it. The generator
// is injected (mock offline by default, Cerebras via --dart-define at launch).
// Every interaction in the live preview folds into an [RtHistory] ledger, so the
// whole session is a queryable dataset and time-travel is just moving a cursor.
//
// Nothing here depends on the builder chrome (inspector, properties, sign-in,
// dashboard) — that was surface coupling, now archived. The render target
// ([ValoricApp]) depends only on the kernel, so this screen is honest: it does
// exactly what it shows, the pipeline and nothing else.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../billing/billing_client.dart';
import '../billing/credit_store.dart';
import '../billing/credits_chip.dart';
import '../billing/license.dart';
import '../billing/pricing_sheet.dart';
import '../emit/emit.dart';
import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'project_export.dart';
import 'templates.dart';

/// Immutable pipeline state. The widget rebuilds from this; nothing mutates in
/// place. A fresh [PipelineState] (the default) is the idle, empty stage.
class PipelineState {
  final GenerationStatus status;
  final String prompt;
  final App? app;
  final RtHistory? history;
  final String? error;

  const PipelineState({
    this.status = GenerationStatus.idle,
    this.prompt = '',
    this.app,
    this.history,
    this.error,
  });

  /// Update the fields that change; the rest carry forward. Note [error] falls
  /// back to the current value — to *clear* it, construct a fresh state.
  PipelineState copyWith({
    GenerationStatus? status,
    String? prompt,
    App? app,
    RtHistory? history,
    String? error,
  }) {
    return PipelineState(
      status: status ?? this.status,
      prompt: prompt ?? this.prompt,
      app: app ?? this.app,
      history: history ?? this.history,
      error: error ?? this.error,
    );
  }

  bool get hasApp => app != null;
  bool get canUndo => history?.canUndo ?? false;
  bool get canRedo => history?.canRedo ?? false;
  int get stepIndex => history?.currentIndex ?? 0;
  int get stepCount => history?.steps.length ?? 0;
}

/// The pipeline screen. Owns generation + the time-travel ledger; the live
/// preview is a *controlled* [ValoricApp] so every press/edit/teleport folds
/// into the ledger instead of mutating hidden state.
class BuilderScreen extends StatefulWidget {
  final Generator generator;
  final String? initialPrompt;
  final BillingClient? billingClient;
  final CreditStore? creditStore;

  const BuilderScreen({
    super.key,
    required this.generator,
    this.initialPrompt,
    this.billingClient,
    this.creditStore,
  });

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  PipelineState _state = const PipelineState();
  final TextEditingController _prompt = TextEditingController();
  final FocusNode _promptFocus = FocusNode();
  String? _licenseKey;
  CreditBalance? _balance;

  @override
  void initState() {
    super.initState();
    if (widget.initialPrompt != null) _prompt.text = widget.initialPrompt!;
    _restoreOnLaunch();
  }

  Future<void> _restoreOnLaunch() async {
    final store = widget.creditStore;
    final client = widget.billingClient;
    if (store == null || client == null) return;
    try {
      final key = await store.read();
      if (key == null || !LicenseKey.isValid(key)) return;
      final balance = await client.balance(key);
      if (mounted) {
        setState(() {
          _licenseKey = key;
          _balance = balance;
        });
      }
    } on BillingFailure {
      // A stale or offline key simply leaves the chip in free mode.
    }
  }

  /// Spends one credit only after a document parsed. A refusal costs nothing.
  Future<bool> _charge() async {
    final client = widget.billingClient;
    final key = _licenseKey;
    if (client == null || key == null) return true;
    try {
      final remaining = await client.consume(key);
      if (mounted) {
        setState(() => _balance = CreditBalance(
              remaining: remaining,
              status: LicenseStatus.active,
            ));
      }
      return true;
    } on InsufficientCredits {
      await _openPricing();
      return false;
    } on BillingFailure catch (failure) {
      if (mounted) {
        setState(() => _state = PipelineState(
              status: GenerationStatus.error,
              prompt: _state.prompt,
              error: failure.message,
            ));
      }
      return false;
    }
  }

  Future<void> _openPricing() async {
    final client = widget.billingClient;
    if (client == null) return;
    await showPricingSheet(
      context,
      client: client,
      onRestored: (key) async {
        final balance = await client.balance(key);
        await widget.creditStore?.write(key);
        if (mounted) {
          setState(() {
            _licenseKey = key;
            _balance = balance;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _prompt.dispose();
    _promptFocus.dispose();
    super.dispose();
  }

  /// prompt → generate → parse → initial runtime → ledger. On success the stage
  /// flips to the live preview; on refusal or error the stage shows why.
  Future<void> _generate() async {
    final text = _prompt.text.trim();
    if (text.isEmpty) return;

    // Fresh stage for a new generation — clears any prior app/error/ledger.
    setState(() => _state = PipelineState(status: GenerationStatus.generating, prompt: text));

    try {
      final gen = await widget.generator.generate(Prompt(text));
      final parsed = parseApp(gen.json);
      switch (parsed) {
        case PApp(app: final app):
          if (!await _charge()) return;
          final rt = Eval.init(app);
          final history = RtHistory.initial(rt);
          setState(() => _state = PipelineState(
                status: GenerationStatus.ready,
                prompt: text,
                app: app,
                history: history,
              ));
        case PRefusal(refusal: final r):
          setState(() => _state = PipelineState(
                status: GenerationStatus.refused,
                prompt: text,
                error: 'Gate ${r.gate.name} at "${r.path}": ${r.msg}',
              ));
      }
    } on GenerationException catch (e) {
      setState(() => _state = PipelineState(
            status: GenerationStatus.error,
            prompt: text,
            error: e.why,
          ));
    } catch (e) {
      setState(() => _state = PipelineState(
            status: GenerationStatus.error,
            prompt: text,
            error: e.toString(),
          ));
    }
  }

  /// The controlled preview's step callback. A successful interaction appends a
  /// labeled snapshot to the ledger; a refusal is an honest no-op (never a
  /// crash). Moving the cursor is what makes the ledger data-first.
  void _onStepped(DevEvent event, Stepped stepped) {
    final history = _state.history;
    if (history == null) return;
    switch (stepped) {
      case SOk(rt: final next):
        setState(() => _state = _state.copyWith(
              history: history.push(_labelFor(event), next, event: event),
            ));
      case SRefusal():
        // Honest: a refused interaction leaves the last good state standing.
        break;
    }
  }

  String _labelFor(DevEvent e) => switch (e) {
        DevPressed(:final label) => 'Pressed "$label"',
        DevEdited(:final text) => 'Edited "$text"',
        DevTeleported(:final viewId) => 'To "$viewId"',
        _ => 'Step',
      };

  void _undo() => setState(() => _state = _state.copyWith(history: _state.history!.undo()));
  void _redo() => setState(() => _state = _state.copyWith(history: _state.history!.redo()));
  void _jumpTo(int index) =>
      setState(() => _state = _state.copyWith(history: _state.history!.jumpTo(index)));

  void _export() {
    final app = _state.app;
    if (app != null) ProjectExport.downloadZip(app);
  }

  /// A template is a finished app, already correct by construction. Loading one
  /// bypasses generation entirely, so it costs no credit. The prompt is placed
  /// in the rail so the buyer can edit it and make the app their own.
  void _loadTemplate(AppTemplate template) {
    final app = template.appBuilder();
    _prompt.text = template.prompt;
    setState(() => _state = PipelineState(
          status: GenerationStatus.ready,
          prompt: template.prompt,
          app: app,
          history: RtHistory.initial(Eval.init(app)),
        ));
  }

  IconData _iconFor(TemplateCategory category) => switch (category) {
        TemplateCategory.business => Icons.analytics_outlined,
        TemplateCategory.productivity => Icons.checklist_outlined,
        TemplateCategory.social => Icons.people_outline,
        TemplateCategory.commerce => Icons.shopping_bag_outlined,
        TemplateCategory.lifestyle => Icons.auto_awesome_outlined,
      };

  /// The idle surface is a gallery, not an empty box. Pick-up-and-play: the
  /// first meaningful action needs no instruction, no account, and no prompt.
  Widget _templateGallery() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 900 ? 3 : width >= 560 ? 2 : 1;
        final cardWidth = (width - 40 - 12 * (cols - 1)) / cols;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Start from a template',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text('Free. Open one, play with it, then edit the prompt to make it yours.'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final template in templateGallery)
                    SizedBox(
                      width: cardWidth,
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _loadTemplate(template),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(_iconFor(template.category), size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        template.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  template.category.label.toUpperCase(),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  template.description,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Valoric'),
        actions: [
          if (_state.hasApp)
            IconButton(
              icon: const Icon(Icons.grid_view_outlined),
              tooltip: 'Templates',
              onPressed: () => setState(() => _state = const PipelineState()),
            ),
          if (widget.billingClient != null)
            CreditsChip(balance: _balance, onBuy: _openPricing),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export project',
            onPressed: _state.hasApp ? _export : null,
          ),
        ],
      ),
      body: Column(
        children: [
          _promptRow(),
          const Divider(height: 1),
          Expanded(child: _stage()),
          if (_state.history != null) _timeTravelBar(),
        ],
      ),
    );
  }

  Widget _promptRow() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _prompt,
              focusNode: _promptFocus,
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _generate(),
              decoration: const InputDecoration(
                hintText: 'Describe the app you want…',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: _state.status == GenerationStatus.generating ? null : _generate,
            icon: _state.status == GenerationStatus.generating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.auto_awesome),
            label: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  Widget _stage() {
    switch (_state.status) {
      case GenerationStatus.idle:
        return _templateGallery();
      case GenerationStatus.generating:
        return _centered(Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generating…'),
          ],
        ));
      case GenerationStatus.ready:
        // Controlled: the ledger owns the runtime, so every interaction is
        // recorded. A fresh key resets the preview when a new app generates.
        // The frame gives the preview a bounded surface on a wide screen —
        // without it the generated app hugs the top-left corner.
        return Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ValoricApp(
                    key: ValueKey(_state.app),
                    app: _state.app!,
                    rt: _state.history!.current,
                    onStepped: _onStepped,
                  ),
                ),
              ),
            ),
          ),
        );
      case GenerationStatus.refused:
      case GenerationStatus.error:
        return _centered(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 40, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(_state.error ?? 'Generation failed.', textAlign: TextAlign.center),
          ],
        ));
    }
  }

  Widget _timeTravelBar() {
    final count = _state.stepCount;
    final index = _state.stepIndex;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.undo),
              tooltip: 'Undo',
              onPressed: _state.canUndo ? _undo : null,
            ),
            IconButton(
              icon: const Icon(Icons.redo),
              tooltip: 'Redo',
              onPressed: _state.canRedo ? _redo : null,
            ),
            Expanded(
              child: Slider(
                value: index.toDouble(),
                min: 0,
                max: (count - 1).toDouble(),
                divisions: count > 1 ? count - 1 : null,
                label: '${index + 1}',
                onChanged: count > 1 ? (v) => _jumpTo(v.round()) : null,
              ),
            ),
            Text('${index + 1} / $count'),
          ],
        ),
      ),
    );
  }

  Widget _centered(Widget child) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: DefaultTextStyle(
            style: Theme.of(context).textTheme.bodyLarge!,
            child: child,
          ),
        ),
      );
}
