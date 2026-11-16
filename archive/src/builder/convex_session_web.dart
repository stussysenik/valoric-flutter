// Web implementation of ConvexSession — localStorage-backed.
//
// Two keys: `convex_user_id` and `convex_user_email`. Writes are synchronous
// localStorage calls; reads return the current value or null.

// ignore: deprecated_member_use
import 'dart:html' as html;

class ConvexSession {
  static const _userIdKey = 'convex_user_id';
  static const _userEmailKey = 'convex_user_email';

  String? get userId => html.window.localStorage[_userIdKey];

  set userId(String? value) {
    if (value == null) {
      html.window.localStorage.remove(_userIdKey);
    } else {
      html.window.localStorage[_userIdKey] = value;
    }
  }

  String? get email => html.window.localStorage[_userEmailKey];

  set email(String? value) {
    if (value == null) {
      html.window.localStorage.remove(_userEmailKey);
    } else {
      html.window.localStorage[_userEmailKey] = value;
    }
  }

  void clear() {
    html.window.localStorage.remove(_userIdKey);
    html.window.localStorage.remove(_userEmailKey);
  }

  bool get isSignedIn => (userId?.isNotEmpty ?? false);

  /// Reads `?session_id=...` from the current URL. Returns null if absent.
  String? sessionIdFromUrl() {
    final uri = Uri.tryParse(html.window.location.href);
    return uri?.queryParameters['session_id'];
  }

  /// Clears the `session_id` query param from the URL without a reload.
  void clearSessionIdFromUrl() {
    final uri = Uri.tryParse(html.window.location.href);
    if (uri == null) return;
    final cleaned = uri.replace(queryParameters: {
      ...uri.queryParameters,
      'session_id': null,
    });
    html.window.history.replaceState(null, '', cleaned.toString());
  }
}
