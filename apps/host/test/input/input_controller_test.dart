import 'dart:math';

import 'package:ard_host/src/input/input_controller.dart';
import 'package:ard_host/src/input/input_events.dart';
import 'package:ard_host/src/input/key_map.dart';
import 'package:ard_host/src/system/monitors.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late RecordingInjector injector;
  late InputController input;

  setUp(() {
    injector = RecordingInjector();
    input = InputController(injector: injector)..monitor = primaryMonitor;
  });

  void move(int seq, double x, double y) =>
      input.onPointer(PointerMove.fromFraction(seq: seq, x: x, y: y).encode());

  group('pointer', () {
    test('covers the display from the first to the last pixel', () {
      move(1, 0, 0);
      move(2, 1, 1);
      expect(injector.events, const [MoveEvent(Point(0, 0)), MoveEvent(Point(2559, 1439))]);
    });

    test('reaches a display with negative coordinates', () {
      input.monitor = leftMonitor;
      move(1, 0, 0);
      move(2, 1, 1);
      expect(injector.events, const [MoveEvent(Point(-1920, -200)), MoveEvent(Point(-1, 879))]);
    });

    test('drops packets that arrive late or are damaged', () {
      move(5, 0.5, 0.5);
      injector.take();
      move(4, 0.1, 0.1);
      move(5, 0.1, 0.1);
      input.onPointer(PointerMove.fromFraction(seq: 9, x: 0, y: 0).encode().sublist(1));
      expect(injector.events, isEmpty);
    });

    test('does nothing in a session without a screen', () {
      input.monitor = null;
      move(1, 0.5, 0.5);
      input.button(const PointerButton(button: MouseButton.left, down: true, x: 0, y: 0));
      expect(injector.events, isEmpty);
    });

    test('every pixel survives the conversion that Windows makes', () {
      final desktop = VirtualDesktop.around([primaryMonitor, leftMonitor]);
      expect((desktop.left, desktop.top), (-1920, -200));
      expect((desktop.width, desktop.height), (4480, 1640));
      for (var x = -1920; x < 2560; x += 7) {
        final normal = desktop.normalize(Point(x, 0)).x;
        expect(normal * desktop.width ~/ 65536 + desktop.left, x);
      }
      expect(desktop.normalize(const Point(2559, 1439)).x, lessThanOrEqualTo(65535));
    });
  });

  test('a click carries its position', () {
    input
      ..button(const PointerButton(button: MouseButton.right, down: true, x: 1, y: 0))
      ..button(const PointerButton(button: MouseButton.right, down: false, x: 1, y: 0));
    expect(injector.events, const [
      MoveEvent(Point(2559, 0)),
      ButtonEvent(MouseButton.right, down: true),
      MoveEvent(Point(2559, 0)),
      ButtonEvent(MouseButton.right, down: false),
    ]);
  });

  test('a release without a press is ignored', () {
    input
      ..button(const PointerButton(button: MouseButton.left, down: false, x: 0, y: 0))
      ..key(const KeyStroke(key: RemoteKey.ctrl, down: false));
    expect(injector.events, isEmpty);
  });

  test('small scroll steps add up', () {
    for (var i = 0; i < 4; i++) {
      input.scroll(const Scroll(dx: 0, dy: 0.002));
    }
    expect(injector.events, isEmpty);
    input.scroll(const Scroll(dx: -1, dy: 0.002));
    expect(injector.events, const [WheelEvent(1), WheelEvent(-120, horizontal: true)]);
  });

  group('keys', () {
    test('every key has its own virtual key', () {
      final codes = {for (final key in RemoteKey.values) virtualKeyFor(key)};
      expect(codes, hasLength(RemoteKey.values.length));
      expect(virtualKeyFor(RemoteKey.a).code, 0x41);
      expect(virtualKeyFor(RemoteKey.z).code, 0x5A);
      expect(virtualKeyFor(RemoteKey.digit9).code, 0x39);
      expect(virtualKeyFor(RemoteKey.f12).code, 0x7B);
      expect(virtualKeyFor(RemoteKey.arrowLeft).extended, isTrue);
    });

    test('a combination is released in reverse', () {
      input.combo(const [RemoteKey.ctrl, RemoteKey.shift, RemoteKey.escape]);
      expect('${injector.events}', '[vk11+, vk10+, vk1b+, vk1b-, vk10-, vk11-]');
    });

    test('a combination leaves a sticky key held', () {
      input.key(const KeyStroke(key: RemoteKey.ctrl, down: true));
      injector.take();
      input.combo(const [RemoteKey.ctrl, RemoteKey.c]);
      expect('${injector.events}', '[vk43+, vk43-]');
      expect(input.isHoldingAnything, isTrue);
    });
  });

  group('text', () {
    test('Turkish letters and emoji go as Unicode', () {
      const text = 'ğüşıİöç🙂';
      input.text(text);
      final down = injector.events.whereType<UnicodeEvent>().where((e) => e.down);
      expect(String.fromCharCodes(down.map((e) => e.codeUnit)), text);
      expect(injector.events, hasLength(text.length * 2));
    });

    test('line breaks and tabs are real keys, other control characters are dropped', () {
      input.text('a\r\nb\tc\u0007\n');
      expect(injector.events.whereType<KeyEvent>().where((e) => e.down), const [
        KeyEvent(enterKey, down: true),
        KeyEvent(tabKey, down: true),
        KeyEvent(enterKey, down: true),
      ]);
      expect(injector.events.whereType<UnicodeEvent>(), hasLength(6));
    });
  });

  test('releases everything exactly once', () {
    input
      ..key(const KeyStroke(key: RemoteKey.shift, down: true))
      ..key(const KeyStroke(key: RemoteKey.a, down: true))
      ..button(const PointerButton(button: MouseButton.left, down: true, x: 0, y: 0));
    injector.take();
    input.releaseAll();
    expect('${injector.events}', '[vk41-, vk10-, left-]');
    injector.take();
    input.releaseAll();
    expect(injector.events, isEmpty);
  });

  test('reports when Windows refuses input', () {
    var blocked = 0;
    injector.accepts = false;
    InputController(injector: injector, onBlocked: () => blocked++).text('a');
    expect(blocked, 1);
  });
}
