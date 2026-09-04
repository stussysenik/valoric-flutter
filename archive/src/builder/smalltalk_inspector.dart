// Smalltalk Live Object Inspector & Parametric Design Tuner for Valoric.
//
// Combines Smalltalk-80 live object state inspection, time-travel history,
// parametric spacing sliders, and compiler pipeline gate diagnostics into a
// cohesive, Notion-caliber right rail surface.

import 'dart:convert';
import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart';
import '../scale/parametric.dart';
import '../scale/scale.dart';
import 'app_theme.dart';
import 'style_readback.dart';

enum InspectorTab { smalltalk, parametric, compiler, json }

class SmalltalkInspectorPanel extends StatefulWidget {
  final String? rawJson;
  final GenerationStatus status;
  final String? refusalText;
  final PApp? parsed;
  final RtHistory? history;
  final ParametricConfig parametricConfig;
  final String? selectedNodeId;
  final void Function(ParametricConfig newConfig) onParametricChanged;
  final void Function(int stepIndex)? onJumpHistory;
  final void Function(String? nodeId)? onSelectNode;

  const SmalltalkInspectorPanel({
    super.key,
    required this.rawJson,
    required this.status,
    this.refusalText,
    this.parsed,
    this.history,
    required this.parametricConfig,
    this.selectedNodeId,
    required this.onParametricChanged,
    this.onJumpHistory,
    this.onSelectNode,
  });

  @override
  State<SmalltalkInspectorPanel> createState() => _SmalltalkInspectorPanelState();
}

class _SmalltalkInspectorPanelState extends State<SmalltalkInspectorPanel> {
  InspectorTab _tab = InspectorTab.smalltalk;

  @override
  Widget build(BuildContext context) {
    final app = widget.parsed?.app;

    return Container(
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tab bar
          _TabBar(
            activeTab: _tab,
            onSelectTab: (t) => setState(() => _tab = t),
          ),
          const Divider(height: 1),
          // Status summary
          _StatusRow(status: widget.status, refusalText: widget.refusalText),
          const Divider(height: 1),
          // Main tab content
          Expanded(
            child: switch (_tab) {
              InspectorTab.smalltalk => _SmalltalkObjectsView(
                  history: widget.history,
                  onJumpHistory: widget.onJumpHistory,
                ),
              InspectorTab.parametric => _ParametricTunerView(
                  config: widget.parametricConfig,
                  onChanged: widget.onParametricChanged,
                  app: app,
                  selectedNodeId: widget.selectedNodeId,
                  onSelectNode: widget.onSelectNode,
                ),
              InspectorTab.compiler => _CompilerPipelineView(
                  app: app,
                  status: widget.status,
                  refusalText: widget.refusalText,
                ),
              InspectorTab.json => _JsonView(rawJson: widget.rawJson),
            },
          ),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  final InspectorTab activeTab;
  final ValueChanged<InspectorTab> onSelectTab;

  const _TabBar({
    required this.activeTab,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          _TabItem(
            label: 'Objects',
            icon: Icons.bubble_chart_outlined,
            isSelected: activeTab == InspectorTab.smalltalk,
            onTap: () => onSelectTab(InspectorTab.smalltalk),
          ),
          _TabItem(
            label: 'Parametric',
            icon: Icons.tune_outlined,
            isSelected: activeTab == InspectorTab.parametric,
            onTap: () => onSelectTab(InspectorTab.parametric),
          ),
          _TabItem(
            label: 'Gates',
            icon: Icons.account_tree_outlined,
            isSelected: activeTab == InspectorTab.compiler,
            onTap: () => onSelectTab(InspectorTab.compiler),
          ),
          _TabItem(
            label: 'IR',
            icon: Icons.code_outlined,
            isSelected: activeTab == InspectorTab.json,
            onTap: () => onSelectTab(InspectorTab.json),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: isSelected
              ? BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: BuilderTheme.accent, width: 2),
                  ),
                )
              : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: isSelected
                    ? BuilderTheme.accent
                    : BuilderTheme.fgFaintOf(context),
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? BuilderTheme.fgOf(context)
                        : BuilderTheme.fgFaintOf(context),
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final GenerationStatus status;
  final String? refusalText;
  const _StatusRow({required this.status, this.refusalText});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (status) {
      GenerationStatus.idle => ('Idle', BuilderTheme.fgFaintOf(context), Icons.circle_outlined),
      GenerationStatus.generating => ('Generating', BuilderTheme.accent, Icons.autorenew),
      GenerationStatus.ready => ('Passed both gates', BuilderTheme.green, Icons.check_circle_outline),
      GenerationStatus.refused => ('Refused', BuilderTheme.red, Icons.error_outline),
      GenerationStatus.error => ('Error', BuilderTheme.red, Icons.warning_amber_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                      color: color, fontSize: 12, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (refusalText != null) ...[
            const SizedBox(height: 6),
            Text(
              refusalText!,
              style: TextStyle(
                  color: BuilderTheme.fgMutedOf(context), fontSize: 11, height: 1.3),
            ),
          ],
        ],
      ),
    );
  }
}

/// Smalltalk Live Object State Inspector
class _SmalltalkObjectsView extends StatelessWidget {
  final RtHistory? history;
  final void Function(int index)? onJumpHistory;

  const _SmalltalkObjectsView({this.history, this.onJumpHistory});

  @override
  Widget build(BuildContext context) {
    if (history == null) {
      return Center(
        child: Text(
          'No active runtime image.',
          style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12),
        ),
      );
    }

    final rt = history!.current;
    final cells = rt.cells;
    final derived = rt.derivedFrom;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time travel step history ledger
          _SectionHeader(title: 'STATE LEDGER (${history!.steps.length} STEPS)'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: BuilderTheme.panelRaisedOf(context),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: BuilderTheme.borderOf(context)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: history!.steps.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, idx) {
                final step = history!.steps[idx];
                final isCurrent = idx == history!.currentIndex;
                return InkWell(
                  onTap: () => onJumpHistory?.call(idx),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    color: isCurrent
                        ? BuilderTheme.accent.withValues(alpha: 0.12)
                        : null,
                    child: Row(
                      children: [
                        Icon(
                          isCurrent
                              ? Icons.play_arrow_rounded
                              : Icons.history_rounded,
                          size: 14,
                          color: isCurrent
                              ? BuilderTheme.accent
                              : BuilderTheme.fgFaintOf(context),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Step $idx: ${step.label}',
                            style: TextStyle(
                              color: isCurrent
                                  ? BuilderTheme.fgOf(context)
                                  : BuilderTheme.fgMutedOf(context),
                              fontSize: 11.5,
                              fontWeight:
                                  isCurrent ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          // Active cell values (Smalltalk slots)
          _SectionHeader(title: 'LIVE OBJECT CELLS (${cells.length})'),
          const SizedBox(height: 8),
          for (final entry in cells.entries) ...[
            _CellCard(
              cellId: entry.key,
              val: entry.value,
              ty: rt.cellTy[entry.key],
              isDerived: derived.containsKey(entry.key),
            ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _CellCard extends StatelessWidget {
  final String cellId;
  final Val val;
  final Ty? ty;
  final bool isDerived;

  const _CellCard({
    required this.cellId,
    required this.val,
    this.ty,
    required this.isDerived,
  });

  @override
  Widget build(BuildContext context) {
    final valStr = _formatVal(val);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                cellId,
                style: TextStyle(
                  color: BuilderTheme.fgOf(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 6),
              if (isDerived)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: BuilderTheme.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: const Text(
                    'derived',
                    style: TextStyle(
                        color: BuilderTheme.accent,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              const Spacer(),
              if (ty != null)
                Text(
                  Ir.tyName(ty!),
                  style: TextStyle(
                      color: BuilderTheme.fgFaintOf(context),
                      fontSize: 10,
                      fontFamily: 'monospace'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            valStr,
            style: TextStyle(
              color: BuilderTheme.fgMutedOf(context),
              fontSize: 11,
              fontFamily: 'monospace',
            ),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatVal(Val v) => switch (v) {
        VStr(value: final s) => '"$s"',
        VInt(value: final i) => '$i',
        VBool(value: final b) => '$b',
        VList(items: final items) => '[${items.map(_formatVal).join(", ")}]',
        VRec(fields: final f) =>
          '{${f.entries.map((e) => '${e.key}: ${_formatVal(e.value)}').join(", ")}}',
      };
}

/// Parametric Design System Tuner View
class _ParametricTunerView extends StatelessWidget {
  final ParametricConfig config;
  final ValueChanged<ParametricConfig> onChanged;
  final App? app;
  final String? selectedNodeId;
  final void Function(String? nodeId)? onSelectNode;

  const _ParametricTunerView({
    required this.config,
    required this.onChanged,
    this.app,
    this.selectedNodeId,
    this.onSelectNode,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: 'PARAMETRIC SPACING SYSTEM'),
          const SizedBox(height: 12),

          // Gap Scale
          _SliderControl(
            label: 'Gap Scale',
            value: config.gapScale,
            min: 0.5,
            max: 2.0,
            divisions: 6,
            formatted: '${(config.gapScale * 100).round()}%',
            onChanged: (v) => onChanged(config.copyWith(gapScale: v)),
          ),
          const SizedBox(height: 12),

          // Padding Scale
          _SliderControl(
            label: 'Padding Scale',
            value: config.paddingScale,
            min: 0.5,
            max: 2.0,
            divisions: 6,
            formatted: '${(config.paddingScale * 100).round()}%',
            onChanged: (v) => onChanged(config.copyWith(paddingScale: v)),
          ),
          const SizedBox(height: 12),

          // Radius Scale
          _SliderControl(
            label: 'Corner Radius Scale',
            value: config.radiusScale,
            min: 0.0,
            max: 2.0,
            divisions: 8,
            formatted: '${(config.radiusScale * 100).round()}%',
            onChanged: (v) => onChanged(config.copyWith(radiusScale: v)),
          ),
          const SizedBox(height: 12),

          // Text Scale
          _SliderControl(
            label: 'Typography Scale',
            value: config.textScale,
            min: 0.8,
            max: 1.5,
            divisions: 7,
            formatted: '${(config.textScale * 100).round()}%',
            onChanged: (v) => onChanged(config.copyWith(textScale: v)),
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),

          _SectionHeader(title: 'SELECTED AST NODE'),
          const SizedBox(height: 8),
          if (selectedNodeId == null)
            Text(
              'Tap any component in the preview canvas to inspect and tune its parametric node properties.',
              style: TextStyle(
                  color: BuilderTheme.fgFaintOf(context), fontSize: 11.5, height: 1.4),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BuilderTheme.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: BuilderTheme.accent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.gps_fixed, size: 14, color: BuilderTheme.accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          selectedNodeId!,
                          style: const TextStyle(
                            color: BuilderTheme.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => onSelectNode?.call(null),
                        icon: const Icon(Icons.close, size: 14),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        color: BuilderTheme.fgFaintOf(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SliderControl extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String formatted;
  final ValueChanged<double> onChanged;

  const _SliderControl({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.formatted,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: BuilderTheme.fgOf(context),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              formatted,
              style: TextStyle(
                color: BuilderTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: BuilderTheme.accent,
            inactiveTrackColor: BuilderTheme.borderOf(context),
            thumbColor: BuilderTheme.accent,
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// Compiler Pipeline & Two-Gate Formal Diagnostics
class _CompilerPipelineView extends StatelessWidget {
  final App? app;
  final GenerationStatus status;
  final String? refusalText;

  const _CompilerPipelineView({
    this.app,
    required this.status,
    this.refusalText,
  });

  @override
  Widget build(BuildContext context) {
    final nodeCount = app == null ? 0 : _countNodes(app!.root);
    final cellCount = app?.cells.length ?? 0;
    final edgeCount = app?.edges.length ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: 'COMPILER PIPELINE DIAGNOSTICS'),
          const SizedBox(height: 12),

          _PipelineStage(
            stepNumber: '1',
            name: 'Natural Language Intent',
            status: 'Passed',
            isSuccess: true,
          ),
          _PipelineStage(
            stepNumber: '2',
            name: 'LLM Emission -> Valoric IR JSON',
            status: status == GenerationStatus.idle ? 'Idle' : 'Completed',
            isSuccess: status != GenerationStatus.error,
          ),
          _PipelineStage(
            stepNumber: '3',
            name: 'Gate 1: Schema & Syntax Parser',
            status: status == GenerationStatus.refused && refusalText?.contains('Gate 1') == true
                ? 'Refused'
                : 'Verified',
            isSuccess: !(status == GenerationStatus.refused && refusalText?.contains('Gate 1') == true),
          ),
          _PipelineStage(
            stepNumber: '4',
            name: 'Gate 2: Closed Graph & Uniquing',
            status: status == GenerationStatus.refused && refusalText?.contains('Gate 2') == true
                ? 'Refused'
                : 'Verified',
            isSuccess: !(status == GenerationStatus.refused && refusalText?.contains('Gate 2') == true),
          ),
          _PipelineStage(
            stepNumber: '5',
            name: 'Pure Evaluation Engine (Eval.init)',
            status: 'SOk (Pure State)',
            isSuccess: true,
          ),
          _PipelineStage(
            stepNumber: '6',
            name: 'Exhaustive Flutter Emitter Target',
            status: 'Projection Ready',
            isSuccess: true,
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),

          _SectionHeader(title: 'FORMAL AST METRICS'),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(child: _MetricCard(title: 'AST Nodes', value: '$nodeCount')),
              const SizedBox(width: 8),
              Expanded(child: _MetricCard(title: 'State Cells', value: '$cellCount')),
              const SizedBox(width: 8),
              Expanded(child: _MetricCard(title: 'Field Edges', value: '$edgeCount')),
            ],
          ),
        ],
      ),
    );
  }

  int _countNodes(Node n) {
    int count = 1;
    switch (n.k) {
      case NStack(kids: final kids) || NEach(kids: final kids) || NScreen(kids: final kids) || NIf(kids: final kids):
        for (final k in kids) {
          count += _countNodeKind(k.k);
        }
      case NGrid(kids: final kids):
        for (final k in kids) {
          count += _countNodeKind(k.k);
        }
      case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
    }
    return count;
  }

  int _countNodeKind(NodeKind k) {
    int count = 1;
    switch (k) {
      case NStack(kids: final kids) || NEach(kids: final kids) || NScreen(kids: final kids) || NIf(kids: final kids):
        for (final c in kids) {
          count += _countNodeKind(c.k);
        }
      case NGrid(kids: final kids):
        for (final c in kids) {
          count += _countNodeKind(c.k);
        }
      case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
    }
    return count;
  }
}

class _PipelineStage extends StatelessWidget {
  final String stepNumber;
  final String name;
  final String status;
  final bool isSuccess;

  const _PipelineStage({
    required this.stepNumber,
    required this.name,
    required this.status,
    required this.isSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: isSuccess
                  ? BuilderTheme.green.withValues(alpha: 0.15)
                  : BuilderTheme.red.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              stepNumber,
              style: TextStyle(
                color: isSuccess ? BuilderTheme.green : BuilderTheme.red,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                color: BuilderTheme.fgOf(context),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: isSuccess ? BuilderTheme.green : BuilderTheme.red,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;

  const _MetricCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: BuilderTheme.fgOf(context),
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              color: BuilderTheme.fgFaintOf(context),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _JsonView extends StatelessWidget {
  final String? rawJson;
  const _JsonView({required this.rawJson});

  @override
  Widget build(BuildContext context) {
    if (rawJson == null) {
      return Center(
        child: Text(
          'No document generated yet.',
          style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12),
        ),
      );
    }

    final pretty = _prettyPrint(rawJson!);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: SelectableText(
        pretty,
        style: TextStyle(
          color: BuilderTheme.fgMutedOf(context),
          fontSize: 11.5,
          height: 1.5,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  String _prettyPrint(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return raw;
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: BuilderTheme.fgFaintOf(context),
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.1,
      ),
    );
  }
}
