import 'json.dart';

/// Crockford base32: no I, L, O or U, so a code can be read aloud and typed.
const String kBase32Alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

String base32Encode(List<int> bytes) {
  final out = StringBuffer();
  var buffer = 0;
  var bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.write(kBase32Alphabet[(buffer >> bits) & 31]);
    }
    buffer &= (1 << bits) - 1;
  }
  if (bits > 0) out.write(kBase32Alphabet[(buffer << (5 - bits)) & 31]);
  return out.toString();
}

/// Upper-cases, drops separators and maps look-alikes (O to 0, I and L to 1).
String normalizeBase32(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    // Turkish keyboards produce these two for the letter I.
    final char = rune == 0x130 || rune == 0x131 ? 'I' : String.fromCharCode(rune).toUpperCase();
    if (char == '-' || char.trim().isEmpty) continue;
    final mapped = switch (char) {
      'O' => '0',
      'I' || 'L' => '1',
      _ => char,
    };
    if (!kBase32Alphabet.contains(mapped)) throw const ProtocolException('bad_code');
    out.write(mapped);
  }
  return out.toString();
}
