// Persistence abstraction for project storage.
//
// Conditional export: on web, this exports [WebPersistence] (localStorage);
// on other platforms, [StubPersistence] (in-memory). The [createPersistence]
// factory function returns the right implementation for the current platform.
//
// The persistence layer works with raw JSON strings — it knows nothing about
// the Project model. ProjectStore owns serialization. This avoids a circular
// dependency and keeps the seam isolated.

export 'persistence_interface.dart';
export 'persistence_stub.dart' if (dart.library.html) 'persistence_web.dart';
