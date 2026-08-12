# Proposal: cerebras-repair-loop

## Why

The Cerebras generator's defining robustness feature is its self-correction loop:
when the model emits a document the parser refuses, the `(gate, path, msg)`
feedback is fed back as a correction turn and generation retries (bounded by
`maxRetries`). The parser is the judge — every document must pass both gates
before it leaves the class.

This loop existed in code but had no proof. A generation path that can't
demonstrate recovery from a refused document is a path that silently falls back
to brute force. Proving the loop — deterministically, with a fake HTTP client
(no live key, no network) — is what makes "AI generation" a verified claim
instead of an aspiration.

## What changes

Add `test/ai/cerebras_generator_test.dart`, which drives `CerebrasGenerator`
through a `MockClient` (from `package:http/testing`) that returns canned
OpenAI-shaped envelopes:

1. A refused first document is corrected on the second turn (`attempts == 2`),
   proving the refusal→feedback→retry loop recovers.
2. A valid first document returns on attempt 1 with no retry, proving the happy
   path doesn't waste a turn.
3. Exhausting every retry throws `GenerationException`, proving the bound holds.

Also fix a stale assertion in `preview_motion_test.dart` (it hard-coded the old
empty-state string, replaced in the builder-example-prompts increment).

## Migration

None — test-only.
