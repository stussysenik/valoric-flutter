// The generation seam — one interface, two implementations (mock + Cerebras).
//
// A [Generator] turns a natural-language prompt into a Valoric IR JSON document.
// The kernel (parseApp → Eval → ValoricApp) does every bit of rendering; this
// layer is purely the prompt→JSON bridge. Keeping it a single seam means the
// builder UI never knows or cares which provider produced the document.

/// A prompt to generate from. [text] is the user's natural-language request;
/// [prior] is the IR JSON of the previous generation, empty on the first pass —
// a provider may use it to iterate on an existing document.
class Prompt {
  final String text;
  final String prior;
  const Prompt(this.text, {this.prior = ''});
}

/// The result of a generation attempt. [json] is the raw IR document text; [attempts]
// is how many model turns it took (1 = first try, >1 = self-corrections); [fromCache]
// marks a deterministic mock hit so the UI can skip the "generating" animation.
class Generated {
  final String json;
  final int attempts;
  final bool fromCache;
  const Generated(this.json, {this.attempts = 1, this.fromCache = false});
}

/// A generation that failed validation. [why] is the refusal text to surface;
// [attempts] how many self-correction rounds were exhausted. Carried as a typed
// exception so callers handle it explicitly instead of string-matching.
class GenerationException implements Exception {
  final String why;
  final int attempts;
  const GenerationException(this.why, {this.attempts = 0});
  @override
  String toString() => why;
}

/// Lifecycle states the builder UI renders differently for.
enum GenerationStatus { idle, generating, ready, refused, error }

/// The seam. Implementations must be stateless and re-entrant — the builder may
// call [generate] many times across a session.
abstract class Generator {
  /// Turn [prompt] into a Valoric IR JSON document. Returns [Generated] on success,
  /// throws [GenerationException] when the provider exhausts its self-correction
  /// budget without producing a document that passes both parser gates.
  Future<Generated> generate(Prompt prompt);
}
