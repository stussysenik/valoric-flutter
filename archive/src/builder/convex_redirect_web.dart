// ignore: deprecated_member_use
import 'dart:html' as html;

/// Navigate the browser to [url]. Used to redirect to Stripe Checkout.
void redirectToUrl(String url) {
  html.window.location.href = url;
}
