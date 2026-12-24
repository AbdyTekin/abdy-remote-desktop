import 'dart:convert';

/// Thrown for every malformed, unauthenticated or out-of-range input.
///
/// [code] is stable and safe to show or log. It never contains user content.
class ProtocolException implements Exception {
  const ProtocolException(this.code, [this.message = '']);

  final String code;
  final String message;

  @override
  String toString() => 'ProtocolException($code${message.isEmpty ? '' : ': $message'})';
}

/// Typed access to a decoded JSON object. This is the only place where the untyped
/// output of [jsonDecode] is inspected.
class JsonReader {
  const JsonReader(this.raw);

  factory JsonReader.parse(String text, {int maxLength = 1 << 20}) {
    if (text.length > maxLength) throw const ProtocolException('too_large');
    final Object? value;
    try {
      value = jsonDecode(text);
    } on FormatException {
      throw const ProtocolException('bad_json');
    }
    return JsonReader.of(value);
  }

  factory JsonReader.of(Object? value) {
    if (value is! Map<String, Object?>)
      throw const ProtocolException('bad_json', 'object expected');
    return JsonReader(value);
  }

  final Map<String, Object?> raw;

  bool has(String key) => raw[key] != null;

  String string(String key, {int max = 4096, bool allowEmpty = false}) {
    final value = raw[key];
    if (value is! String) throw ProtocolException('bad_field', key);
    if (value.length > max || (!allowEmpty && value.isEmpty)) {
      throw ProtocolException('bad_field', key);
    }
    return value;
  }

  String? stringOrNull(String key, {int max = 4096}) =>
      has(key) ? string(key, max: max, allowEmpty: true) : null;

  int integer(String key, {int min = -0x1FFFFFFFFFFFFF, int max = 0x1FFFFFFFFFFFFF}) {
    final value = raw[key];
    if (value is! int || value < min || value > max) throw ProtocolException('bad_field', key);
    return value;
  }

  int? integerOrNull(String key, {int min = -0x1FFFFFFFFFFFFF, int max = 0x1FFFFFFFFFFFFF}) =>
      has(key) ? integer(key, min: min, max: max) : null;

  double number(String key, {double min = -1e15, double max = 1e15}) {
    final value = raw[key];
    if (value is! num) throw ProtocolException('bad_field', key);
    final result = value.toDouble();
    if (!result.isFinite || result < min || result > max) {
      throw ProtocolException('bad_field', key);
    }
    return result;
  }

  double? numberOrNull(String key, {double min = -1e15, double max = 1e15}) =>
      has(key) ? number(key, min: min, max: max) : null;

  bool boolean(String key) {
    final value = raw[key];
    if (value is! bool) throw ProtocolException('bad_field', key);
    return value;
  }

  JsonReader object(String key) => JsonReader.of(raw[key]);

  List<T> list<T>(String key, T Function(Object? item) decode, {int max = 1000}) {
    final value = raw[key];
    if (value is! List<Object?> || value.length > max) throw ProtocolException('bad_field', key);
    return value.map(decode).toList(growable: false);
  }

  T enumValue<T extends Enum>(String key, List<T> values) => enumByName(values, raw[key], key);
}

/// Looks up an enum by wire name and rejects anything unknown.
T enumByName<T extends Enum>(List<T> values, Object? name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw ProtocolException('bad_field', field);
}

/// Deterministic JSON with sorted keys, so both ends sign the same bytes.
String canonicalJson(Object? value) {
  final buffer = StringBuffer();
  _writeCanonical(value, buffer);
  return buffer.toString();
}

void _writeCanonical(Object? value, StringBuffer out) {
  switch (value) {
    case final Map<String, Object?> map:
      final keys = map.keys.toList()..sort();
      out.write('{');
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) out.write(',');
        out
          ..write(jsonEncode(keys[i]))
          ..write(':');
        _writeCanonical(map[keys[i]], out);
      }
      out.write('}');
    case final List<Object?> list:
      out.write('[');
      for (var i = 0; i < list.length; i++) {
        if (i > 0) out.write(',');
        _writeCanonical(list[i], out);
      }
      out.write(']');
    case null || bool() || int() || String():
      out.write(jsonEncode(value));
    case final double number when number.isFinite:
      out.write(jsonEncode(number));
    default:
      throw const ProtocolException('bad_json', 'value cannot be encoded');
  }
}
