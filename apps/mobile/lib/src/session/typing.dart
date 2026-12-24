import 'dart:math' as math;

import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:characters/characters.dart';

/// What to do on the PC so that its text follows the text on the phone.
sealed class TypingAction {
  const TypingAction();
}

class TypeText extends TypingAction {
  const TypeText(this.text);

  final String text;

  @override
  bool operator ==(Object other) => other is TypeText && other.text == text;

  @override
  int get hashCode => text.hashCode;

  /// Length only: this is what the user types.
  @override
  String toString() => 'TypeText(${text.length})';
}

class PressKey extends TypingAction {
  const PressKey(this.key, [this.count = 1]);

  final RemoteKey key;
  final int count;

  @override
  bool operator ==(Object other) => other is PressKey && other.key == key && other.count == count;

  @override
  int get hashCode => Object.hash(key, count);

  @override
  String toString() => 'PressKey(${key.name} x$count)';
}

/// Text in the phone's invisible input field, with the cursor position.
class TypingValue {
  const TypingValue(this.text, this.cursor);

  /// Characters in front of the cursor that the user never typed. Without them a keyboard
  /// has nothing to delete and Backspace would send nothing at all.
  static const String padding = '        ';
  static const TypingValue empty = TypingValue(padding, padding.length);

  final String text;
  final int cursor;

  TypingValue inserting(String inserted) =>
      TypingValue(text.replaceRange(cursor, cursor, inserted), cursor + inserted.length);

  /// Without the character in front of the cursor.
  TypingValue deleting() {
    final before = text.substring(0, cursor).characters.skipLast(1).toString();
    return TypingValue('$before${text.substring(cursor)}', before.length);
  }

  @override
  bool operator ==(Object other) =>
      other is TypingValue && other.text == text && other.cursor == cursor;

  @override
  int get hashCode => Object.hash(text, cursor);

  @override
  String toString() => 'TypingValue(${text.length}, $cursor)';
}

/// Computes the keystrokes that turn [before] into [after] (FR-22).
///
/// Android keyboards don't report keys. They replace pieces of text: a swipe inserts a whole
/// word, autocorrect rewrites the last one, a suggestion replaces what is being composed.
/// Comparing the two values handles all of these the same way.
List<TypingAction> diffTyping(TypingValue before, TypingValue after) {
  final old = before.text;
  final next = after.text;
  if (old == next) return _moveCursor(before.text, before.cursor, after.cursor);

  // Everything after the new cursor was there before, so the common end is looked for
  // first. This finds the right spot even in repeated letters ("aa" to "aaa").
  final maxCommon = math.min(old.length, next.length);
  var suffix = 0;
  final suffixLimit = math.min(maxCommon, math.max(0, next.length - after.cursor));
  while (suffix < suffixLimit &&
      old.codeUnitAt(old.length - 1 - suffix) == next.codeUnitAt(next.length - 1 - suffix)) {
    suffix++;
  }
  var prefix = 0;
  while (prefix < maxCommon - suffix && old.codeUnitAt(prefix) == next.codeUnitAt(prefix)) {
    prefix++;
  }
  prefix = _startOfCharacter(old, next, prefix);
  suffix = _startOfSuffix(old, next, suffix, prefix);

  final removed = old.substring(prefix, old.length - suffix);
  final inserted = next.substring(prefix, next.length - suffix);
  return [
    ..._moveCursor(old, before.cursor, old.length - suffix),
    if (removed.isNotEmpty) PressKey(RemoteKey.backspace, removed.characters.length),
    ..._type(inserted),
    ..._moveCursor(next, next.length - suffix, after.cursor),
  ];
}

/// Line breaks become the Enter key: programs react to the key, not to the character.
Iterable<TypingAction> _type(String text) sync* {
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  for (var i = 0; i < lines.length; i++) {
    if (i > 0) yield const PressKey(RemoteKey.enter);
    if (lines[i].isNotEmpty) yield TypeText(lines[i]);
  }
}

List<TypingAction> _moveCursor(String text, int from, int to) {
  if (from == to) return const [];
  final count = text.substring(math.min(from, to), math.max(from, to)).characters.length;
  return [PressKey(to < from ? RemoteKey.arrowLeft : RemoteKey.arrowRight, count)];
}

/// Two emoji can share their first half (a surrogate, or the base of a skin tone). The PC
/// deletes whole characters, so the edit must start where a character starts in both texts.
int _startOfCharacter(String old, String next, int prefix) {
  var position = prefix;
  while (position > 0 && !(_isBoundary(old, position) && _isBoundary(next, position))) {
    position--;
  }
  return position;
}

int _startOfSuffix(String old, String next, int suffix, int prefix) {
  var length = suffix;
  while (length > 0 &&
      !(_isBoundary(old, old.length - length) && _isBoundary(next, next.length - length))) {
    length--;
  }
  return length;
}

bool _isBoundary(String text, int index) {
  if (index <= 0 || index >= text.length) return true;
  // Only the neighbourhood matters; the whole text would make long texts slow.
  final start = math.max(0, index - 32);
  var position = start;
  for (final character in text.substring(start, math.min(text.length, index + 32)).characters) {
    if (position == index) return true;
    if (position > index) return false;
    position += character.length;
  }
  return position == index;
}

/// The key for a character typed while a modifier such as Ctrl is active, or null when there
/// is no such key and the character has to be typed as text.
RemoteKey? keyForCharacter(String character) {
  // Turkish keyboards produce these two where shortcuts mean the letter I.
  final text = character == 'ı' || character == 'İ' ? 'i' : character.toLowerCase();
  if (text.length != 1) return null;
  final code = text.codeUnitAt(0);
  if (code >= 0x61 && code <= 0x7A) return RemoteKey.values[RemoteKey.a.index + code - 0x61];
  if (code >= 0x30 && code <= 0x39) return RemoteKey.values[RemoteKey.digit0.index + code - 0x30];
  return switch (text) {
    ' ' => RemoteKey.space,
    '-' => RemoteKey.minus,
    '=' => RemoteKey.equal,
    ',' => RemoteKey.comma,
    '.' => RemoteKey.period,
    '/' => RemoteKey.slash,
    '+' => RemoteKey.plus,
    '\n' => RemoteKey.enter,
    _ => null,
  };
}
