// Stub implementation of [WebPreview] for non-web platforms.
//
// The real implementation lives in `web_preview_web.dart` and uses
// `dart:html` + `HtmlElementView`, which do not exist on mobile/desktop.
// `builder_screen.dart` imports this file *conditionally* (see the parent
// `web_preview.dart`), so the VM test runner never touches `dart:html`.
// At runtime we surface an honest "available on web" box — same behaviour as
// the `!kIsWeb` branch the real widget paints.

import 'package:flutter/material.dart';

/// A web preview widget. On non-web platforms this is a no-op placeholder that
/// tells the user where to find the live preview.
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
  @override
  Widget build(BuildContext context) {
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
}
