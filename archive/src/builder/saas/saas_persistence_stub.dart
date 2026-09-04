// In-memory SaaS persistence stub (non-web platforms).
//
// Mirrors `persistence_stub.dart`. State lives in memory and is lost on restart.

import 'saas_persistence_interface.dart';

/// Creates the platform-appropriate [SaasPersistence] implementation.
SaasPersistence createSaasPersistence() => SaasStubPersistence();

/// In-memory SaaS persistence — state is lost on restart.
class SaasStubPersistence implements SaasPersistence {
  String? _data;

  @override
  String? load() => _data;

  @override
  void save(String json) => _data = json;

  @override
  void clear() => _data = null;
}
