// Web preview — renders the generated HTML app in-app using Flutter's
// HtmlElementView platform view. This lets the user see the exported web app
// live inside the builder, with full JS/CSS support.
//
// Platform split:
//   - `web_preview_web.dart` — the real implementation (`dart:html`). Only
//     compiled on Flutter web.
//   - `web_preview_stub.dart` — an honest placeholder for mobile/desktop.
//   - This file imports one of the two *conditionally* (see below), so the VM
//     test runner and non-web builds never link `dart:html`. It then owns the
//     platform-independent chrome (`RefreshableWebPreview`, `SplitWebPreview`).

import 'package:flutter/material.dart';

import 'web_preview_stub.dart'
    if (dart.library.js_interop) 'web_preview_web.dart';

/// A refreshable web preview — rebuilds the iframe on each HTML change.
/// The key forces HtmlElementView to recreate the platform view when
/// the HTML content changes, ensuring a clean re-render.
class RefreshableWebPreview extends StatelessWidget {
  final String html;
  final double? height;

  const RefreshableWebPreview({
    super.key,
    required this.html,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    // KeyedWebPreview forces recreation when HTML changes
    return KeyedSubtree(
      key: ValueKey(html.hashCode),
      child: WebPreview(
        html: html,
        height: height,
      ),
    );
  }
}

/// A split-pane web preview — shows the HTML source on the left, the live
/// preview on the right. The best way to demonstrate the full end-to-end
/// pipeline: prompt → IR → HTML → rendered app.
class SplitWebPreview extends StatelessWidget {
  final String html;

  const SplitWebPreview({super.key, required this.html});

  @override
  Widget build(BuildContext context) {
    final fg = const Color(0xFF111827);
    final fgMuted = const Color(0xFF6B7280);

    return Expanded(
      child: Row(
        children: [
          // Source panel
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      border:
                          Border(bottom: BorderSide(color: Colors.grey.shade300)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.code, size: 14, color: fgMuted),
                        const SizedBox(width: 6),
                        Text(
                          'Generated HTML',
                          style: TextStyle(
                              color: fg,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Text(
                          '${html.length} bytes',
                          style: TextStyle(color: fgMuted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(
                        html,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Color(0xFF374151),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Preview panel
          Expanded(
            flex: 3,
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: Colors.grey.shade300)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.visibility_outlined,
                          size: 14, color: fgMuted),
                      const SizedBox(width: 6),
                      Text(
                        'Live Preview',
                        style: TextStyle(
                            color: fg,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Color(0xFF166534),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: WebPreview(html: html),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
