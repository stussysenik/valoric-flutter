// Convex session store — web/non-web conditional export.
//
// Web persists userId + email to localStorage so a refresh keeps the session.
// Non-web (desktop/mobile) uses an in-memory stub — Convex is a web feature
// today, so non-web builds never read or write these.

export 'convex_session_stub.dart' if (dart.library.html) 'convex_session_web.dart';
