// Persistence abstraction for the B2B SaaS layer (account + organizations).
//
// Conditional export: on web, [SaasWebPersistence] (localStorage); on other
// platforms, [SaasStubPersistence] (in-memory). Mirrors `persistence.dart` for
// the project layer — the two layers persist under separate localStorage keys so
// they never collide.

export 'saas_persistence_interface.dart';
export 'saas_persistence_stub.dart' if (dart.library.html) 'saas_persistence_web.dart';
