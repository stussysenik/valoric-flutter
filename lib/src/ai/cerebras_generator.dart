// CEREBRAS API CREDENTIALS
//
// FUNCTIONALITY:
//
// 1. Flow: prompt → model → extract the outermost `{...}` → Canonical.parse → parseApp.
//
// 2. If parseApp refuses, the refusal (gate/path/msg) is fed back to the model as a
// correction turn, bounded by [maxRetries]. The parser is the judge: every document
// must pass both gates before it leaves this class, exactly like any other.

import 'dart:convert';
import 'package:http/http.dart' as http;

import '../canonical/canonical.dart';
import '../ir/ir.dart';
import '../ir/parse.dart';
import 'generator.dart';
import 'system_prompt.dart';

class CerebrasGenerator implements Generator {
  final String apiKey;
  final String baseUrl;
  final String model;
  final int maxRetries; // ??
  final http.Client _client; // ??

  CerebrasGenerator({
    required this.apiKey,
    this.baseUrl = 'https://api.cerebras.ai/v1',
    this.model = 'llama3.1-8b', // bruh
    this.maxRetries = 3, // Effect.ts, Temporal, rigorous enough?
    http.Client? client,
  }) : _client = client ?? http.Client();

  @override
  Future<Generated> generate(Prompt prompt) async {
    final messages = [
      {'role': 'system', 'content': kIrSystemPrompt}, // What kind of generated output is this?
      {'role': 'user', 'content': prompt.text}, // How about this?
    ];

    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      final text = await _chat(messages);
      final json = _extractObject(text);
      Canonical.parse(json); // throws CanonicalError if not "canonical" JSON
      final parsed = parseApp(json);
      switch (parsed) {
        case PApp():
          return Generated(json, attempts: attempt);
        case PRefusal(refusal: final r):
          // ?? - note: "feed the precise refusal back as a correction turn."
          messages.add({'role': 'assistant', 'content': text});
          messages.add({
            'role': 'user',
            'content':
                'That document was refused. Gate ${r.gate} at "${r.path}": ${r.msg}. '
                'Re-read the IR grammar rules and output a corrected document that passes both gates.',
          });
      }
    }
    throw GenerationException(
      'Generation refused after $maxRetries attempts. The last document did not pass the parser gates.',
      attempts: maxRetries,
    );
  }

  Future<String> _chat(List<Map<String, String>> messages) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': model,
        'messages': messages,
        'temperature': 0.2,
        'max_tokens': 4096,
      }),
    );
    if (res.statusCode != 200) {
      throw GenerationException('Cerebras HTTP ${res.statusCode}: ${res.body}');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = body['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw GenerationException('Cerebras returned no choices.');
    }
    return (choices.first as Map<String, dynamic>)['message']['content']
        as String;
  }

  /// Pull the outermost balanced `{...}` out of whatever the model returned — it may
  /// wrap the document in prose or fences. Returns it verbatim for Canonical.parse.
  String _extractObject(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw GenerationException('Model output contained no JSON object.');
    }
    return text.substring(start, end + 1);
  }
}
