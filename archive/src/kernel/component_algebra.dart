// The Component Algebra — algebraic data types for Generative UI composition.
//
// "A Card combined with a List creates a Feed."
//
// This is the algebra that makes Generative UI composable: components are
// an algebraic data type (ADT), and combining them follows algebraic rules.
// The result: you can programmatically generate endless UI permutations by
// composing a small set of atomic components.
//
// The algebra:
//   Atom      = Text | Image | Button | Input | Spacer
//   Layout    = Stack(Layout, ...) | Grid(Layout, ...) | Scroll(Layout)
//   Composite = List(Component) | Card(Component) | Form(Component, ...)
//   Screen    = Component  (the root)
//
// Composition rules:
//   Atom ⊕ Atom = Stack(Atom, Atom)  (two atoms compose into a stack)
//   List ⊗ Card = Feed               (a list of cards is a feed)
//   Form ⊕ Button = SubmitForm       (a form with a submit button)

import '../ir/ir.dart';

/// The component algebra — every UI element is a term in this algebra.
///
/// This is NOT the IR. The IR is the low-level data representation. This
/// algebra is the high-level semantic layer that the generator targets:
/// the model outputs a [Component], which is then lowered into IR.
///
/// The sealed switch guarantees exhaustiveness: a new component kind
/// forces every consumer to handle it.
sealed class Component {
  const Component();

  /// Lower this component into IR nodes + cells + edges.
  /// This is the bridge from the semantic algebra to the data IR.
  IrNode lower();
}

/// An atomic component — the leaves of the algebra.
sealed class Atom extends Component {
  const Atom();
}

/// A text atom.
class TextAtom extends Atom {
  final String content;
  final TextRole role;
  final TextStyle? style;
  const TextAtom(this.content, {this.role = TextRole.body, this.style});

  @override
  IrNode lower() => IrNode.text(content, role: _roleToIr(role));
}

/// An image atom.
class ImageAtom extends Atom {
  final String src;
  final String alt;
  const ImageAtom(this.src, this.alt);

  @override
  IrNode lower() => IrNode.image(src, alt);
}

/// A button atom.
class ButtonAtom extends Atom {
  final String label;
  final ButtonAction action;
  const ButtonAtom(this.label, this.action);

  @override
  IrNode lower() => IrNode.button(label, action.lower());
}

/// An input atom.
class InputAtom extends Atom {
  final String placeholder;
  final String cellId;
  const InputAtom(this.cellId, this.placeholder);

  @override
  IrNode lower() => IrNode.input(cellId, placeholder);
}

/// A spacer atom.
class SpacerAtom extends Atom {
  final SpaceRank size;
  const SpacerAtom(this.size);

  @override
  IrNode lower() => IrNode.spacer(size);
}

/// A layout component — composes children spatially.
sealed class Layout extends Component {
  final List<Component> children;
  const Layout(this.children);
}

/// Vertical/horizontal stack layout.
class StackLayout extends Layout {
  final Dir direction;
  final SpaceRank gap;
  const StackLayout(super.children, {this.direction = Dir.dv, this.gap = SpaceRank.within});

  @override
  IrNode lower() => IrNode.stack(
        [for (final c in children) c.lower()],
        dir: direction,
        gap: gap,
      );
}

/// Grid layout.
class GridLayout extends Layout {
  final Cols columns;
  final SpaceRank gap;
  const GridLayout(super.children, {this.columns = Cols.c3, this.gap = SpaceRank.between});

  @override
  IrNode lower() => IrNode.grid(
        [for (final c in children) c.lower()],
        cols: columns,
        gap: gap,
      );
}

/// Scroll layout.
class ScrollLayout extends Layout {
  final Component child;
  const ScrollLayout(this.child);

  @override
  IrNode lower() => IrNode.scroll(child.lower());
}

/// A composite component — combines components semantically.
sealed class Composite extends Component {
  const Composite();
}

/// A card — a visual container for a component.
class CardComposite extends Composite {
  final Component child;
  final String? title;
  const CardComposite(this.child, {this.title});

  @override
  IrNode lower() => IrNode.card(child.lower(), title: title);
}

/// A list (feed) — repeats a template for each item in a data source.
class ListComposite extends Composite {
  final String dataCellId;
  final Component template;
  const ListComposite(this.dataCellId, this.template);

  @override
  IrNode lower() => IrNode.each(dataCellId, [template.lower()]);
}

/// A form — groups inputs with a submit action.
class FormComposite extends Composite {
  final List<InputAtom> inputs;
  final ButtonAtom submit;
  const FormComposite(this.inputs, this.submit);

  @override
  IrNode lower() => IrNode.form(
        [for (final i in inputs) i.lower()],
        submit.lower(),
      );
}

/// Text role — semantic meaning of text.
enum TextRole { headline, subhead, body, caption, label, value }

/// Button action — what happens when pressed.
sealed class ButtonAction {
  const ButtonAction();
  ActionData lower();
}

class NavigateAction extends ButtonAction {
  final String screenId;
  const NavigateAction(this.screenId);

  @override
  ActionData lower() => ASet(screenId, VStr(screenId));
}

class IncrementAction extends ButtonAction {
  final String cellId;
  const IncrementAction(this.cellId);

  @override
  ActionData lower() => AIncr(cellId);
}

class SubmitAction extends ButtonAction {
  final String formCellId;
  const SubmitAction(this.formCellId);

  @override
  ActionData lower() => AAppend(formCellId, 'seq', []);
}

/// A simplified IR node — the output of lowering a component.
///
/// This is a builder that constructs the IR incrementally. It's separate
/// from the raw IR types because it tracks the lowering context (cell
/// ids, edge sources) that the algebra needs.
class IrNode {
  final NodeKind kind;
  final Role role;
  final String id;

  const IrNode._(this.id, this.kind, {this.role = Role.rNone});

  factory IrNode.text(String content, {Role role = Role.rNone}) =>
      IrNode._('text_${_id++}', NText(content), role: role);

  factory IrNode.image(String src, String alt) =>
      IrNode._('img_${_id++}', NImg(src, alt));

  factory IrNode.button(String label, ActionData action) =>
      IrNode._('btn_${_id++}', NButton(label, action));

  factory IrNode.input(String cellId, String placeholder) =>
      IrNode._('input_${_id++}', NInput(cellId, placeholder));

  factory IrNode.spacer(SpaceRank size) =>
      IrNode._('spacer_${_id++}', NStack(Dir.dv, size, const []));

  factory IrNode.stack(List<IrNode> kids, {Dir dir = Dir.dv, SpaceRank gap = SpaceRank.within}) =>
      IrNode._('stack_${_id++}', NStack(dir, gap, [
        for (var i = 0; i < kids.length; i++)
          ChildEntry('${kids[i].id}', _pos(i), kids[i].k, role: kids[i].role),
      ]));

  factory IrNode.grid(List<IrNode> kids, {Cols cols = Cols.c3, SpaceRank gap = SpaceRank.between}) =>
      IrNode._('grid_${_id++}', NGrid(cols, gap, [
        for (var i = 0; i < kids.length; i++)
          ChildEntry('${kids[i].id}', _pos(i), kids[i].k, role: kids[i].role),
      ]));

  factory IrNode.scroll(IrNode child) =>
      IrNode._('scroll_${_id++}', NStack(Dir.dv, SpaceRank.between, [
        ChildEntry(child.id, 'A', child.k, role: child.role),
      ]));

  factory IrNode.card(IrNode child, {String? title}) =>
      IrNode._('card_${_id++}', NStack(Dir.dv, SpaceRank.within, [
        if (title != null)
          ChildEntry('card_title', 'A', NText(title), role: Role.rHead),
        ChildEntry(child.id, 'B', child.k, role: child.role),
      ]));

  factory IrNode.each(String dataCellId, List<IrNode> template) =>
      IrNode._('each_${_id++}', NEach(dataCellId, [
        for (var i = 0; i < template.length; i++)
          ChildEntry('${template[i].id}', _pos(i), template[i].k, role: template[i].role),
      ]));

  factory IrNode.form(List<IrNode> inputs, IrNode submit) =>
      IrNode._('form_${_id++}', NStack(Dir.dv, SpaceRank.within, [
        for (var i = 0; i < inputs.length; i++)
          ChildEntry(inputs[i].id, _pos(i), inputs[i].k, role: inputs[i].role),
        ChildEntry(submit.id, _pos(inputs.length), submit.k, role: submit.role),
      ]));

  static int _id = 0;

  static String _pos(int i) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    return i < chars.length ? chars[i] : 'P$i';
  }

  static Role _roleToIr(TextRole r) => switch (r) {
        TextRole.headline => Role.rHead,
        TextRole.subhead => Role.rSub,
        TextRole.body => Role.rBody,
        TextRole.caption => Role.rNote,
        TextRole.label => Role.rLabel,
        TextRole.value => Role.rVal,
      };
}

class TextStyle {
  final TypeStep? step;
  final Weight? weight;
  final Align? align;
  const TextStyle({this.step, this.weight, this.align});
}
