// Stripe redirect helper — web/non-web conditional export.
//
// Web: sets window.location.href to navigate to the Stripe Checkout URL.
// Non-web: no-op (Convex/Stripe is a web-only feature today).

export 'convex_redirect_stub.dart' if (dart.library.html) 'convex_redirect_web.dart';
