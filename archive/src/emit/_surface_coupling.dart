// ARCHIVED — surface coupling removed from lib/src/emit/emit.dart.
//
// These units were presentation policies woven into the kernel render target.
// Under the decoupling they move out of emit.dart so the walk becomes a pure
// (IR, Rt) -> Widget projection with zero dependency on the builder surface:
//
//   - [SemanticScope] / [_semantics] carried the inspector's [SemanticTree] down
//     the walk so each node could attach real Semantics keyed by the inspector's
//     role model. That is an inspector concern, not a render-target concern.
//   - [_InlineEditableText] projected [NText] as an inline-editable field for the
//     builder's content-edit mode. Content editing is a surface feature.
//   - The content-edit fields on [ValoricApp] ([contentEditEnabled],
//     [contentOverrides], [onContentTextChanged]) and the [EmitterDesignScope] /
//     [DesignSystem] wrapping were builder-chrome concerns.
//
// None of these serve the minimal pipeline (prompt -> generate -> live preview ->
// time-travel -> export), so they are archived here rather than shipped. The
// kernel walk now depends only on: flutter, eval, ir, scale/style,
// scale/parametric.

import 'package:flutter/material.dart';

import '../../semantics/semantic_tree.dart';
import '../builder/content_edit_scope.dart';
import '../ir/ir.dart';
import '../scale/parametric.dart';
import 'emit.dart' show StepFn;

// ---------------------------------------------------------------------------
// SemanticScope — carried the live [SemanticTree] down the emit walk so each
// node could attach real Semantics. Provided once at ValoricApp.build.
// ---------------------------------------------------------------------------

/// Carries the live [SemanticTree] down the emit walk so each node can attach
/// real Semantics. Provided once at [ValoricApp.build]; the walk reads it with
/// [SemanticScope.of]. Without it (isolated widget tests), [of] returns null and
/// the walk renders as before — semantics are additive, never required.
class SemanticScope extends InheritedWidget {
  final SemanticTree tree;

  const SemanticScope({super.key, required this.tree, required super.child});

  static SemanticTree? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SemanticScope>()?.tree;

  @override
  bool updateShouldNotify(SemanticScope oldWidget) => oldWidget.tree != tree;
}

/// Wraps [raw] in a real [Semantics] widget derived from the matching
/// [SemanticNode] (looked up by id). Without a [SemanticTree] in scope, [raw]
/// passes through untouched.
Widget semanticsWrap(
    Widget raw, SemanticTree? tree, String id, Rt rt, StepFn step) {
  final sn = tree?.nodeById(id);
  if (sn == null) return raw;
  return Semantics(
    container: true,
    label: sn.label,
    value: sn.value,
    button: sn.role == SemanticRole.button || sn.role == SemanticRole.link,
    textField: sn.role == SemanticRole.input,
    image: sn.role == SemanticRole.image,
    header: sn.role == SemanticRole.heading || sn.role == SemanticRole.subheading,
    enabled: sn.interactive,
    onTap: sn.interactive ? () => step(DevPressed(id, sn.label ?? ''), Eval.press(rt, id)) : null,
    child: raw,
  );
}

// ---------------------------------------------------------------------------
// _InlineEditableText — content mode's projection of [NText].
// ---------------------------------------------------------------------------

/// One inline-editable text node — content mode's projection of [NText]. It
/// looks like body text until focused (borderless, same style), then accepts
/// edits that route back through [onContentTextChanged].
class InlineEditableText extends StatefulWidget {
  final String nodeId;
  final String text;
  final TextAlign? textAlign;
  final TextStyle style;
  final void Function(String nodeId, String text)? onContentTextChanged;

  const InlineEditableText({
    required this.nodeId,
    required this.text,
    required this.textAlign,
    required this.style,
    this.onContentTextChanged,
  });

  @override
  State<InlineEditableText> createState() => _InlineEditableTextState();
}

class _InlineEditableTextState extends State<InlineEditableText> {
  late final TextEditingController _c;
  final FocusNode _focus = FocusNode();
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.text);
    _seeded = true;
  }

  @override
  void didUpdateWidget(InlineEditableText old) {
    super.didUpdateWidget(old);
    if (_seeded &&
        !_focus.hasFocus &&
        widget.text != old.text &&
        _c.text != widget.text) {
      _c.text = widget.text;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: TextField(
        controller: _c,
        focusNode: _focus,
        textAlign: widget.textAlign ?? TextAlign.start,
        maxLines: null,
        style: widget.style,
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (t) => widget.onContentTextChanged?.call(widget.nodeId, t),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Content-edit fields formerly on ValoricApp (archived for reference).
// ---------------------------------------------------------------------------

/// Content-mode seam. When [contentEditEnabled] is true, [Emit] renders each
/// [NText] as an inline editable field seeded from [contentOverrides]
/// (nodeId -> text, falling back to the IR content). Edits route back through
/// [onContentTextChanged]; the real IR is never mutated.
class ValoricAppContentEditConfig {
  final bool contentEditEnabled;
  final Map<String, String>? contentOverrides;
  final void Function(String nodeId, String text)? onContentTextChanged;

  const ValoricAppContentEditConfig({
    this.contentEditEnabled = false,
    this.contentOverrides,
    this.onContentTextChanged,
  });
}
