import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/builder/templates.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/ir.dart' hide Path;

/// The gallery floor: every template is a finished app, not a mockup.
///
/// A template earns its place in the gallery only if:
///   1. its Dart builder yields an App (correct by construction — the old
///      JSON dialect drifted and every hand-written template refused),
///   2. the evaluator accepts it and produces a runtime,
///   3. node ids are unique across the tree (the eval namespace assumes it).
void main() {
  for (final t in templateGallery) {
    group('template "${t.id}"', () {
      late final App app = t.appBuilder();

      test('builds and evaluates without refusal', () {
        final rt = Eval.init(app);
        expect(rt.cells, isNotEmpty);
      });

      test('node ids are unique', () {
        final ids = <String>{};
        void walkNode(Node n) {
          expect(ids.add(n.id), isTrue, reason: 'duplicate node id "${n.id}"');
          final kids = switch (n.k) {
            NStack(:final kids) => kids,
            NGrid(:final kids) => kids,
            NEach(:final kids) => kids,
            NScreen(:final kids) => kids,
            NIf(:final kids) => kids,
            _ => const <ChildEntry>[],
          };
          for (final c in kids) {
            walkNode(Node(c.id, c.k, style: c.style, role: c.role));
          }
        }

        walkNode(app.root);
      });
    });
  }
}
