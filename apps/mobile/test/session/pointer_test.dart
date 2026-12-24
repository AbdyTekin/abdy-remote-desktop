import 'package:ard_mobile/src/session/air_mouse_filter.dart';
import 'package:ard_mobile/src/session/clipboard_sync.dart';
import 'package:ard_mobile/src/session/remote_cursor.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AirMouseFilter', () {
    late AirMouseFilter filter;
    late int micros;

    setUp(() {
      filter = AirMouseFilter();
      micros = 0;
    });

    Offset feed({double x = 0, double z = 0, int samples = 50}) {
      var total = Offset.zero;
      for (var i = 0; i < samples; i++) {
        micros += 20000;
        total += filter.add(x: x, z: z, micros: micros);
      }
      return total;
    }

    test('nothing moves until the button is held', () {
      expect(feed(z: 2), Offset.zero);
      filter.press();
      expect(feed(z: 2).dx, isNot(0));
    });

    test('turning right moves right, tilting up moves up', () {
      filter.press();
      // Seen from above, turning right is a negative rotation around z.
      expect(feed(z: -1).dx, greaterThan(0.5));
      expect(feed(x: 1).dy, lessThan(-0.5));
    });

    test('releasing stops at once and leaves nothing behind', () {
      filter.press();
      feed(z: 3);
      filter.release();
      expect(filter.add(x: 0, z: 3, micros: micros += 20000), Offset.zero);
      filter.press();
      expect(filter.add(x: 0, z: 0, micros: micros += 20000), Offset.zero);
      expect(filter.add(x: 0, z: 0, micros: micros += 20000), Offset.zero);
    });

    test('a trembling hand does not move the cursor', () {
      filter.press();
      var total = Offset.zero;
      for (var i = 0; i < 200; i++) {
        total += filter.add(x: 0.02, z: i.isEven ? 0.02 : -0.02, micros: micros += 20000);
      }
      expect(total, Offset.zero);
    });

    test('learns the drift of a resting sensor', () {
      const drift = 0.035;
      feed(z: drift, samples: 400);
      filter.press();
      expect(feed(z: drift, samples: 200), Offset.zero);
    });

    test('a gap in the samples does not make the cursor jump', () {
      filter.press();
      feed(z: -1, samples: 10);
      micros += 5000000;
      expect(filter.add(x: 0, z: -1, micros: micros).dx, lessThan(0.1));
    });

    test('sensitivity scales the movement; bad samples are ignored', () {
      filter.press();
      final normal = feed(z: -1).dx;
      filter
        ..release()
        ..sensitivity = 2
        ..press();
      expect(feed(z: -1).dx, closeTo(normal * 2, 0.02));
      expect(filter.add(x: double.nan, z: 1, micros: micros + 20000), Offset.zero);
    });
  });

  group('ClipboardSync', () {
    test('sends a text once', () {
      final sync = ClipboardSync();
      expect(sync.shouldSend('merhaba'), isTrue);
      expect(sync.shouldSend('merhaba'), isFalse);
    });

    test('two devices do not play ping-pong', () {
      final phone = ClipboardSync();
      final pc = ClipboardSync();
      expect(phone.shouldSend('metin'), isTrue);
      expect(pc.shouldApply('metin'), isTrue);
      // Setting the clipboard makes the PC report a change.
      expect(pc.shouldSend('metin'), isFalse);
      expect(phone.shouldApply('metin'), isFalse);
    });

    test('the same text can travel again after another one', () {
      final sync = ClipboardSync();
      expect(sync.shouldSend('a'), isTrue);
      expect(sync.shouldApply('b'), isTrue);
      expect(sync.shouldSend('a'), isTrue);
    });

    test('ignores empty and oversized texts', () {
      final sync = ClipboardSync();
      expect(sync.shouldSend(null), isFalse);
      expect(sync.shouldSend(''), isFalse);
      expect(sync.shouldSend('x' * (ClipboardText.maxLength + 1)), isFalse);
      expect(sync.shouldApply(''), isFalse);
    });
  });

  group('RemoteCursor', () {
    late DateTime now;
    late RemoteCursor cursor;

    setUp(() {
      now = DateTime(2026);
      cursor = RemoteCursor(clock: () => now);
    });

    test('moves at once and stays on the screen', () {
      cursor.moveBy(const Offset(0.2, -0.9));
      expect(cursor.position, const Offset(0.7, 0));
    });

    test('old reports do not pull it back while the finger moves', () {
      cursor
        ..moveTo(const Offset(0.8, 0.8))
        ..onHostReport(const CursorPosition(x: 0.1, y: 0.1, shape: CursorShape.text));
      expect(cursor.position, const Offset(0.8, 0.8));
      expect(cursor.shape, CursorShape.text);
    });

    test('follows the PC once the finger rests', () {
      cursor.moveTo(const Offset(0.8, 0.8));
      now = now.add(const Duration(seconds: 1));
      cursor.onHostReport(const CursorPosition(x: 0.1, y: 0.2, visible: false));
      expect(cursor.position, const Offset(0.1, 0.2));
      expect(cursor.visible, isFalse);
      cursor.moveBy(Offset.zero);
      expect(cursor.visible, isTrue);
    });

    test('while typing, the view follows the caret until the finger moves again', () {
      cursor.moveTo(const Offset(0.8, 0.8));
      now = now.add(const Duration(seconds: 1));
      expect(cursor.focus, const Offset(0.8, 0.8));
      cursor.onHostReport(const CursorPosition(x: 0.8, y: 0.8, caret: (x: 0.2, y: 0.3)));
      expect(cursor.focus, const Offset(0.2, 0.3));
      expect(cursor.position, const Offset(0.8, 0.8));
      cursor.moveBy(const Offset(0.1, 0));
      expect(cursor.focus, cursor.position);
      now = now.add(const Duration(seconds: 1));
      cursor
        ..onHostReport(const CursorPosition(x: 0.9, y: 0.8, caret: (x: 0.2, y: 0.3)))
        ..onHostReport(const CursorPosition(x: 0.9, y: 0.8));
      expect(cursor.focus, const Offset(0.9, 0.8));
    });
  });
}
