// Shared state for the Store screen — holds the current target platform and
// selected category so they persist across tab switches and can be read by
// other parts of the app (e.g., the export pipeline).

import 'package:flutter/foundation.dart';

import 'store_data.dart';
import 'store_screen.dart';

/// Persistent state for the store — target platform + selected category.
class StoreScreenState extends ChangeNotifier {
  ExportTarget _target = ExportTarget.web;
  StoreCategory _category = StoreCategory.template;

  ExportTarget get target => _target;
  StoreCategory get category => _category;

  void setTarget(ExportTarget t) {
    if (_target != t) {
      _target = t;
      notifyListeners();
    }
  }

  void setCategory(StoreCategory c) {
    if (_category != c) {
      _category = c;
      notifyListeners();
    }
  }
}
