// CEREBRAS API CREDENTIALS
//
// FUNCTIONALITY:
//
// 1. Flow: prompt → model → extract the outermost `{...}` → Canonical.parse → parseApp.
//
// 2. A CanonicalError (malformed JSON) or a PRefusal (grammar violation) is fed
// back to the model as a correction turn, bounded by [maxRetries]. The parser is
// the judge: every document must pass both gates before it leaves this class.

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
    this.model = 'llama3.1-8b',
    // The model violates a grammar rule on most first attempts and the errors
    // vary per attempt (whack-a-mole: fixing one breaks another), so a single
    // correction turn rarely converges. 5 attempts balances the per-minute
    // token budget against the odds of satisfying every rule at once.
    this.maxRetries = 5,
    // Serialized IR runs ~3-4 bytes/token. A rich 18KB document (dashboard,
    // multi-screen) needs ~5-6K tokens of *output* alone — so 4096 silently
    // truncated complex apps mid-document. 16384 gives headroom; tweak via the
    // named arg if a larger document model ever needs it.
    this.maxTokens = 16384,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Output token budget. See constructor note — keep high enough that the
  /// longest realistic document isn't truncated.
  final int maxTokens;

  @override
  Future<Generated> generate(Prompt prompt) async {
    // The conversation always starts with the IR-grammar contract. When a
    // previous document is supplied (iteration / brownfield), we show it to
    // the model as the assistant's last turn so the next user instruction is
    // framed as a change to an existing app, not a greenfield build.
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': kIrSystemPrompt},
    ];
    if (prompt.prior.isNotEmpty) {
      messages.add({'role': 'assistant', 'content': prompt.prior});
    }
    messages.add({'role': 'user', 'content': prompt.text});

    Refusal? lastRefusal; // surfaced in the final exception for diagnostics
    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      final text = await _chat(messages);
      // Extraction/repair can throw a FormatException when the output is
      // truncated mid-document (max_tokens hit) or has unbalanced braces — the
      // same class of recoverable failure as a CanonicalError. Feed it back as
      // a correction turn instead of aborting; a truncated document often
      // completes on retry with a leaner structure.
      final String json;
      try {
        json = _ensureRequiredKeys(_extractObject(text));
      } on FormatException catch (e) {
        messages.add({'role': 'assistant', 'content': '[prior attempt]'});
        messages.add({
          'role': 'user',
          'content':
              'The output was not a complete JSON document: $e. '
              'Re-read the IR grammar rules and output a corrected, complete document.',
        });
        continue;
      }
      // Both failure modes are recoverable: a canonical error (malformed JSON —
      // an extra brace, a float where an int belongs) and a parser refusal (a
      // document that parses but breaks a grammar rule) get fed back as a
      // correction turn. Only a PApp passes; everything else retries bounded by
      // maxRetries. Aborting on the first malformed output would make the loop
      // succeed only on lucky first tries.
      try {
        Canonical.parse(json);
      } on CanonicalError catch (e) {
        // Correction turn. We do NOT echo the full output back — a rich app is
        // several K tokens, and echoing it on every retry would blow the context
        // window (the system prompt alone is ~3.6K tokens). A short placeholder
        // keeps the user/assistant alternation the API requires; the precise
        // error is enough for the model to locate and fix the defect.
        messages.add({'role': 'assistant', 'content': '[prior attempt]'});
        messages.add({
          'role': 'user',
          'content':
              'That document is not valid canonical JSON: at "${e.path}": ${e.msg}. '
              'Re-read the IR grammar rules and output a corrected document.',
        });
        continue;
      }
      final parsed = parseApp(json);
      switch (parsed) {
        case PApp():
          return Generated(json, attempts: attempt);
        case PRefusal(refusal: final r):
          lastRefusal = r;
          messages.add({'role': 'assistant', 'content': '[prior attempt]'});
          messages.add({
            'role': 'user',
            'content':
                'That document was refused. Gate ${r.gate} at "${r.path}": ${r.msg}. '
                'Re-read the IR grammar rules and output a corrected document that passes both gates.',
          });
      }
    }
    final detail = lastRefusal == null
        ? 'the last document did not pass the parser gates.'
        : 'last refusal: Gate ${lastRefusal.gate} at "${lastRefusal.path}": ${lastRefusal.msg}.';
    throw GenerationException(
      'Generation refused after $maxRetries attempts — $detail',
      attempts: maxRetries,
    );
  }

  Future<String> _chat(List<Map<String, String>> messages) async {
    // The per-minute token budget is shared across every call in a generation —
    // the system prompt, each self-correction retry — so a burst of retries can
    // trip a 429. A rate-limited request is not a failure; wait it out and retry
    // with backoff rather than aborting the whole generation. The budget resets
    // per minute, so the backoff spans ~65s to ride out a full window.
    const maxRateRetries = 4;
    final res = await _postWithBackoff(messages, maxRateRetries);
    if (res.statusCode != 200) {
      throw GenerationException('Cerebras HTTP ${res.statusCode}: ${res.body}');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = body['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw GenerationException('Cerebras returned no choices.');
    }
    final message = (choices.first as Map<String, dynamic>)['message']
        as Map<String, dynamic>;
    // Reasoning models (gpt-oss-120b, zai-glm-4.7) emit their answer in a
    // `reasoning` field and leave `content` empty. Read whichever carries it.
    final content = message['content'] as String?;
    if (content != null && content.isNotEmpty) return content;
    final reasoning = message['reasoning'] as String?;
    if (reasoning != null && reasoning.isNotEmpty) return reasoning;
    throw GenerationException('Cerebras returned no content or reasoning.');
  }

  /// POST with bounded exponential backoff on 429 (rate limit). Returns the
  /// final response — either 200 or a non-429 error the caller throws on.
  Future<http.Response> _postWithBackoff(
    List<Map<String, String>> messages,
    int rateRetries,
  ) async {
    var delay = const Duration(seconds: 5);
    for (var i = 0; i <= rateRetries; i++) {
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
          'max_tokens': maxTokens,
          // Constrain output to a JSON object. This eliminates the whole class
          // of syntax failures (mismatched braces, invented schema keys, a
          // string where the grammar wants an object) that free-form generation
          // produced — the model can now only fail on *meaning*, and the
          // self-correction loop already recovers from semantic refusals.
          'response_format': {'type': 'json_object'},
        }),
      );
      if (res.statusCode != 429 || i == rateRetries) return res;
      await Future<void>.delayed(delay);
      delay *= 2;
    }
    throw StateError('unreachable');
  }

  /// Pull the outermost balanced `{...}` out of whatever the model returned — it may
  /// wrap the document in prose or fences. Returns it verbatim for Canonical.parse.
  String _extractObject(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      // Throw FormatException, not GenerationException, so the retry loop's
      // extraction catch treats a brace-less output as a recoverable correction
      // turn (ask for a JSON document) rather than aborting the whole attempt.
      throw const FormatException('Model output contained no JSON object.');
    }
    return text.substring(start, end + 1);
  }

  /// Enforce the documented "all four keys required" contract. A model that
  /// emits a no-edge app routinely drops the `edges` key (and occasionally
  /// `cells`) — the self-correction turn does not fix that habit, so we repair
  /// it: an absent `edges` or `cells` is unambiguously `[]`. `v` and `root` are
  /// never defaulted — if those are missing the document is broken, not partial.
  String _ensureRequiredKeys(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    if (map.containsKey('edges') && map.containsKey('cells')) return json;
    if (!map.containsKey('edges')) map['edges'] = <dynamic>[];
    if (!map.containsKey('cells')) map['cells'] = <dynamic>[];
    return jsonEncode(map);
  }
}
