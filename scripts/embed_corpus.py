#!/usr/bin/env python3
"""Embed assets/corpus/todos.json as a Dart const string.

The Flutter web asset loader can truncate assets served by some static
servers (observed: loadString returns only the first 4 bytes). Embedding the
corpus as a compile-time const makes the demo fully self-contained — no
server / asset-pipeline dependency at runtime.

Regenerates lib/src/corpus/todos_corpus.dart. The byte content is identical
to the on-disk JSON; this only adds Dart string escaping.
"""
import json
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent
src = root / "assets" / "corpus" / "todos.json"
dst = root / "lib" / "src" / "corpus" / "todos_corpus.dart"

content = src.read_text().strip()
json.loads(content)  # validate it is well-formed JSON

# Escape for the chosen quote char: always escape backslash; escape the quote
# char itself and tabs. Escaping the *other* quote char is unnecessary and the
# Dart analyzer flags it.
use_single = "'" not in content
quote = "'" if use_single else '"'
escaped = content.replace("\\", "\\\\")
if use_single:
  escaped = escaped.replace("'", "\\'")
else:
  escaped = escaped.replace('"', '\\"')
escaped = escaped.replace("\t", "\\t")

dst.write_text(
    "// Embedded canonical todos corpus — the Valoric kernel's reference "
    "document.\n"
    "//\n"
    "// This is a verbatim embed of assets/corpus/todos.json so the demo is "
    "fully self-contained\n"
    "// and loads without depending on the Flutter web asset pipeline "
    "(whose loader can truncate\n"
    "// assets served by some static servers). The byte content is identical "
    "to the on-disk file;\n"
    "// regenerate with:\n"
    "//   python3 scripts/embed_corpus.py\n"
    "//\n"
    "// Parsed and evaluated by the same IR + Eval + Emit path the on-disk "
    "file uses.\n"
    "\n"
    'const String kTodosCorpus = ' + quote + escaped + quote + ';\n'
)
print(f"wrote {dst} ({dst.stat().st_size} bytes)")
