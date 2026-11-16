import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart' hide Path;
import 'package:valoric/src/builder/templates.dart';

void main() {
  for (final t in templateGallery) {
    if (t.irJson.isEmpty) continue;
    final r = parseApp(t.irJson);
    final ok = r is PApp;
    print('${ok ? "OK  " : "FAIL"} ${t.id}');
    if (!ok) print('     ${(r as PRefusal).refusal.msg}');
  }
}
