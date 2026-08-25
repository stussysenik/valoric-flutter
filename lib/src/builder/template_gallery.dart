// Template gallery dialog — pick a pre-built app to start from.
//
// Shows template cards in a grid. Selecting one loads the IR JSON into the
// builder and triggers generation, so the user goes from "pick" to "live app"
// in one click.

import 'package:flutter/material.dart';

import '../ir/ir.dart';
import '../ir/parse.dart';
import 'app_theme.dart';
import 'templates.dart';

class TemplateGallery extends StatelessWidget {
  final void Function(String name, String irJson, App? app) onSelect;

  const TemplateGallery({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);
    final panelRaised = BuilderTheme.panelRaisedOf(context);

    return Dialog(
      backgroundColor: panelRaised,
      child: Container(
        width: 640,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.dashboard_customize_outlined, size: 20, color: fg),
                const SizedBox(width: 10),
                Text(
                  'Start from a template',
                  style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: fgMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Pick a starting point, then describe what to change.',
              style: TextStyle(color: fgFaint, fontSize: 13),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 400),
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.4,
                  shrinkWrap: true,
                  children: [
                    for (final t in templateGallery)
                      _TemplateCard(
                        template: t,
                        onSelect: () {
                          Navigator.pop(context);
                          onSelect(t.name, t.irJson, t.appBuilder?.call());
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final AppTemplate template;
  final VoidCallback onSelect;

  const _TemplateCard({required this.template, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final border = BuilderTheme.borderOf(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Icon(_iconFor(template.icon), size: 28, color: fgMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.name,
                      style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      template.description,
                      style: TextStyle(color: fgFaint, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String name) {
    switch (name) {
      case 'dashboard_outlined':
        return Icons.dashboard_outlined;
      case 'checklist_outlined':
        return Icons.checklist_outlined;
      case 'storefront_outlined':
        return Icons.storefront_outlined;
      case 'chat_outlined':
        return Icons.chat_outlined;
      default:
        return Icons.widgets_outlined;
    }
  }
}

/// Validates a template's IR JSON and returns the parsed App or an error message.
({bool ok, String? error}) validateTemplate(String irJson) {
  final parsed = parseApp(irJson);
  return switch (parsed) {
    PApp() => (ok: true, error: null),
    PRefusal(refusal: final r) => (ok: false, error: r.render()),
  };
}
