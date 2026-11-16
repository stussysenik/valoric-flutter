// Web implementation of [WebPreview] — renders the generated HTML app in-app
// using Flutter's HtmlElementView platform view. This is the only file in
// this module that touches `dart:html`; the parent `web_preview.dart` imports
// it *conditionally* so mobile/desktop builds and the VM test runner never do.
//
// On Flutter web, HtmlElementView embeds an iframe in the widget tree.
// The generated HTML (with imported JS/CSS) is injected into the iframe.
// This is how we demonstrate "import any .js, .css" — the iframe executes
// the exact same code that would run in the standalone HTML export.
//
// Architecture:
//   - HtmlElementView with viewType 'valoric-web-preview'
//   - The iframe's srcdoc is set to the generated HTML
//   - Each refresh creates a new iframe (no stale state)
//   - This is the seam between the Flutter kernel and the web target:
//     the kernel produces IR, WebEmit produces HTML, this renders it.

// ignore: deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A web preview widget that renders HTML in an iframe via HtmlElementView.
/// Only works on Flutter web — returns an informative box on other platforms.
class WebPreview extends StatefulWidget {
  final String html;
  final double? height;
  final double? width;
  final void Function(String message)? onMessage;

  const WebPreview({
    super.key,
    required this.html,
    this.height,
    this.width,
    this.onMessage,
  });

  @override
  State<WebPreview> createState() => _WebPreviewState();
}

class _WebPreviewState extends State<WebPreview> {
  static const _viewType = 'valoric-web-preview';
  html.IFrameElement? _iframe;
  final int _renderCount = 0;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _registerViewFactory();
    }
  }

  void _registerViewFactory() {
    // ignore: undefined_prefixed_name
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) {
        final iframe = html.IFrameElement()
          ..id = 'valoric-web-preview-$_renderCount'
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..srcdoc = widget.html
          ..allowFullscreen = true
          ..setAttribute('sandbox',
              'allow-scripts allow-same-origin allow-forms allow-popups');
        _iframe = iframe;

        // Listen for messages from the iframe
        html.window.addEventListener('message', (event) {
          if (event is html.MessageEvent) {
            widget.onMessage?.call(event.data.toString());
          }
        });

        return iframe;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return Container(
        height: widget.height ?? 600,
        width: widget.width,
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.language, size: 32, color: Color(0xFF9CA3AF)),
              SizedBox(height: 8),
              Text(
                'Web preview available on Flutter web',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      height: widget.height ?? 600,
      width: widget.width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: HtmlElementView(
        viewType: _viewType,
      ),
    );
  }

  @override
  void dispose() {
    _iframe?.remove();
    super.dispose();
  }
}
