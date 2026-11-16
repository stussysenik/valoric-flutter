import 'package:valoric/src/builder/templates.dart';
import 'package:valoric/src/eval/eval.dart';
import 'package:valoric/src/ir/ir.dart' hide Path;

void main() {
  final app = templateGallery.firstWhere((t) => t.id == 'todo').appBuilder();
  final rt = Eval.init(app);
  final exp = templateGallery.firstWhere((t) => t.id == 'expenses').appBuilder();
  var ert = Eval.init(exp);
  ert = (Eval.pulse(ert, const [
    Write('draft-label', VStr('Tea')),
    Write('draft-amount', VStr('3')),
  ]) as SOk).rt;
  final r3 = Eval.press(ert, 'exp-form-add');
  print(r3 is SRefusal ? 'EXP REFUSAL: ${(r3 as SRefusal).refusal.msg}' : 'exp add OK');

  final store = templateGallery.firstWhere((t) => t.id == 'store').appBuilder();
  var srt = Eval.init(store);
  final r2 = Eval.press(srt, 'shop-card-add__p1');
  print(r2 is SRefusal ? 'SHOP REFUSAL: ${(r2 as SRefusal).refusal.msg}' : 'shop add OK');
}
