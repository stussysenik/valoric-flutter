// Non-web stub for ConvexSession — in-memory, no persistence.
//
// Convex is a web-only feature today. Non-web builds get a no-op session
// that reports "not signed in" and ignores writes.

class ConvexSession {
  String? _userId;
  String? _email;

  String? get userId => _userId;

  set userId(String? value) => _userId = value;

  String? get email => _email;

  set email(String? value) => _email = value;

  void clear() {
    _userId = null;
    _email = null;
  }

  bool get isSignedIn => (userId?.isNotEmpty ?? false);

  String? sessionIdFromUrl() => null;

  void clearSessionIdFromUrl() {}
}
