import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/eval/history.dart';
import 'package:valoric/src/ir/ir.dart';
import 'package:valoric/src/ir/parse.dart';

void main() {
  // Builds a parsed app + its initial Rt once; every test case starts fresh.
  Future<(PApp, Rt)> seed() async {
    final generated =
        await const MockGenerator().generate(const Prompt('a todo list'));
    final parsed = parseApp(generated.json) as PApp;
    return (parsed, Eval.init(parsed.app));
  }

  test('RtHistory supports push, undo, redo, and jumpTo', () async {
    final (parsed, initialRt) = await seed();
    var history = RtHistory.initial(initialRt);

    expect(history.canUndo, isFalse);
    expect(history.canRedo, isFalse);
    expect(history.steps.length, 1);

    // Simulate edit on input node 'new'
    final editRt = (Eval.edit(initialRt, 'new', 'buy organic milk') as SOk).rt;
    history = history.push('Edit input', editRt,
        event: const DevEdited('new', 'buy organic milk'));
    expect(history.canUndo, isTrue);
    expect(history.canRedo, isFalse);
    expect(history.steps.length, 2);

    // Undo
    history = history.undo();
    expect(history.currentIndex, 0);
    expect(history.current, initialRt);
    expect(history.canRedo, isTrue);

    // Redo
    history = history.redo();
    expect(history.currentIndex, 1);
    expect(history.current, editRt);

    // JumpTo
    history = history.jumpTo(0);
    expect(history.currentIndex, 0);

    // The initial step's event is DevInitial; the edit step carries its event.
    expect(history.steps[0].event, isA<DevInitial>());
    expect(history.steps[1].event, isA<DevEdited>());
  });

  test('every step carries a structured DevEvent — the data-first ledger', () async {
    final (_, initialRt) = await seed();
    final history = RtHistory.initial(initialRt)
        .push('Generate', initialRt, event: const DevGenerated('a todo list'))
        .push('Tap', initialRt, event: const DevPressed('add', 'Add'))
        .push('Type', initialRt, event: const DevEdited('new', 'milk'));

    expect(history.steps.map((s) => s.event), [
      isA<DevInitial>(),
      isA<DevGenerated>(),
      isA<DevPressed>(),
      isA<DevEdited>(),
    ]);
    // currentEvent reads the cursor's cause.
    expect(history.currentEvent, isA<DevEdited>());
  });

  test('the ledger never truncates the future — acting branches a new timeline',
      () async {
    final (parsed, initialRt) = await seed();
    final editRt = (Eval.edit(initialRt, 'new', 'milk') as SOk).rt;
    final tapRt = (Eval.press(editRt, 'add') as SOk).rt;

    // Linear history: initial -> edit -> tap  (3 steps, cursor at 2)
    var history = RtHistory.initial(initialRt)
        .push('Edit', editRt)
        .push('Tap', tapRt);
    expect(history.steps.length, 3);
    expect(history.currentIndex, 2);

    // Rewind to the edit (index 1) and act again. The OLD "future" (the tap)
    // must survive in the ledger — infinite history by default.
    history = history.jumpTo(1);
    final branchRt = (Eval.edit(editRt, 'new', 'eggs') as SOk).rt;
    history = history.push('Edit again', branchRt,
        event: const DevEdited('new', 'eggs'));

    // 4 steps total; the original tap step is still reachable at index 2.
    expect(history.steps.length, 4);
    expect(history.currentIndex, 3);
    expect(history.steps[2].rt, tapRt); // the "discarded" future was kept
    // The new branch's parent is the edit it forked from (index 1).
    expect(history.steps[3].parentIndex, 1);
    // And we can still jump back to the original timeline's tap.
    expect(history.jumpTo(2).current, tapRt);
  });
}
