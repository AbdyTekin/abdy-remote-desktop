import 'package:ard_mobile/src/session/sticky_modifiers.dart';
import 'package:ard_mobile/src/session/typing.dart';
import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';

/// Applies keystrokes the way an editor on the PC does.
class _Editor {
  _Editor(String text) : _before = text.characters.toList();

  final List<String> _before;
  final List<String> _after = [];

  void apply(List<TypingAction> actions) {
    for (final action in actions) {
      switch (action) {
        case TypeText(:final text):
          _before.addAll(text.characters);
        case PressKey(:final key, :final count):
          for (var i = 0; i < count; i++) {
            switch (key) {
              case RemoteKey.backspace:
                _before.removeLast();
              case RemoteKey.arrowLeft:
                _after.insert(0, _before.removeLast());
              case RemoteKey.arrowRight:
                _before.add(_after.removeAt(0));
              case RemoteKey.enter:
                _before.add('\n');
              default:
                fail('unexpected key ${key.name}');
            }
          }
      }
    }
  }

  String get text => [..._before, ..._after].join();
  int get cursor => _before.join().length;
}

void main() {
  /// Checks that the PC ends with the same text and the same cursor as the phone.
  void expectFollows(TypingValue before, TypingValue after) {
    final editor = _Editor(before.text);
    // Puts the editor's cursor where the phone's was.
    editor.apply(diffTyping(TypingValue(before.text, before.text.length), before));
    editor.apply(diffTyping(before, after));
    expect(editor.text, after.text);
    expect(editor.cursor, after.cursor);
  }

  TypingValue end(String text) => TypingValue(text, text.length);

  test('each letter goes out at once', () {
    expect(diffTyping(end('mer'), end('merh')), [const TypeText('h')]);
  });

  test('Turkish letters are sent as they are', () {
    expect(diffTyping(end(''), end('ğüşıİöç')), [const TypeText('ğüşıİöç')]);
  });

  test('backspace works on the padding, where nothing was typed', () {
    final after = TypingValue(TypingValue.padding.substring(1), TypingValue.padding.length - 1);
    expect(diffTyping(TypingValue.empty, after), [const PressKey(RemoteKey.backspace)]);
  });

  test('autocorrect replaces only the part that changed', () {
    expect(diffTyping(end('bir yanlis'), end('bir yanlış ')), [
      const PressKey(RemoteKey.backspace, 2),
      const TypeText('ış '),
    ]);
  });

  test('a swiped word arrives as a whole and can be replaced by a suggestion', () {
    expect(diffTyping(end('selam '), end('selam dünya')), [const TypeText('dünya')]);
    expectFollows(end('selam dünya'), end('selam dünyalar '));
    expectFollows(end('selam dünya'), end('selam Dünya'));
  });

  test('Enter is a key and not a character', () {
    expect(diffTyping(end('ls'), end('ls\n')), [const PressKey(RemoteKey.enter)]);
    expect(diffTyping(end(''), end('a\nb')), [
      const TypeText('a'),
      const PressKey(RemoteKey.enter),
      const TypeText('b'),
    ]);
  });

  test('one emoji is one backspace', () {
    expect(diffTyping(end('a👩‍💻'), end('a')), [const PressKey(RemoteKey.backspace)]);
    expect(diffTyping(end('👍🏽'), end('👍🏿')), [
      const PressKey(RemoteKey.backspace),
      const TypeText('👍🏿'),
    ]);
  });

  test('sliding on the space bar moves the cursor', () {
    expect(diffTyping(end('merhaba'), const TypingValue('merhaba', 4)), [
      const PressKey(RemoteKey.arrowLeft, 3),
    ]);
  });

  test('repeated letters are inserted at the cursor', () {
    expect(diffTyping(const TypingValue('aa', 1), const TypingValue('aaa', 2)), [
      const TypeText('a'),
    ]);
  });

  test('any edit leaves both sides equal', () {
    const texts = [
      '', 'a', 'ab', 'abc', 'aabb', 'abab', 'ğüşıİöç', 'bir iki', 'bir  iki', 'iki bir', //
      '👍', '👍👍', 'a👍b', '👩‍💻 kod', 'kod 👩‍💻', 'x\ny', 'e\u0301', 'é',
    ];
    for (final before in texts) {
      for (final after in texts) {
        for (final cursor in {0, after.length}) {
          expectFollows(end(before), TypingValue(after, cursor));
        }
      }
    }
  });

  test('keys that bypass the keyboard are mirrored', () {
    expect(const TypingValue('kod 👩‍💻!', 9).deleting(), const TypingValue('kod !', 4));
    expect(const TypingValue('ac', 1).inserting('b'), const TypingValue('abc', 2));
    expect(const TypingValue('', 0).deleting(), const TypingValue('', 0));
  });

  test('keys for shortcuts', () {
    expect(keyForCharacter('c'), RemoteKey.c);
    expect(keyForCharacter('Z'), RemoteKey.z);
    expect(keyForCharacter('ı'), RemoteKey.i);
    expect(keyForCharacter('İ'), RemoteKey.i);
    expect(keyForCharacter('7'), RemoteKey.digit7);
    expect(keyForCharacter('+'), RemoteKey.plus);
    expect(keyForCharacter('ş'), isNull);
    expect(keyForCharacter('👍'), isNull);
  });

  test('typed text never appears in a log', () {
    expect(const TypeText('parola').toString(), isNot(contains('parola')));
    expect(const TypingValue('parola', 3).toString(), isNot(contains('parola')));
  });

  group('StickyModifiers', () {
    late DateTime now;
    late StickyModifiers modifiers;

    setUp(() {
      now = DateTime(2026);
      modifiers = StickyModifiers(clock: () => now);
    });

    void tap(RemoteKey key, {int after = 1000}) {
      now = now.add(Duration(milliseconds: after));
      modifiers.tap(key);
    }

    test('one tap counts for the next key only', () {
      tap(RemoteKey.ctrl);
      expect(modifiers.stateOf(RemoteKey.ctrl), ModifierState.once);
      expect(modifiers.combine([RemoteKey.c]), [RemoteKey.ctrl, RemoteKey.c]);
      expect(modifiers.combine([RemoteKey.c]), [RemoteKey.c]);
    });

    test('a double tap locks until the next tap', () {
      tap(RemoteKey.shift);
      tap(RemoteKey.shift, after: 200);
      expect(modifiers.stateOf(RemoteKey.shift), ModifierState.locked);
      modifiers.combine([RemoteKey.a]);
      expect(modifiers.combine([RemoteKey.a]), [RemoteKey.shift, RemoteKey.a]);
      tap(RemoteKey.shift);
      expect(modifiers.isActive, isFalse);
    });

    test('a slow second tap switches it off again', () {
      tap(RemoteKey.alt);
      tap(RemoteKey.alt, after: 900);
      expect(modifiers.isActive, isFalse);
    });

    test('several modifiers keep their order and are not doubled', () {
      tap(RemoteKey.ctrl);
      tap(RemoteKey.shift);
      expect(modifiers.combine([RemoteKey.ctrl, RemoteKey.escape]), [
        RemoteKey.shift,
        RemoteKey.ctrl,
        RemoteKey.escape,
      ]);
    });
  });
}
