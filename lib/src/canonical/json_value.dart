// Canonical JSON ADT. A JsonValue is one of six kinds — closed, like every
// other algebra in the kernel. Modeled as a sealed hierarchy so every switch
// over a JsonValue is exhaustive at compile time.
import 'canonical.dart';

sealed class JsonValue {
  const JsonValue();

  bool get isObject => this is JsonObject;
  bool get isArray => this is JArray;
  bool get isString => this is JString;
  bool get isInt => this is JInt;
  bool get isBool => this is JBool;
  bool get isNull => this is JNull;

  static JsonValue nullV() => JNull();
  static JsonValue boolV(bool b) => JBool(b);
  static JsonValue intV(int n) => JInt(n);
  static JsonValue stringV(String s) => JString(s);
  static JsonValue arrayV(List<JsonValue> items) => JArray(items);
  static JsonValue objectV(Map<String, JsonValue> map) => JsonObject(map);

  /// Structural equality via canonical serialization — two values are equal
  /// iff their byte-stable encodings are identical.
  @override
  bool operator ==(Object other) =>
      other is JsonValue && canonical(this) == canonical(other);

  @override
  int get hashCode => canonical(this).hashCode;

  @override
  String toString() => canonical(this);
}

class JNull extends JsonValue {
  const JNull();
}

class JBool extends JsonValue {
  final bool value;
  const JBool(this.value);
}

class JInt extends JsonValue {
  final int value;
  const JInt(this.value);
}

class JString extends JsonValue {
  final String value;
  const JString(this.value);
}

class JArray extends JsonValue {
  final List<JsonValue> items;
  const JArray(this.items);
}

class JsonObject extends JsonValue {
  final Map<String, JsonValue> map;
  const JsonObject(this.map);

  JsonValue? operator [](String key) => map[key];
}
