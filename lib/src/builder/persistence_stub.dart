// Stub persistence for non-web platforms — in-memory, non-persistent.
//
// On mobile/desktop, projects live in memory and are lost on restart. The web
// build gets real persistence via [WebPersistence] through the conditional
// export in `persistence.dart`.

import 'persistence_interface.dart';

/// In-memory persistence stub. Data is lost on restart.
class StubPersistence implements Persistence {
  String? _data;

  @override
  String? loadProjects() => _data;

  @override
  void saveProjects(String json) {
    _data = json;
  }

  @override
  void clear() {
    _data = null;
  }
}

/// Factory function — returns the stub persistence instance.
Persistence createPersistence() => StubPersistence();
