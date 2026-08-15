// The custom prompt screen — the freeform path for describing an app.
//
// Design: Minimalist essentialist B2B aesthetic. One large, calm input area.
// No clutter. Every element earns its place. 60/30/10 color rule applied
// rigorously. The feel is trustworthy, professional, reliable — like a
// precision tool, not a toy.

import 'package:flutter/material.dart';

import 'app_theme.dart';

typedef OnGenerate = void Function(String synthesizedPrompt);

class CustomPromptScreen extends StatefulWidget {
  final OnGenerate onGenerate;

  const CustomPromptScreen({super.key, required this.onGenerate});

  @override
  State<CustomPromptScreen> createState() => _CustomPromptScreenState();
}

class _CustomPromptScreenState extends State<CustomPromptScreen> {
  final _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _generate() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onGenerate(text);
  }

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;
    final isDark = BuilderTheme.isDarkOf(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kanban-style header card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark
                      ? BuilderTheme.panelRaised
                      : const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Custom',
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Freeform description — full control',
                                style: TextStyle(
                                  color: fgMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Describe your app in your own words. Be specific — '
                      'mention screens, data, interactions, and features. '
                      'The more detail, the richer the result.',
                      style: TextStyle(
                        color: fgMuted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Input area — the essential element
                    TextField(
                      controller: _controller,
                      maxLines: 6,
                      minLines: 4,
                      style: TextStyle(
                        color: fg,
                        fontSize: 14,
                        height: 1.6,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? BuilderTheme.bgDeep
                            : const Color(0xFFFAFAFA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(color: accent, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.all(16),
                        hintText:
                            'A project management tool with: a dashboard '
                            'showing active sprints, a kanban board for '
                            'task tracking, team member profiles with '
                            'availability status, and a calendar view '
                            'for deadlines…',
                        hintStyle: TextStyle(
                          color: fgFaint,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Action row — minimal, essential
                    Row(
                      children: [
                        Text(
                          '${_controller.text.length} characters',
                          style: TextStyle(
                            color: fgFaint,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        // Generate button — the primary action
                        Material(
                          color: _hasText
                              ? accent
                              : accent.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(6),
                          child: InkWell(
                            onTap: _hasText ? _generate : null,
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 14,
                                    color: _hasText
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.6),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Generate',
                                    style: TextStyle(
                                      color: _hasText
                                          ? Colors.white
                                          : Colors.white
                                              .withValues(alpha: 0.6),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Example prompts — subtle, non-intrusive
              _ExamplePrompts(
                onSelect: (prompt) => _controller.text = prompt,
                fg: fgFaint,
                accent: accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Example prompts — displayed subtly below the main input. Clicking one
/// populates the textarea. These are signposts, not distractions.
class _ExamplePrompts extends StatelessWidget {
  final ValueChanged<String> onSelect;
  final Color fg;
  final Color accent;

  const _ExamplePrompts({
    required this.onSelect,
    required this.fg,
    required this.accent,
  });

  static const _examples = [
    ('Todo app',
        'A todo app with: a list view showing tasks grouped by project, a quick-add bar at the bottom, swipe to complete, and a filter for today/this week.'),
    ('Dashboard',
        'An analytics dashboard with: a KPI card row showing revenue, users, churn, and NPS, a line chart for trends, a table of recent transactions, and a date range picker.'),
    ('Kanban',
        'A kanban board with: columns for Backlog, In Progress, Review, and Done. Cards show title, assignee avatar, priority tag, and due date. Drag between columns.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Examples',
          style: TextStyle(
            color: fg,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _examples.map((ex) {
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelect(ex.$2),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: fg.withValues(alpha: 0.2)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        size: 11,
                        color: fg,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        ex.$1,
                        style: TextStyle(
                          color: fg,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
