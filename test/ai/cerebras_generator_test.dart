// The Cerebras generator's proof is the self-correction loop: when the model emits
// a document the parser refuses, the (gate,path,msg) feedback is fed back as a
// correction turn and generation retries — the parser is the judge. This proves
// that loop recovers, deterministically, with a fake HTTP client: no live key, no
// network. The exhaustion path (all retries refuse) is proven separately.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:valoric/src/ai/cerebras_generator.dart';
import 'package:valoric/src/ai/generator.dart';
import 'package:valoric/src/ai/mock_generator.dart';

void main() {
  // A document that passes Canonical.parse (valid JSON, no floats) but fails a
  // parser gate — a bare `pad` at node level is an unknown key (style tokens
  // belong under the nested `style` seat, not on the node directly). The
  // cerebras loop must feed this refusal back and try again.
  const refusedDoc =
      '{"v":0,"cells":[],"edges":[],"root":{"id":"r","k":"stack","dir":"v",'
      '"pad":"NOT_A_MEASURE","gap":"within","kids":[]}}';

  // Wraps a document in the OpenAI-shaped envelope the client reads the
  // `choices[0].message.content` out of. The body is UTF-8 bytes (not Latin1)
  // because the documents contain characters like em-dashes.
  List<int> envelopeBytes(String content) =>
      utf8.encode('{"choices":[{"message":{"content":${jsonEncode(content)}}}]}');

  late int calls;
  late String recovery;

  // A real document from the mock generator — guaranteed to parse to a PApp,
  // so the second turn always recovers. The mock's landing page contains em-
  // dashes, so the fake client returns UTF-8 bytes with an explicit
  // content-type (application/json defaults to UTF-8 in http 1.6.0) rather than
  // the Latin1-decoded String Response constructor.
  setUpAll(() async {
    recovery =
        (await const MockGenerator().generate(Prompt('a landing page'))).json;
  });

  CerebrasGenerator gen(String firstResponse) => CerebrasGenerator(
        apiKey: 'test-key',
        client: MockClient((_) async {
          calls++;
          return http.Response.bytes(
            envelopeBytes(calls == 1 ? firstResponse : recovery),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

  setUp(() {
    calls = 0;
  });

  test('a refused first document is corrected on the second turn', () async {
    final generated = await gen(refusedDoc).generate(Prompt('anything'));

    // It took two model turns: the refusal, then the recovery.
    expect(generated.attempts, 2);
    expect(calls, 2);
    // And the returned document is the valid recovery, not the refusal.
    expect(generated.json, recovery);
  });

  test('a valid first document returns on attempt 1 with no retry', () async {
    final valid = recovery;
    final generated = await gen(valid).generate(Prompt('anything'));

    expect(generated.attempts, 1);
    expect(calls, 1);
    expect(generated.json, valid);
  });

  test('a truncated (FormatException) first output recovers on the second turn',
      () async {
    // The model hit max_tokens mid-string: an unbalanced, unterminated blob.
    // _ensureRequiredKeys' jsonDecode throws FormatException — the loop must
    // treat that as a recoverable correction turn, not an abort.
    const truncated =
        '{"v":0,"cells":[{"id":"a","ty":"str","init":"some long text that never '
        'finishes...';
    final generated = await gen(truncated).generate(Prompt('anything'));

    expect(generated.attempts, 2);
    expect(calls, 2);
    expect(generated.json, recovery);
  });

  test('a brace-less (FormatException) first output recovers on the second turn',
      () async {
    // Pure prose, no JSON object at all. _extractObject throws FormatException,
    // which the loop feeds back as "output a complete JSON document".
    const prose = 'Sure! Here is the app you asked for:';
    final generated = await gen(prose).generate(Prompt('anything'));

    expect(generated.attempts, 2);
    expect(calls, 2);
    expect(generated.json, recovery);
  });

  test('the surfaced refusal reason names gate, path, and message', () async {
    // All retries refuse with the *same* doc — the final GenerationException
    // must carry the last refusal's (gate,path,msg) so a caller can diagnose
    // the real grammar violation instead of a generic "did not pass".
    final generated = CerebrasGenerator(
      apiKey: 'test-key',
      maxRetries: 3,
      client: MockClient((_) async {
        return http.Response.bytes(
          envelopeBytes(refusedDoc),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    ).generate(Prompt('anything'));

    try {
      await generated;
      fail('expected GenerationException');
    } on GenerationException catch (e) {
      expect(e.why, contains('g1Shape'));
      expect(e.why, contains('root.pad'));
      expect(e.why, contains('unknown key'));
    }
  });

  test('exhausting every retry throws GenerationException', () async {
    var attempts = 0;
    final generated = CerebrasGenerator(
      apiKey: 'test-key',
      maxRetries: 3,
      client: MockClient((_) async {
        attempts++;
        return http.Response.bytes(
          envelopeBytes(refusedDoc),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    ).generate(Prompt('anything'));

    await expectLater(generated, throwsA(isA<GenerationException>()));
    expect(attempts, 3);
  });
}
