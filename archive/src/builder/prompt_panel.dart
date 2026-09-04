// The left rail — where the sentence goes in. A growing textarea, the Generate
// button, and a short history of past prompts you can re-roll. Stateless: it
// reports edits and submissions up to the screen, which owns the generator.

import 'package:flutter/material.dart';

import '../ai/generator.dart';
import 'app_theme.dart';

class PromptPanel extends StatefulWidget {
  final TextEditingController controller;
  final GenerationStatus status;
  final List<String> history;
  final ValueChanged<String> onChanged;
  final VoidCallback onGenerate;
  final ValueChanged<String> onPickHistory;

  const PromptPanel({
    super.key,
    required this.controller,
    required this.status,
    required this.history,
    required this.onChanged,
    required this.onGenerate,
    required this.onPickHistory,
  });

  @override
  State<PromptPanel> createState() => _PromptPanelState();
}

class _PromptPanelState extends State<PromptPanel> {
  @override
  Widget build(BuildContext context) {
    final generating = widget.status == GenerationStatus.generating;

    return Container(
      color: BuilderTheme.panelBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            title: 'Prompt',
            trailing: _StatusPill(status: widget.status),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: widget.controller,
                onChanged: widget.onChanged,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(
                    color: BuilderTheme.fg, fontSize: 14, height: 1.5),
                decoration: const InputDecoration(
                  hintText:
                      'Describe the app you want — e.g. "a landing page for a '
                      'note-taking app with a pricing table".',
                  hintStyle: TextStyle(color: BuilderTheme.fgFaint, height: 1.5),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: FilledButton.icon(
              onPressed: generating ? null : widget.onGenerate,
              icon: generating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome, size: 18),
              label: Text(generating ? 'Generating…' : 'Generate'),
              style: FilledButton.styleFrom(
                backgroundColor: BuilderTheme.accent,
                disabledBackgroundColor: BuilderTheme.accentMuted,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                textStyle: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (widget.history.isNotEmpty) ...[
            const Divider(height: 1),
            _Header(title: 'History'),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: widget.history.length,
                itemBuilder: (context, i) {
                  final prompt = widget.history[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    child: InkWell(
                      onTap: () => widget.onPickHistory(prompt),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 9),
                        child: Text(
                          prompt,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: BuilderTheme.fgMuted, fontSize: 13),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _Header({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                color: BuilderTheme.fgFaint,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.1,
              ),
            ),
          ),
          if (trailing != null) ...[trailing],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final GenerationStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      GenerationStatus.idle => ('ready', BuilderTheme.fgFaint),
      GenerationStatus.generating => ('generating', BuilderTheme.accent),
      GenerationStatus.ready => ('ready', BuilderTheme.green),
      GenerationStatus.refused => ('refused', BuilderTheme.red),
      GenerationStatus.error => ('error', BuilderTheme.red),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

