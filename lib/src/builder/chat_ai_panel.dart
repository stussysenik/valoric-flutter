// The Chat AI panel — conversational interface for the generator.
//
// This is where the sentence goes in and the conversation with the AI happens.
// It replaces the old single-line prompt in the bottom panel with a full chat:
//   • Message history (user prompts + assistant responses)
//   • Generation status indicators (parsing, gate-checking, rendering)
//   • Refusal surfaces (when a gate rejects the IR)
//   • Diff summaries (what changed between this generation and the last)
//   • A growing textarea input with send button
//
// The panel is a pure projection: it reports submissions up to the parent,
// which owns the generator seam and the conversation history.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import '../eval/history.dart';
import 'app_theme.dart';
import 'shimmer.dart';

/// One message in the conversation. Role is 'user' | 'assistant' | 'system'.
class ChatMessage {
  final String role;
  final String content;
  final DateTime timestamp;
  final bool isGenerating;
  final String? refusalText;
  final int? cellCount;
  final int? nodeCount;
  final List<String>? diffSummary;

  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isGenerating = false,
    this.refusalText,
    this.cellCount,
    this.nodeCount,
    this.diffSummary,
  });

  ChatMessage copyWith({
    String? role,
    String? content,
    DateTime? timestamp,
    bool? isGenerating,
    String? refusalText,
    int? cellCount,
    int? nodeCount,
    List<String>? diffSummary,
  }) =>
      ChatMessage(
        role: role ?? this.role,
        content: content ?? this.content,
        timestamp: timestamp ?? this.timestamp,
        isGenerating: isGenerating ?? this.isGenerating,
        refusalText: refusalText ?? this.refusalText,
        cellCount: cellCount ?? this.cellCount,
        nodeCount: nodeCount ?? this.nodeCount,
        diffSummary: diffSummary ?? this.diffSummary,
      );
}

class ChatAIPanel extends StatefulWidget {
  final List<ChatMessage> messages;
  final TextEditingController promptController;
  final VoidCallback onGenerate;
  final GenerationStatus status;
  final RtHistory? history;
  final String? refusalText;

  const ChatAIPanel({
    super.key,
    required this.messages,
    required this.promptController,
    required this.onGenerate,
    required this.status,
    this.history,
    this.refusalText,
  });

  @override
  State<ChatAIPanel> createState() => _ChatAIPanelState();
}

class _ChatAIPanelState extends State<ChatAIPanel> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant ChatAIPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.messages.length != oldWidget.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;
    final generating = widget.status == GenerationStatus.generating;

    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: BuilderTheme.panelBgOf(context),
        border: Border(left: BorderSide(color: border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ─────────────────────────────────────────────────────
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome, size: 16, color: accent),
                const SizedBox(width: 8),
                Text(
                  'AI Assistant',
                  style: TextStyle(
                    color: fg,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E7FF).withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                        color: BuilderTheme.accent.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    'v0',
                    style: TextStyle(
                      color: BuilderTheme.accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const Spacer(),
                if (generating)
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accent,
                    ),
                  ),
                if (!generating && widget.history != null)
                  Text(
                    '${widget.history!.steps.length} steps',
                    style: TextStyle(color: fgFaint, fontSize: 10),
                  ),
              ],
            ),
          ),

          // ── Messages ───────────────────────────────────────────────────
          Expanded(
            child: widget.messages.isEmpty
                ? _emptyState(context, fgMuted, fgFaint, accent)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    itemCount: widget.messages.length,
                    itemBuilder: (context, i) =>
                        _messageBubble(context, widget.messages[i]),
                  ),
          ),

          // ── Input ──────────────────────────────────────────────────────
          const Divider(height: 1),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 10),
            color: BuilderTheme.panelRaisedOf(context),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.promptController,
                    onSubmitted: (_) => widget.onGenerate(),
                    maxLines: 5,
                    minLines: 1,
                    style: TextStyle(color: fg, fontSize: 13, height: 1.4),
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: accent),
                      ),
                      hintText: generating
                          ? 'generating…'
                          : 'Describe the app or changes…',
                      hintStyle:
                          TextStyle(color: fgMuted, fontSize: 13),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: generating
                      ? fgMuted.withValues(alpha: 0.12)
                      : accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: generating ? null : widget.onGenerate,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: generating
                              ? border
                              : accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: generating
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: fgMuted,
                              ),
                            )
                          : Icon(Icons.arrow_upward_rounded,
                              size: 18, color: accent),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(
      BuildContext context, Color fgMuted, Color fgFaint, Color accent) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 32, color: fgFaint),
            const SizedBox(height: 12),
            Text(
              'Describe the app you want to build',
              style: TextStyle(
                color: fgMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Be specific — mention screens, data, '
              'interactions, and features. The more detail, '
              'the richer the app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: fgFaint, fontSize: 11.5, height: 1.4),
            ),
            const SizedBox(height: 16),
            // Example chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _exampleChip('Todo app', accent, fgMuted),
                _exampleChip('Kanban board', accent, fgMuted),
                _exampleChip('Landing page', accent, fgMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _exampleChip(String label, Color accent, Color fgMuted) {
    return Material(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          widget.promptController.text = 'A $label with:';
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _messageBubble(BuildContext context, ChatMessage msg) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;

    if (msg.role == 'user') {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Text(
            msg.content,
            style: TextStyle(color: fg, fontSize: 12.5, height: 1.4),
          ),
        ),
      );
    }

    // Assistant / system message
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                msg.role == 'system'
                    ? Icons.info_outline
                    : Icons.auto_awesome,
                size: 13,
                color: msg.role == 'system' ? fgMuted : accent,
              ),
              const SizedBox(width: 6),
              Text(
                msg.role == 'system' ? 'System' : 'Assistant',
                style: TextStyle(
                  color: msg.role == 'system' ? fgMuted : accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                _formatTime(msg.timestamp),
                style: TextStyle(color: fgFaint, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (msg.isGenerating)
            // A skeleton previewing the shape of the reply — a title line +
            // a couple of body lines — under a sweep. Honest about the wait.
            Shimmer(
              baseColor: BuilderTheme.panelRaisedOf(context),
              highlightColor: Colors.white.withValues(alpha: 0.22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBlock(
                    width: 120,
                    height: 12,
                    radius: 6,
                    color: BuilderTheme.panelRaisedOf(context),
                  ),
                  const SizedBox(height: 6),
                  ShimmerBlock(
                    width: 220,
                    height: 10,
                    radius: 6,
                    color: BuilderTheme.panelRaisedOf(context),
                  ),
                  const SizedBox(height: 6),
                  ShimmerBlock(
                    width: 160,
                    height: 10,
                    radius: 6,
                    color: BuilderTheme.panelRaisedOf(context),
                  ),
                ],
              ),
            )
          else
            Text(
              msg.content,
              style: TextStyle(
                  color: fg, fontSize: 12.5, height: 1.45),
            ),
          // Stats line
          if (msg.cellCount != null && msg.nodeCount != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                _statChip('${msg.cellCount} cells', BuilderTheme.accent),
                const SizedBox(width: 6),
                _statChip('${msg.nodeCount} nodes', BuilderTheme.green),
              ],
            ),
          ],
          // Diff summary
          if (msg.diffSummary != null &&
              msg.diffSummary!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: BuilderTheme.panelRaisedOf(context),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.compare_arrows,
                          size: 11, color: fgMuted),
                      const SizedBox(width: 4),
                      Text('Changes',
                          style: TextStyle(
                              color: fgMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...msg.diffSummary!.map((d) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(d,
                            style: TextStyle(
                                color: fg, fontSize: 11, height: 1.3)),
                      )),
                ],
              ),
            ),
          ],
          // Refusal
          if (msg.refusalText != null) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: BuilderTheme.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: BuilderTheme.red.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline,
                      size: 12, color: BuilderTheme.red),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      msg.refusalText!,
                      style: TextStyle(
                          color: BuilderTheme.red, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${dt.month}/${dt.day}';
  }
}
