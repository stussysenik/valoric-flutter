// The Valoric kernel — TEA (The Elm Architecture) core.
//
// The whole kernel is one TEA loop: an immutable [Model] (the runtime state),
// a sealed [Msg] sum (every possible state transition), a total [update]
// function (Msg → Model → Model), and a [view] function (Model → Widget).
// Time-travel, undo/redo, replay, and debugging all fall out of this shape
// for free: every state is a fold over the message list, so any past state is
// reachable by folding a prefix.
//
// This module makes the TEA contract explicit. The existing [Eval] functions
// (press, edit, pulse) are the primitive messages; this layer composes them
// into a single dispatch and records every message into the history for
// time-travel.
//
// Faithful to the Haxe kernel's `state = fold(ledger)` — the ledger IS the
// message list.

import '../eval/eval.dart';
import '../eval/history.dart';
import '../ir/ir.dart';

/// The TEA model — all the state the view can read.
///
/// In Valoric, the model is the live runtime plus the document it was built
/// from. The IR ([App]) is immutable data; the runtime ([Rt]) is the folded
/// projection of that data. Both are needed: the view renders from the runtime,
/// but the document is what gets serialized, exported, and re-folded.
class Model {
  final Rt rt;
  final App doc;

  const Model(this.rt, this.doc);

  /// Replace the runtime (after an update).
  Model withRt(Rt rt) => Model(rt, doc);

  /// Replace both (after generating a new document).
  Model replace(Rt rt, App doc) => Model(rt, doc);
}

/// The message sum — every possible state transition.
///
/// Closed: adding a new message is a new variant here, and the [update]
/// switch stays exhaustive at compile time. No message can be silently dropped.
/// Each variant carries exactly the data needed to apply the transition.
sealed class Msg {
  const Msg();
}

/// A user pressed a button. [id] is the node id (scoped if repeated).
class MsgPressed extends Msg {
  final String id;
  const MsgPressed(this.id);
}

/// A user typed into an input. [id] is the input node id, [text] the new value.
class MsgEdited extends Msg {
  final String id;
  final String text;
  const MsgEdited(this.id, this.text);
}

/// A pulse — one or more cells were written externally (e.g. a timer tick,
/// a network event, a parent setting state). [writes] are the changes.
class MsgPulsed extends Msg {
  final List<Write> writes;
  const MsgPulsed(this.writes);
}

/// Teleport to a named route. [viewId] is the screen id to show.
class MsgTeleported extends Msg {
  final String viewId;
  const MsgTeleported(this.viewId);
}

/// The clock ticked — advance the clock cell by [deltaMs].
class MsgClockTicked extends Msg {
  final int deltaMs;
  const MsgClockTicked(this.deltaMs);
}

/// The result of applying a message: a new model and an optional event for
/// side effects (analytics, logging, haptics).
class StepResult {
  final Model model;
  final Stepped stepped;
  const StepResult(this.model, this.stepped);
}

/// The TEA update function — the heart of the kernel.
///
/// Total over every [Msg] variant: a message that forgets a case fails to
/// compile. Every transition goes through here, so every transition is
/// recorded, replayable, and debuggable.
class Update {
  /// Apply [msg] to [model], returning the new model.
  ///
  /// Delegates to the appropriate [Eval] function for the actual computation,
  /// then wraps the result. The [history] callback (if provided) records the
  /// message for time-travel.
  static StepResult apply(Msg msg, Model model, {RtHistory? history}) {
    switch (msg) {
      case MsgPressed(id: final id):
        final stepped = Eval.press(model.rt, id);
        return _record(model, stepped, msg, history);

      case MsgEdited(id: final id, text: final text):
        final stepped = Eval.edit(model.rt, id, text);
        return _record(model, stepped, msg, history);

      case MsgPulsed(writes: final writes):
        final stepped = Eval.pulse(model.rt, writes);
        return _record(model, stepped, msg, history);

      case MsgTeleported(viewId: final viewId):
        final at = _routerCellFor(model.doc, viewId);
        if (at == null) {
          return StepResult(model, SRefusal(Refusal(Gate.g2Graph, 'teleport',
              'no router leads to "$viewId"')));
        }
        final stepped = Eval.pulse(model.rt, [Write(at, VStr(viewId))]);
        return _record(model, stepped, msg, history);

      case MsgClockTicked(deltaMs: final delta):
        final clockId = model.doc.clock;
        if (clockId == null) {
          return StepResult(
              model,
              SRefusal(Refusal(Gate.g2Graph, 'clock.tick',
                  'document has no clock cell')));
        }
        final cur = model.rt.cells[clockId];
        final next = switch (cur) {
          VInt(value: final v) => VInt(v + deltaMs),
          _ => VInt(deltaMs),
        };
        final stepped = Eval.pulse(model.rt, [Write(clockId, next)]);
        return _record(model, stepped, msg, history);
    }
  }

  static StepResult _record(
      Model model, Stepped stepped, Msg msg, RtHistory? history) {
    switch (stepped) {
      case SOk(rt: final next):
        final newModel = model.withRt(next);
        if (history != null) {
          history.push(_labelFor(msg), next, event: _eventFor(msg));
        }
        return StepResult(newModel, stepped);
      case SRefusal():
        return StepResult(model, stepped);
    }
  }

  static String _labelFor(Msg msg) => switch (msg) {
        MsgPressed(id: final id) => 'Press "$id"',
        MsgEdited(id: final id, text: final t) =>
          '$id ← "${t.length > 24 ? '${t.substring(0, 24)}…' : t}"',
        MsgPulsed(writes: final w) => 'Pulse ${w.length} write(s)',
        MsgTeleported(viewId: final v) => 'Teleport → $v',
        MsgClockTicked(deltaMs: final d) => 'Clock +${d}ms',
      };

  static DevEvent _eventFor(Msg msg) => switch (msg) {
        MsgPressed(id: final id) => DevPressed(id, ''),
        MsgEdited(id: final id, text: final t) => DevEdited(id, t),
        MsgPulsed() => const DevInitial(),
        MsgTeleported(viewId: final v) => DevTeleported(v),
        MsgClockTicked() => const DevInitial(),
      };

  /// Find the router cell that controls the screen named [viewId].
  static String? _routerCellFor(App doc, String viewId) {
    String? found;
    void walk(NodeKind k) {
      if (found != null) return;
      switch (k) {
        case NScreen(at: final at, kids: final kids):
          if (kids.any((c) => c.id == viewId)) {
            found = at;
            return;
          }
          for (final c in kids) {
            walk(c.k);
          }
        case NStack(kids: final kids) ||
              NEach(kids: final kids) ||
              NGrid(kids: final kids) || NIf(kids: final kids):
          for (final c in kids) {
            walk(c.k);
          }
        case NText() || NButton() || NInput() || NImg() || NPath() || NIf():
          break;
      }
    }

    walk(doc.root.k);
    return found;
  }
}
