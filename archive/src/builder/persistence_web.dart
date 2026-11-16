// Web persistence — localStorage via `dart:html`.
//
// localStorage is synchronous, so the store stays synchronous. The key is
// namespaced ('valoric.projects') so it never collides with other apps on the
// same origin.
//
// Works with raw JSON strings — knows nothing about the Project model.
// ProjectStore owns serialization.

// ignore: deprecated_member_use
import 'dart:html' as html;

import 'persistence_interface.dart';

/// Web persistence using localStorage.
class WebPersistence implements Persistence {
  static const _key = 'valoric.projects';

  @override
  String? loadProjects() => html.window.localStorage[_key];

  @override
  void saveProjects(String json) {
    html.window.localStorage[_key] = json;
  }

  @override
  void clear() {
    html.window.localStorage.remove(_key);
  }
}

/// Factory function — returns the web persistence instance.
Persistence createPersistence() => WebPersistence();
