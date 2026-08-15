// Non-web stub for SaasWorkspaceStore — avoids pulling dart:html into
// non-web builds (the test runner). The full store lives in workspace_store.dart
// and is only imported on web via the conditional import in builder_screen.dart.

import 'models.dart';

/// Stub SaaS workspace store — in-memory, no persistence, no network.
/// Used on non-web platforms where dart:html is unavailable.
class SaasWorkspaceStore {
  Account? _account;
  final List<void Function()> _listeners = [];

  Account? get account => _account;
  bool get isSignedIn => _account != null;

  void addListener(void Function() fn) => _listeners.add(fn);
  void removeListener(void Function() fn) => _listeners.remove(fn);

  void signIn({required String email, required String name}) {
    _account = Account(id: 'a0', email: email, name: name, createdAt: DateTime.now());
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }

  void signOut() {
    _account = null;
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }
}
