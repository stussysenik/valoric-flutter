// Component library — the left-panel palette of building blocks.
//
// Each entry maps a NodeKind to an icon, label, and description. This is the
// FlutterFlow-style component palette: the user sees what they can add, and
// clicking a component inserts a prompt suggestion for that node type into the
// chat so the LLM can generate it.

import 'package:flutter/material.dart';
import 'app_theme.dart';

class ComponentEntry {
  final String label;
  final IconData icon;
  final String description;
  final String promptSnippet;

  const ComponentEntry({
    required this.label,
    required this.icon,
    required this.description,
    required this.promptSnippet,
  });
}

const List<ComponentEntry> componentLibrary = [
  ComponentEntry(
    label: 'Stack',
    icon: Icons.view_stream_outlined,
    description: 'Vertical or horizontal layout container',
    promptSnippet: 'a stack layout',
  ),
  ComponentEntry(
    label: 'Text',
    icon: Icons.text_fields_outlined,
    description: 'Heading, paragraph, or label',
    promptSnippet: 'text that says "Hello"',
  ),
  ComponentEntry(
    label: 'Button',
    icon: Icons.smart_button_outlined,
    description: 'Clickable action trigger',
    promptSnippet: 'a button labeled "Submit"',
  ),
  ComponentEntry(
    label: 'Input',
    icon: Icons.text_snippet_outlined,
    description: 'Text field bound to a cell',
    promptSnippet: 'an input field for the user\'s name',
  ),
  ComponentEntry(
    label: 'Image',
    icon: Icons.image_outlined,
    description: 'Network or asset image',
    promptSnippet: 'an image',
  ),
  ComponentEntry(
    label: 'Grid',
    icon: Icons.grid_view_outlined,
    description: 'Responsive card grid (2-6 cols)',
    promptSnippet: 'a responsive grid of cards',
  ),
  ComponentEntry(
    label: 'Each',
    icon: Icons.replay_outlined,
    description: 'Repeats a template for each list item',
    promptSnippet: 'a list of items',
  ),
  ComponentEntry(
    label: 'Screen',
    icon: Icons.alt_route_outlined,
    description: 'Navigation screen (multi-page app)',
    promptSnippet: 'a second screen with navigation',
  ),
];

class ComponentLibraryPanel extends StatelessWidget {
  final void Function(String promptSnippet) onInsert;

  const ComponentLibraryPanel({super.key, required this.onInsert});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border))),
          child: Row(
            children: [
              Icon(Icons.widgets_outlined, size: 14, color: fgMuted),
              const SizedBox(width: 8),
              Text(
                'Components',
                style: TextStyle(color: fgMuted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: [
              for (final c in componentLibrary)
                _ComponentTile(entry: c, onInsert: onInsert),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: border))),
          child: Text(
            'Click a component to add it to your prompt.',
            style: TextStyle(color: fgFaint, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _ComponentTile extends StatelessWidget {
  final ComponentEntry entry;
  final void Function(String promptSnippet) onInsert;

  const _ComponentTile({required this.entry, required this.onInsert});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onInsert(entry.promptSnippet),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Icon(entry.icon, size: 15, color: fgMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(entry.description, style: TextStyle(color: fgMuted, fontSize: 10)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
