import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/templates.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/ir.dart' hide Path;

/// The todo template's loop, driven end-to-end at the algebra level:
/// append consumes the draft, the filtered views follow the toggle, the open
/// count is a fold, and the empty state turns over.
void main() {
  final app = _templateById('todo').appBuilder();
  VList listOf(Rt rt, String cell) => rt.cells[cell] as VList;

  test('add consumes the draft and appends a bound row', () {
    var rt = Eval.init(app);
    rt = (Eval.pulse(rt, [
      Write('new-task', const VStr('Write the launch post')),
    ]) as SOk)
        .rt;

    // Press Add: the row lands in the source list…
    rt = (Eval.press(rt, 'composer-add') as SOk).rt;
    final todos = listOf(rt, 'todos');
    expect(todos.items.length, 4);
    final last = todos.items.last as VRec;
    expect((last.fields['text'] as VStr).value, 'Write the launch post');

    // …and the draft cell returns to its zero: the input is empty again.
    expect((rt.cells['new-task'] as VStr).value, '');
  });

  test('toggle moves a task between the filtered views', () {
    var rt = Eval.init(app);
    // i1 ('Wire the sum λ…') starts active.
    expect(listOf(rt, 'active').items.length, 2);
    expect(listOf(rt, 'done-list').items.length, 1);

    // Its check button lives on the 'all' screen's row.
    rt = (Eval.press(rt, 'row-check-all__i1') as SOk).rt;
    expect(listOf(rt, 'active').items.length, 1);
    expect(listOf(rt, 'done-list').items.length, 2);

    // The open count is a fold over the active view.
    expect((rt.cells['open-count'] as VInt).value, 1);
    expect((rt.cells['open-label'] as VStr).value, '1 open');
  });

  test('drop removes the row from the source list', () {
    var rt = Eval.init(app);
    rt = (Eval.press(rt, 'row-drop-all__i0') as SOk).rt;
    expect(listOf(rt, 'todos').items.length, 2);
  });

  test('empty state turns over when the last row is dropped', () {
    var rt = Eval.init(app);
    expect(rt.cells['is-empty'], const VBool(false));
    rt = (Eval.press(rt, 'row-drop-all__i0') as SOk).rt;
    rt = (Eval.press(rt, 'row-drop-all__i1') as SOk).rt;
    rt = (Eval.press(rt, 'row-drop-all__i2') as SOk).rt;
    expect(rt.cells['is-empty'], const VBool(true));
    expect(rt.slots[Eval.seat('empty-text', Slot.sText)], isNotNull);
  });

  test('expenses: the total is a fold that follows every append', () {
    final expenses = _templateById('expenses').appBuilder();
    var rt = Eval.init(expenses);
    expect((rt.cells['total'] as VInt).value, 34);
    expect((rt.cells['total-label'] as VStr).value, r'$ 34');

    rt = (Eval.pulse(rt, [
      const Write('draft-label', VStr('Tea')),
      const Write('draft-amount', VStr('3')),
    ]) as SOk)
        .rt;
    rt = (Eval.press(rt, 'exp-form-add') as SOk).rt;

    expect(listOf(rt, 'expenses').items.length, 4);
    expect((rt.cells['total'] as VInt).value, 37);
    expect((rt.cells['total-label'] as VStr).value, r'$ 37');
    // Both drafts consumed by the same press.
    expect((rt.cells['draft-label'] as VStr).value, '');
    expect((rt.cells['draft-amount'] as VStr).value, '');
  });

  test('store: cart appends from row fields and the total folds', () {
    final store = _templateById('store').appBuilder();
    var rt = Eval.init(store);
    expect((rt.cells['cart-count'] as VInt).value, 0);

    // Two adds from the shop grid (row-scoped fields become the record).
    rt = (Eval.press(rt, 'shop-card-add__p1') as SOk).rt;
    rt = (Eval.press(rt, 'shop-card-add__p1') as SOk).rt;
    expect((rt.cells['cart-count'] as VInt).value, 2);
    expect((rt.cells['count-label'] as VStr).value, '2 in cart');
    expect((rt.cells['cart-total'] as VInt).value, 89 + 89);

    // Remove one from the cart screen.
    rt = (Eval.press(rt, 'cart-row-drop__i0') as SOk).rt;
    expect((rt.cells['cart-count'] as VInt).value, 1);
    expect((rt.cells['cart-total'] as VInt).value, 89);
  });
}

AppTemplate _templateById(String id) =>
    templateGallery.firstWhere((t) => t.id == id);
