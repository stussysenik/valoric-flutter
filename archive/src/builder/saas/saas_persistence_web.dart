// Web SaaS persistence — localStorage (mirrors `persistence_web.dart`).
//
// The SaaS layer persists under its own key (`valoric_saas`) so it never
// collides with the project layer's `valoric_projects` key.

// ignore: deprecated_member_use
import 'dart:html' as html;

import 'saas_persistence_interface.dart';

const String _key = 'valoric_saas';

/// Creates the platform-appropriate [SaasPersistence] implementation.
SaasPersistence createSaasPersistence() => SaasWebPersistence();

/// Web SaaS persistence — survives page reload via localStorage.
class SaasWebPersistence implements SaasPersistence {
  @override
  String? load() => html.window.localStorage[_key];

  @override
  void save(String json) => html.window.localStorage[_key] = json;

  @override
  void clear() => html.window.localStorage.remove(_key);
}
