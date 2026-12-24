import 'package:ard_protocol/ard_protocol.dart';

final RegExp _controlCharacter = RegExp(r'[\x00-\x1f\x7f]');

/// Names and IDs are single-line text. PostgreSQL can't store NUL at all, so without this
/// check such a value would surface as a database error.
void requireNoControlCharacters(String value, String field) {
  if (_controlCharacter.hasMatch(value)) throw ProtocolException('bad_field', field);
}
