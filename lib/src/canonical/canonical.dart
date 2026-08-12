import 'json_value.dart';

/// A refusal located in canonical-document order. `path` is root-relative
/// ("$" is the whole document); `msg` names what was refused.
class CanonicalError implements Exception {
  final String path;
  final String msg;
  const CanonicalError(this.path, this.msg);
  @override
  String toString() => 'at $path: $msg';
}

/// Byte-stable JSON serialization and parsing. The ledger is integer-only:
/// a float is refused by name ("float unrepresentable in ledger v0"). Keys are
/// emitted in UTF-8 byte order, deterministically — two equal values always
/// serialize to the same bytes.
class Canonical {
  static String serialize(JsonValue v) {
    final buf = StringBuffer();
    _write(buf, v);
    return buf.toString();
  }

  static void _write(StringBuffer buf, JsonValue v) {
    switch (v) {
      case JNull():
        buf.write('null');
      case JBool(value: final b):
        buf.write(b ? 'true' : 'false');
      case JInt(value: final n):
        buf.write(n.toString());
      case JString(value: final s):
        buf.write(_escape(s));
      case JArray(items: final items):
        buf.write('[');
        for (var i = 0; i < items.length; i++) {
          if (i > 0) buf.write(',');
          _write(buf, items[i]);
        }
        buf.write(']');
      case JsonObject(map: final map):
        final keys = map.keys.toList();
        keys.sort(_compareUtf8);
        buf.write('{');
        for (var i = 0; i < keys.length; i++) {
          if (i > 0) buf.write(',');
          buf.write(_escape(keys[i]));
          buf.write(':');
          _write(buf, map[keys[i]] as JsonValue);
        }
        buf.write('}');
    }
  }

  /// Byte-wise UTF-8 code-unit comparison, mirroring Haxe's fastCodeAt loop.
  static int _compareUtf8(String a, String b) {
    final n = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < n; i++) {
      final ca = a.codeUnitAt(i);
      final cb = b.codeUnitAt(i);
      if (ca < cb) return -1;
      if (ca > cb) return 1;
    }
    if (a.length < b.length) return -1;
    if (a.length > b.length) return 1;
    return 0;
  }

  static String _escape(String s) {
    final buf = StringBuffer('"');
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      switch (c) {
        case 0x22:
          buf.write('\\"');
        case 0x5C:
          buf.write('\\\\');
        case 0x0A:
          buf.write('\\n');
        case 0x0D:
          buf.write('\\r');
        case 0x09:
          buf.write('\\t');
        default:
          if (c < 0x20) {
            buf.write('\\u${c.toRadixString(16).padLeft(4, '0')}');
          } else {
            buf.writeCharCode(c);
          }
      }
    }
    buf.write('"');
    return buf.toString();
  }

  /// Parse a canonical document into a JsonValue. Throws CanonicalError on
  /// malformed input or a float (the one refusal the wire format names).
  static JsonValue parse(String s) {
    final pos = _Pos();
    final result = _parseValue(s, pos, r'$');
    _skipWhitespace(s, pos);
    if (pos.i < s.length) {
      throw CanonicalError('${pos.i}', 'unexpected trailing content');
    }
    return result;
  }

  static JsonValue _parseValue(String s, _Pos pos, String path) {
    _skipWhitespace(s, pos);
    if (pos.i >= s.length) {
      throw CanonicalError(path, 'unexpected end of input');
    }
    final c = s.codeUnitAt(pos.i);
    if (c == 0x7B) return _parseObject(s, pos, path);
    if (c == 0x5B) return _parseArray(s, pos, path);
    if (c == 0x22) return JString(_parseString(s, pos));
    if (c == 0x2D || (c >= 0x30 && c <= 0x39)) {
      return _parseNumber(s, pos, path);
    }
    if (c == 0x74) return _parseLiteral(s, pos, 'true', JBool(true));
    if (c == 0x66) return _parseLiteral(s, pos, 'false', JBool(false));
    if (c == 0x6E) return _parseLiteral(s, pos, 'null', const JNull());
    throw CanonicalError(path, 'unexpected character');
  }

  static JsonObject _parseObject(String s, _Pos pos, String path) {
    pos.i++;
    final map = <String, JsonValue>{};
    _skipWhitespace(s, pos);
    if (pos.i < s.length && s.codeUnitAt(pos.i) == 0x7D) {
      pos.i++;
      return JsonObject(map);
    }
    while (true) {
      _skipWhitespace(s, pos);
      if (pos.i >= s.length || s.codeUnitAt(pos.i) != 0x22) {
        throw CanonicalError(path, 'expected string key');
      }
      final key = _parseString(s, pos);
      _skipWhitespace(s, pos);
      if (pos.i >= s.length || s.codeUnitAt(pos.i) != 0x3A) {
        throw CanonicalError(path, 'expected ":"');
      }
      pos.i++;
      map[key] = _parseValue(s, pos, '$path.$key');
      _skipWhitespace(s, pos);
      if (pos.i >= s.length) {
        throw CanonicalError(path, 'unexpected end in object');
      }
      final c = s.codeUnitAt(pos.i);
      if (c == 0x7D) {
        pos.i++;
        break;
      }
      if (c == 0x2C) {
        pos.i++;
        continue;
      }
      throw CanonicalError(path, 'expected "," or "}"');
    }
    return JsonObject(map);
  }

  static JArray _parseArray(String s, _Pos pos, String path) {
    pos.i++;
    final items = <JsonValue>[];
    _skipWhitespace(s, pos);
    if (pos.i < s.length && s.codeUnitAt(pos.i) == 0x5D) {
      pos.i++;
      return JArray(items);
    }
    var index = 0;
    while (true) {
      _skipWhitespace(s, pos);
      items.add(_parseValue(s, pos, '$path[$index]'));
      index++;
      _skipWhitespace(s, pos);
      if (pos.i >= s.length) {
        throw CanonicalError(path, 'unexpected end in array');
      }
      final c = s.codeUnitAt(pos.i);
      if (c == 0x5D) {
        pos.i++;
        break;
      }
      if (c == 0x2C) {
        pos.i++;
        continue;
      }
      throw CanonicalError(path, 'expected "," or "]"');
    }
    return JArray(items);
  }

  static String _parseString(String s, _Pos pos) {
    pos.i++;
    final buf = StringBuffer();
    while (pos.i < s.length) {
      final c = s.codeUnitAt(pos.i);
      if (c == 0x22) {
        pos.i++;
        break;
      }
      if (c == 0x5C) {
        pos.i++;
        if (pos.i >= s.length) {
          throw CanonicalError('${pos.i}', 'unexpected end in string escape');
        }
        final e = s.codeUnitAt(pos.i);
        switch (e) {
          case 0x22:
          case 0x5C:
          case 0x2F:
            buf.writeCharCode(e);
          case 0x6E:
            buf.write('\n');
          case 0x72:
            buf.write('\r');
          case 0x74:
            buf.write('\t');
          case 0x75:
            final hex = s.substring(pos.i + 1, pos.i + 5);
            pos.i += 4;
            final code = int.tryParse(hex, radix: 16);
            if (code == null) {
              throw CanonicalError('${pos.i}', 'invalid unicode escape');
            }
            buf.writeCharCode(code);
          default:
            throw CanonicalError('${pos.i}', 'invalid escape');
        }
      } else {
        buf.writeCharCode(c);
      }
      pos.i++;
    }
    return buf.toString();
  }

  static JInt _parseNumber(String s, _Pos pos, String path) {
    final start = pos.i;
    if (pos.i < s.length && s.codeUnitAt(pos.i) == 0x2D) pos.i++;
    while (pos.i < s.length) {
      final c = s.codeUnitAt(pos.i);
      if (c >= 0x30 && c <= 0x39) {
        pos.i++;
        continue;
      }
      break;
    }
    if (pos.i < s.length && s.codeUnitAt(pos.i) == 0x2E) {
      throw CanonicalError(path, 'float unrepresentable in ledger v0');
    }
    if (pos.i < s.length) {
      final c = s.codeUnitAt(pos.i);
      if (c == 0x65 || c == 0x45) {
        throw CanonicalError(path, 'float unrepresentable in ledger v0');
      }
    }
    final n = int.tryParse(s.substring(start, pos.i));
    if (n == null) {
      throw CanonicalError(path, 'invalid number');
    }
    return JInt(n);
  }

  static JsonValue _parseLiteral(
      String s, _Pos pos, String expected, JsonValue result) {
    if (s.substring(pos.i, pos.i + expected.length) == expected) {
      pos.i += expected.length;
      return result;
    }
    throw CanonicalError('${pos.i}', 'expected "$expected"');
  }

  static void _skipWhitespace(String s, _Pos pos) {
    while (pos.i < s.length) {
      final c = s.codeUnitAt(pos.i);
      if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D) {
        pos.i++;
        continue;
      }
      break;
    }
  }
}

class _Pos {
  int i = 0;
}

/// Module-level convenience so JsonValue.toString and Ir code can call
/// `canonical(v)` directly, matching the Haxe idiom.
String canonical(JsonValue v) => Canonical.serialize(v);
