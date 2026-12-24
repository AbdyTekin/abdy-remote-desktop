import 'package:ard_host/src/session/clipboard_sync.dart';
import 'package:ard_host/src/system/native_shell.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late FakeShell shell;
  late List<String> sent;
  late bool enabled;
  late ClipboardSync sync;

  setUp(() {
    shell = FakeShell();
    sent = [];
    enabled = true;
    sync = ClipboardSync(
      read: shell.readClipboard,
      write: shell.writeClipboard,
      isEnabled: () => enabled,
      send: (message) {
        sent.add(message.text);
        return true;
      },
    );
    shell.events.where((e) => e == ShellEvent.clipboardChanged).listen((_) => sync.onLocalChange());
  });

  Future<void> copyOnPc(String text) async {
    shell.clipboard = text;
    await sync.onLocalChange();
  }

  test('text from the phone is not sent back', () async {
    await sync.onRemoteText(const ClipboardText('bir\niki'));
    await pumpEventQueue();
    expect(shell.clipboard, 'bir\r\niki');
    expect(sent, isEmpty);
  });

  test('a copy on the PC is sent once', () async {
    await copyOnPc('bir\r\niki');
    await sync.onLocalChange();
    expect(sent, ['bir\niki']);
    // The phone reports the same text back.
    await sync.onRemoteText(const ClipboardText('bir\niki'));
    expect(sent, hasLength(1));
  });

  test('the same text can travel again after another one', () async {
    await copyOnPc('a');
    await sync.onRemoteText(const ClipboardText('b'));
    await pumpEventQueue();
    await copyOnPc('a');
    expect(sent, ['a', 'a']);
  });

  test('nothing moves while the owner has switched it off', () async {
    enabled = false;
    await copyOnPc('gizli');
    await sync.onRemoteText(const ClipboardText('b'));
    expect(sent, isEmpty);
    expect(shell.clipboard, 'gizli');
  });

  test('private, empty and huge texts stay on the PC', () async {
    shell.clipboardIsPrivate = true;
    await copyOnPc('parola');
    shell.clipboardIsPrivate = false;
    await copyOnPc('');
    await copyOnPc('x' * (ClipboardText.maxLength + 1));
    expect(sent, isEmpty);
  });
}
