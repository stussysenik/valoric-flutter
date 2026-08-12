// The builder — the product surface. A v0-style prompt-and-preview: a prompt
// rail on the left, the live generated app in the center, the IR inspector on
// the right. State is minimal and owned here: the prompt, the last generated
// document, and the generation status. The generator seam is injected so this
// screen never knows or cares whether a document came from the mock or Cerebras.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../ai/cerebras_generator.dart';
import '../ai/generator.dart';
import '../ai/mock_generator.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'app_theme.dart';
import 'inspector_panel.dart';
import 'preview_canvas.dart';
import 'prompt_panel.dart';

class BuilderScreen extends StatefulWidget {
  final Generator generator;
  const BuilderScreen({super.key, required this.generator});

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  final _promptController = TextEditingController();
  GenerationStatus _status = GenerationStatus.idle;
  String? _rawJson;
  PApp? _parsed;
  String? _refusalText;
  final List<String> _history = [];
  DeviceFrame _device = DeviceFrame.desktop;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _status = GenerationStatus.generating;
      _refusalText = null;
    });
    if (_history.isEmpty || _history.first != text) {
      _history.insert(0, text);
    }

    try {
      final generated = await widget.generator.generate(Prompt(text));
      final parsed = parseApp(generated.json);
      if (!mounted) return;
      switch (parsed) {
        case PApp(app: final app):
          setState(() {
            _status = GenerationStatus.ready;
            _rawJson = generated.json;
            _parsed = PApp(app);
            _refusalText = null;
          });
        case PRefusal(refusal: final r):
          setState(() {
            _status = GenerationStatus.refused;
            _rawJson = generated.json;
            _parsed = null;
            _refusalText = 'Gate ${r.gate} at "${r.path}": ${r.msg}';
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = GenerationStatus.error;
        _refusalText = e.toString();
      });
    }
  }

  void _pickHistory(String prompt) {
    _promptController.text = prompt;
    _promptController.selection =
        TextSelection.collapsed(offset: prompt.length);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: BuilderTheme.dark,
      child: Scaffold(
        body: Column(
          children: [
            _TopBar(
              onCopyJson: _rawJson == null
                  ? null
                  : () => Clipboard.setData(ClipboardData(text: _rawJson!)),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 320,
                    child: PromptPanel(
                      controller: _promptController,
                      status: _status,
                      history: _history,
                      onChanged: (_) => setState(() {}),
                      onGenerate: _generate,
                      onPickHistory: _pickHistory,
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    flex: 3,
                    child: PreviewCanvas(
                      device: _device,
                      onDeviceChanged: (d) => setState(() => _device = d),
                      parsed: _parsed,
                      refusalText: _refusalText,
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  SizedBox(
                    width: 300,
                    child: InspectorPanel(
                      rawJson: _rawJson,
                      status: _status,
                      refusalText: _refusalText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback? onCopyJson;
  const _TopBar({this.onCopyJson});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: BuilderTheme.panelBg,
      child: Row(
        children: [
          const Text(
            'valoric',
            style: TextStyle(
              color: BuilderTheme.fg,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: BuilderTheme.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'builder',
              style: TextStyle(
                color: BuilderTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Spacer(),
          if (onCopyJson != null)
            TextButton.icon(
              onPressed: onCopyJson,
              icon: const Icon(Icons.copy_all, size: 16),
              label: const Text('Copy JSON'),
              style: TextButton.styleFrom(
                foregroundColor: BuilderTheme.fgMuted,
                textStyle: const TextStyle(fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

/// Resolves the generator from the runtime environment. `VALORIC_GENERATOR=cerebras`
/// uses the live Cerebras client (key from `CEREBRAS_API_KEY`); anything else falls
/// back to the offline mock so the builder always runs with no network. `main.dart`
/// reads the env and passes the key here — this function stays free of I/O so it's
/// trivially testable.
Generator resolveGenerator({String? cerebrasKey, http.Client? client}) {
  if (cerebrasKey != null && cerebrasKey.isNotEmpty) {
    return CerebrasGenerator(apiKey: cerebrasKey, client: client);
  }
  return const MockGenerator();
}
