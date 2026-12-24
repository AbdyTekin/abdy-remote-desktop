import 'package:ard_host/src/input/input_controller.dart';
import 'package:ard_host/src/input/release_guard.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late RecordingInjector desktop;
  late ReleaseGuard guard;
  late InputController session;

  InputController newSession() => InputController(injector: guard)..monitor = primaryMonitor;

  setUp(() {
    desktop = RecordingInjector();
    guard = ReleaseGuard(desktop, retryInterval: const Duration(milliseconds: 20));
    session = newSession();
  });

  tearDown(() => guard.dispose());

  test('repeats a release that the lock screen refused, after the session is gone', () async {
    session
      ..key(const KeyStroke(key: RemoteKey.ctrl, down: true))
      ..button(const PointerButton(button: MouseButton.left, down: true, x: 0, y: 0));
    desktop.accepts = false;
    session.releaseAll();
    expect(guard.hasMissed, isTrue);

    desktop
      ..accepts = true
      ..take();
    guard.retry();
    expect('${desktop.events}', '[vk11-, left-]');
    expect(guard.hasMissed, isFalse);
    desktop.take();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(desktop.events, isEmpty);
  });

  test('tries again by itself, for desktops that announce nothing', () async {
    session.key(const KeyStroke(key: RemoteKey.shift, down: true));
    desktop.accepts = false;
    session.key(const KeyStroke(key: RemoteKey.shift, down: false));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(guard.hasMissed, isTrue);
    desktop.accepts = true;
    await until(() => !guard.hasMissed);
    expect('${desktop.events.last}', 'vk10-');
  });

  test('does not release a key that the next session holds', () {
    session.key(const KeyStroke(key: RemoteKey.ctrl, down: true));
    desktop.accepts = false;
    session.releaseAll();
    desktop.accepts = true;
    newSession().key(const KeyStroke(key: RemoteKey.ctrl, down: true));
    desktop.take();
    guard.retry();
    expect(desktop.events, isEmpty);
  });

  test('keeps only releases, never what was typed', () {
    desktop.accepts = false;
    session.text('ab');
    expect(guard.hasMissed, isFalse);
  });
}
