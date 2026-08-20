// The semantic inspector — the clickable content tree + the view state machine.
//
// The generated app's content tree was empty (bare widgets, zero Semantics), so
// nothing was meaningfully navigable. With real Semantics on the canvas, this
// panel makes that tree *inspectable and drivable*: a clickable outline of every
// node (role, label, live value) and an XState-style view state machine — screens
// as states, button actions as events — whose transitions you can fire to navigate
// the app. This is the "editor" mode that makes the tree *ful*.
//
// Pure data in, widgets out: the [SemanticTree] and [ViewStateMachine] are derived
// from `rt` on every build, so live values and the current screen stay current as
// the user interacts with the canvas.

import 'package:flutter/material.dart';

import '../eval/eval.dart';
import '../semantics/semantic_tree.dart';
import '../semantics/view_state_machine.dart';
import 'app_theme.dart';
import 'motion.dart';

/// The semantic inspector panel. Two surfaces toggled by a segmented control:
/// the navigable semantic tree and the explicit view state machine.
class SemanticInspector extends StatelessWidget {
  final Rt? rt;
  final String? selectedNodeId;
  final ValueChanged<String> onSelect;
  final void Function(String buttonId, String label) onFireTransition;

  const SemanticInspector({
    super.key,
    required this.rt,
    required this.selectedNodeId,
    required this.onSelect,
    required this.onFireTransition,
  });

  @override
  Widget build(BuildContext context) {
    final live = rt;
    if (live == null) {
      return Center(
        child: Text(
          'Generate an app first, then open Editor to inspect its content tree.',
          textAlign: TextAlign.center,
          style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12),
        ),
      );
    }
    final tree = SemanticTree.of(live);
    final machine = ViewStateMachine.from(live);
    return _SemanticInspectorBody(
      tree: tree,
      machine: machine,
      selectedNodeId: selectedNodeId,
      onSelect: onSelect,
      onFireTransition: onFireTransition,
    );
  }
}

class _SemanticInspectorBody extends StatefulWidget {
  final SemanticTree tree;
  final ViewStateMachine machine;
  final String? selectedNodeId;
  final ValueChanged<String> onSelect;
  final void Function(String buttonId, String label) onFireTransition;

  const _SemanticInspectorBody({
    required this.tree,
    required this.machine,
    required this.selectedNodeId,
    required this.onSelect,
    required this.onFireTransition,
  });

  @override
  State<_SemanticInspectorBody> createState() => _SemanticInspectorBodyState();
}

class _SemanticInspectorBodyState extends State<_SemanticInspectorBody> {
  bool _treeView = true;

  @override
  Widget build(BuildContext context) {
    final border = BuilderTheme.borderOf(context);
    return Container(
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            treeView: _treeView,
            onToggle: (v) => setState(() => _treeView = v),
          ),
          Divider(height: 1, color: border),
          Expanded(
            child: _treeView
                ? _TreeView(
                    tree: widget.tree,
                    selectedNodeId: widget.selectedNodeId,
                    onSelect: widget.onSelect,
                    onFireTransition: widget.onFireTransition,
                  )
                : _StateMachineView(
                    machine: widget.machine,
                    onFireTransition: widget.onFireTransition,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final bool treeView;
  final ValueChanged<bool> onToggle;

  const _Header({required this.treeView, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Text(
            'SEMANTICS',
            style: TextStyle(
              color: fgFaint,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const Spacer(),
          // Segmented control: Tree | Machine
          Container(
            decoration: BoxDecoration(
              color: BuilderTheme.panelRaisedOf(context),
              borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _segBtn('Tree', Icons.account_tree_outlined, treeView, fg, fgFaint, accent, () => onToggle(true)),
                _segBtn('Machine', Icons.hub_outlined, !treeView, fg, fgFaint, accent, () => onToggle(false)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segBtn(String label, IconData icon, bool active, Color fg, Color fgFaint, Color accent, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? accent : fgFaint),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? accent : fgFaint,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The clickable semantic tree — a navigable outline of every node.
class _TreeView extends StatelessWidget {
  final SemanticTree tree;
  final String? selectedNodeId;
  final ValueChanged<String> onSelect;
  final void Function(String buttonId, String label) onFireTransition;

  const _TreeView({
    required this.tree,
    required this.selectedNodeId,
    required this.onSelect,
    required this.onFireTransition,
  });

  @override
  Widget build(BuildContext context) {
    final root = tree.root;
    final hasChildren = root.children.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (root.role == SemanticRole.region)
          // Root is the router — label it, list kids as top-level regions.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(
              'App root · region',
              style: TextStyle(
                color: BuilderTheme.fgFaintOf(context),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ...hasChildren
            ? root.children.map((c) => _NodeRow(
                  node: c,
                  depth: 0,
                  selectedNodeId: selectedNodeId,
                  onSelect: onSelect,
                  onFireTransition: onFireTransition,
                ))
            : [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No semantic nodes.',
                    style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12),
                  ),
                ),
              ],
      ],
    );
  }
}

/// One row in the tree outline. Interactive nodes are tappable: selecting them on
// the canvas, and (for buttons) firing their transition.
class _NodeRow extends StatelessWidget {
  final SemanticNode node;
  final int depth;
  final String? selectedNodeId;
  final ValueChanged<String> onSelect;
  final void Function(String buttonId, String label) onFireTransition;

  const _NodeRow({
    required this.node,
    required this.depth,
    required this.selectedNodeId,
    required this.onSelect,
    required this.onFireTransition,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final selected = selectedNodeId == node.id;

    final icon = _roleIcon(node.role);
    final iconColor = node.interactive ? accent : fgFaint;
    final hasKids = node.children.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SpringPress(
          onTap: () {
            onSelect(node.id);
            // Buttons fire their first navigable transition on tap — the
            // state-machine view lists them all; here a single tap activates.
            if (node.interactive && node.transitions.isNotEmpty) {
              final t = node.transitions.first;
              onFireTransition(node.id, t.label);
            }
          },
          child: Container(
            color: selected ? accent.withValues(alpha: 0.08) : Colors.transparent,
            padding: EdgeInsets.fromLTRB(12.0 + depth * 16, 5, 12, 5),
            child: Row(
              children: [
                if (depth == 0)
                  Icon(icon, size: 14, color: iconColor)
                else
                  Icon(Icons.subdirectory_arrow_right, size: 12, color: fgFaint),
                const SizedBox(width: 6),
                // Role tag
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: fgFaint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    node.roleTag,
                    style: TextStyle(color: fgFaint, fontSize: 9, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                // Label / content
                Expanded(
                  child: Text(
                    node.label ?? node.value ?? node.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: node.label == null && node.value == null ? fgFaint : fg,
                      fontSize: 12,
                      fontStyle: (node.label == null && node.value == null) ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                ),
                if (node.value != null && node.label != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    node.value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fgMuted, fontSize: 11),
                  ),
                ],
                if (node.interactive) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                  ),
                ],
              ],
            ),
          ),
        ),
        // Children
        if (hasKids)
          ...node.children.map((c) => _NodeRow(
                node: c,
                depth: depth + 1,
                selectedNodeId: selectedNodeId,
                onSelect: onSelect,
                onFireTransition: onFireTransition,
              )),
      ],
    );
  }
}

/// The explicit view state machine — screens as states, transitions as events.
class _StateMachineView extends StatelessWidget {
  final ViewStateMachine machine;
  final void Function(String buttonId, String label) onFireTransition;

  const _StateMachineView({required this.machine, required this.onFireTransition});

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final fgFaint = BuilderTheme.fgFaintOf(context);
    final accent = BuilderTheme.accent;
    final border = BuilderTheme.borderOf(context);

    final states = machine.states;
    if (states.isEmpty) {
      return Center(
        child: Text(
          'No screens — the app has a single view.',
          style: TextStyle(color: fgFaint, fontSize: 12),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      children: [
        Text(
          'VIEW STATE MACHINE',
          style: TextStyle(
            color: fgFaint,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 10),
        // Current state
        _panel(
          context,
          label: 'CURRENT',
          icon: Icons.play_circle_outline,
          accent: accent,
          child: states.isEmpty
              ? Text('—', style: TextStyle(color: fgFaint, fontSize: 12))
              : _currentStateChip(context, machine, accent, fg, border),
        ),
        const SizedBox(height: 10),
        // All states
        _panel(
          context,
          label: 'STATES',
          icon: Icons.hub_outlined,
          accent: accent,
          child: Column(
            children: [
              for (final s in states) _stateCard(context, s, machine.current == s.id, fg, fgMuted, fgFaint, accent, border),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Available transitions from the current state
        _panel(
          context,
          label: 'AVAILABLE EVENTS',
          icon: Icons.bolt_outlined,
          accent: accent,
          child: _availableTransitions(context, machine, fg, fgMuted, accent, border),
        ),
      ],
    );
  }

  Widget _currentStateChip(BuildContext context, ViewStateMachine machine, Color accent, Color fg, Color border) {
    final current = machine.states.where((s) => s.id == machine.current).toList();
    if (current.isEmpty) {
      return Text('No active screen', style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(BuilderTheme.radiusControl),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: accent),
          const SizedBox(width: 6),
          Text(
            current.first.label,
            style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _stateCard(BuildContext context, ScreenState s, bool isCurrent, Color fg, Color fgMuted, Color fgFaint, Color accent, Color border) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
        border: Border.all(color: isCurrent ? accent.withValues(alpha: 0.5) : border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isCurrent ? Icons.circle : Icons.circle_outlined, size: 10, color: isCurrent ? accent : fgFaint),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '${s.transitions.length} events',
                style: TextStyle(color: fgFaint, fontSize: 10),
              ),
            ],
          ),
          if (s.transitions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in s.transitions)
                  _transitionChip(context, t.label, t.navigates, fg, fgMuted, accent, border),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _availableTransitions(BuildContext context, ViewStateMachine machine, Color fg, Color fgMuted, Color accent, Color border) {
    final available = machine.available;
    if (available.isEmpty) {
      return Text(
        'No events available in the current screen.',
        style: TextStyle(color: BuilderTheme.fgFaintOf(context), fontSize: 12),
      );
    }
    // Deduplicate by label, keep navigable ones first.
    final seen = <String>{};
    final unique = <Transition>[];
    for (final t in available) {
      if (seen.add(t.label)) unique.add(t);
    }
    unique.sort((a, b) => b.navigates == a.navigates ? 0 : (b.navigates ? 1 : -1));
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in unique)
          SpringPress(
            onTap: () {
              // Fire the transition: find the button id that owns it. The
              // machine's current state root carries the semantic tree; the
              // first button whose first transition matches by label fires.
              final owner = _findTransitionOwner(machine, t.label);
              if (owner != null) onFireTransition(owner, t.label);
            },
            child: _transitionChip(context, t.label, t.navigates, fg, fgMuted, accent, border),
          ),
      ],
    );
  }

  String? _findTransitionOwner(ViewStateMachine machine, String label) {
    final cur = machine.current;
    if (cur == null) return null;
    final state = machine.state(cur);
    if (state == null) return null;
    String? found;
    void walk(SemanticNode n) {
      if (found != null) return;
      for (final t in n.transitions) {
        if (t.label == label) {
          found = n.id;
          return;
        }
      }
      for (final c in n.children) {
        walk(c);
      }
    }
    walk(state.root);
    return found;
  }

  Widget _transitionChip(BuildContext context, String label, bool navigates, Color fg, Color fgMuted, Color accent, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: navigates ? accent.withValues(alpha: 0.1) : BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(BuilderTheme.radiusPill),
        border: Border.all(color: navigates ? accent.withValues(alpha: 0.4) : border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            navigates ? Icons.arrow_forward : Icons.touch_app_outlined,
            size: 11,
            color: navigates ? accent : fgMuted,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: navigates ? accent : fg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel(BuildContext context, {required String label, required IconData icon, required Color accent, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BuilderTheme.panelRaisedOf(context),
        borderRadius: BorderRadius.circular(BuilderTheme.radiusCard),
        border: Border.all(color: BuilderTheme.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

IconData _roleIcon(SemanticRole role) => switch (role) {
      SemanticRole.heading => Icons.title,
      SemanticRole.subheading => Icons.title,
      SemanticRole.button => Icons.smart_button_outlined,
      SemanticRole.link => Icons.link,
      SemanticRole.text => Icons.text_fields,
      SemanticRole.image => Icons.image_outlined,
      SemanticRole.input => Icons.text_fields_outlined,
      SemanticRole.listItem => Icons.format_list_bulleted,
      SemanticRole.navigation => Icons.navigation_outlined,
      SemanticRole.region => Icons.crop_free,
      SemanticRole.toolbar => Icons.table_chart_outlined,
      SemanticRole.value => Icons.data_object_outlined,
      SemanticRole.none => Icons.circle_outlined,
    };
