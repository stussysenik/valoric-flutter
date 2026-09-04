// Content mode: a preview projection that leaves layout alone and makes only
// the text editable — edit the generated app's wording in place without
// touching its structure. The real IR is never mutated; edits live in an
// override map (nodeId → text) held above the emit walk. [Emit] reads this
// scope and, when [enabled], renders each [NText] as an inline editable field
// seeded from the override (falling back to the IR content). Toggling the mode
// off discards nothing — the original wording shows again. Mirrors GraphScope.
import 'package:flutter/widgets.dart';

class ContentEditScope extends InheritedWidget {
  final bool enabled;
  final Map<String, String> overrides;
  final void Function(String nodeId, String text) onTextChanged;

  const ContentEditScope({
    super.key,
    required this.enabled,
    required this.overrides,
    required this.onTextChanged,
    required super.child,
  });

  static ContentEditScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ContentEditScope>();

  @override
  bool updateShouldNotify(ContentEditScope oldWidget) =>
      enabled != oldWidget.enabled || overrides != oldWidget.overrides;
}
