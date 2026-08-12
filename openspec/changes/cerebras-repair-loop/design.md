# Design: cerebras-repair-loop

## Goal

Prove the Cerebras generator's self-correction loop with deterministic, offline
tests — no live API key, no network. The proof must show recovery, the happy
path, and bounded exhaustion.

## Approach — fake HTTP client

`CerebrasGenerator` accepts an `http.Client`. Tests inject a `MockClient` (from
`package:http/testing`) whose handler returns canned responses shaped like the
OpenAI chat-completions envelope the real client reads:

```
{"choices":[{"message":{"content": "<model text>"}}]}
```

The generator's flow is unchanged — `_chat` POSTs, reads `choices[0].message.
content`, extracts the outermost `{...}`, runs `Canonical.parse` then
`parseApp`. A `PRefusal` feeds the `(gate, path, msg)` back as a correction
turn; a `PApp` returns. So the test exercises the real code path exactly as a
live server would drive it.

### Encoding gotcha (resolved)

The mock generator's landing page contains em-dashes (U+2014). Two facts about the
`http` 1.6.0 client matter:

- `Response(String body, ...)` encodes the body as **Latin1**, mojibaking any
  non-Latin1 character. So the fake client must use `Response.bytes(bytes, ...)`,
  not the String constructor.
- `_encodingForHeaders` reads `headers['content-type']` **lowercase**. The header
  key must be `'content-type'`, not `'Content-Type'`, or it defaults to
  `application/octet-stream` → Latin1. With `content-type: application/json`,
  http 1.6.0 defaults to UTF-8 (json has no charset), decoding the em-dash
  correctly.

### Recovery document

The recovery (second-turn) document comes from the real `MockGenerator`, which
guarantees IR that parses to a `PApp`. The refusal document is a hand-written
valid-JSON doc with an invalid measure token (`pad: NOT_A_MEASURE`), which fails
Gate 1 deterministically.

## Verification

- `flutter test test/ai/cerebras_generator_test.dart` — all 3 cases green.
- `flutter test` — full suite green (31 tests).
- `flutter analyze` — 0 errors (the 53 `constant_identifier_names` notices in
  `style.dart` are intentional wire-token names, pre-existing, not regressions).
