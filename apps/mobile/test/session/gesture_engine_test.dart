import 'package:ard_mobile/src/session/gesture_engine.dart';
import 'package:ard_protocol/ard_protocol.dart' show MouseButton;
import 'package:flutter_test/flutter_test.dart';

/// Plays touches on an engine and collects what it wants to do.
class _Hand {
  _Hand(this.engine);

  final GestureEngine engine;
  final List<GestureAction> actions = [];
  final Map<int, Offset> _at = {};
  int time = 1000;

  void down(int id, Offset at) {
    _at[id] = at;
    actions.addAll(engine.down(id, at, time));
  }

  void up(int id) => actions.addAll(engine.up(id, _at.remove(id)!, time));

  /// Moves fingers by [delta] in [steps] steps over [ms] milliseconds.
  void drag(Map<int, Offset> deltas, {int ms = 160, int steps = 10}) {
    for (var i = 0; i < steps; i++) {
      wait(ms ~/ steps);
      deltas.forEach((id, delta) {
        _at[id] = _at[id]! + delta / steps.toDouble();
        actions.addAll(engine.move(id, _at[id]!, time));
      });
    }
  }

  void wait(int ms) => time += ms;

  /// Lets time pass the way the widget does, with a call at each deadline.
  void idle(int ms) {
    final end = time + ms;
    while (engine.nextDeadline != null && engine.nextDeadline! <= end) {
      time = engine.nextDeadline! > time ? engine.nextDeadline! : time + 16;
      actions.addAll(engine.tick(time));
    }
    time = end;
  }

  void tap(int id, Offset at, {int ms = 60}) {
    down(id, at);
    wait(ms);
    up(id);
  }

  Iterable<T> of<T>() => actions.whereType<T>();
}

void main() {
  const start = Offset(200, 200);

  _Hand hand(PointerMode mode, [GestureTuning tuning = const GestureTuning()]) =>
      _Hand(GestureEngine(mode: mode, tuning: tuning));

  group('trackpad', () {
    test('a tap is a left click, without waiting for a second tap', () {
      final h = hand(PointerMode.trackpad)..tap(1, start);
      expect(
        h.actions.single,
        isA<ClickButton>().having((a) => a.button, 'button', MouseButton.left),
      );
    });

    test('a trembling finger still taps', () {
      final h = hand(PointerMode.trackpad)..down(1, start);
      h
        ..drag({1: const Offset(4, 3)}, ms: 40)
        ..up(1);
      expect(h.actions.single, isA<ClickButton>());
    });

    test('a finger that rests does nothing', () {
      final h = hand(PointerMode.trackpad)..down(1, start);
      h
        ..idle(900)
        ..up(1);
      expect(h.actions, isEmpty);
    });

    test('dragging moves the cursor in the same direction and never clicks', () {
      final h = hand(PointerMode.trackpad)..down(1, start);
      h
        ..drag({1: const Offset(80, -40)})
        ..up(1)
        ..idle(500);
      final total = h.of<MoveCursorBy>().fold(Offset.zero, (sum, a) => sum + a.delta);
      expect(total.dx, greaterThan(40));
      expect(total.dy, lessThan(-20));
      expect(h.of<ClickButton>(), isEmpty);
    });

    test('fast movements reach further than slow ones, and sensitivity scales both', () {
      double reach(int ms, double sensitivity) {
        final h = hand(PointerMode.trackpad, GestureTuning(sensitivity: sensitivity))
          ..down(1, start);
        h.drag({1: const Offset(200, 0)}, ms: ms, steps: 20);
        return h.of<MoveCursorBy>().fold(0, (sum, a) => sum + a.delta.dx);
      }

      expect(reach(100, 1), greaterThan(reach(2000, 1) * 1.4));
      expect(reach(2000, 2), closeTo(reach(2000, 1) * 2, 0.01));
    });

    test('two taps are two clicks', () {
      final h = hand(PointerMode.trackpad)
        ..tap(1, start)
        ..wait(100)
        ..tap(2, start + const Offset(6, 2));
      expect(h.of<ClickButton>(), hasLength(2));
      expect(h.of<StartDrag>(), isEmpty);
    });

    test('tap, then drag holds the button until the finger is lifted', () {
      final h = hand(PointerMode.trackpad)
        ..tap(1, start)
        ..wait(100)
        ..down(2, start);
      h.drag({2: const Offset(60, 0)});
      expect(h.actions.whereType<StartDrag>(), hasLength(1));
      expect(h.of<EndDrag>(), isEmpty);
      expect(h.engine.isDragging, isTrue);
      h.up(2);
      expect(h.actions.last, isA<EndDrag>());
      // The movement comes after the button went down.
      final order = h.actions.map((a) => a.runtimeType).toList();
      expect(order.indexOf(StartDrag), lessThan(order.indexOf(MoveCursorBy)));
    });

    test('tap, then hold grabs without a movement', () {
      final h = hand(PointerMode.trackpad)
        ..tap(1, start)
        ..wait(80)
        ..down(2, start)
        ..idle(600);
      expect(h.of<StartDrag>(), hasLength(1));
      h.up(2);
      expect(h.actions.last, isA<EndDrag>());
    });

    test('a late second touch is a new gesture', () {
      final h = hand(PointerMode.trackpad)
        ..tap(1, start)
        ..wait(600)
        ..down(2, start);
      h.drag({2: const Offset(60, 0)});
      expect(h.of<StartDrag>(), isEmpty);
    });

    test('a second finger during a drag does not drop what is held', () {
      final h = hand(PointerMode.trackpad)
        ..tap(1, start)
        ..wait(80)
        ..down(2, start);
      h
        ..drag({2: const Offset(40, 0)})
        ..down(3, start + const Offset(90, 0))
        ..up(3);
      expect(h.of<EndDrag>(), isEmpty);
      h.up(2);
      expect(h.of<EndDrag>(), hasLength(1));
    });
  });

  group('several fingers', () {
    void twoDown(_Hand h) => h
      ..down(1, start)
      ..wait(12)
      ..down(2, start + const Offset(90, 0));

    test('a two-finger tap is a right click, even if the fingers leave one by one', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h
        ..wait(70)
        ..up(1)
        ..wait(20)
        ..up(2);
      expect(h.actions.single, isA<ClickButton>().having((a) => a.button, 'b', MouseButton.right));
    });

    test('a three-finger tap is a middle click', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h
        ..down(3, start + const Offset(180, 0))
        ..wait(60)
        ..up(1)
        ..up(2)
        ..up(3);
      expect(h.actions.single, isA<ClickButton>().having((a) => a.button, 'b', MouseButton.middle));
    });

    test('parallel fingers scroll and move nothing else', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h.drag({1: const Offset(0, 80), 2: const Offset(0, 80)}, ms: 600);
      expect(h.actions, everyElement(isA<ScrollContentBy>()));
      final total = h.of<ScrollContentBy>().fold(Offset.zero, (sum, a) => sum + a.delta);
      expect(total.dy, inInclusiveRange(50, 80));
    });

    test('spreading fingers zoom around their centre', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h.drag({1: const Offset(-60, 0), 2: const Offset(60, 0)});
      expect(h.actions, everyElement(isA<ZoomView>()));
      final factor = h.of<ZoomView>().fold(1.0, (product, a) => product * a.factor);
      expect(factor, greaterThan(1.4));
      expect(h.of<ZoomView>().last.focal.dx, closeTo(245, 1));
    });

    test('a scroll that ends quickly rolls out and then stops', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h
        ..drag({1: const Offset(0, 160), 2: const Offset(0, 160)}, ms: 120)
        ..up(1)
        ..up(2);
      final before = h.actions.length;
      h.idle(3000);
      expect(h.actions.length, greaterThan(before + 3));
      expect(h.engine.nextDeadline, isNull);
      final steps = h.of<ScrollContentBy>().map((a) => a.delta.dy).toList();
      expect(steps.last, lessThan(steps[before]));
    });

    test('a scroll that comes to rest stays where it is', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h
        ..drag({1: const Offset(0, 160), 2: const Offset(0, 160)}, ms: 120)
        ..wait(200)
        ..up(1)
        ..up(2);
      expect(h.engine.nextDeadline, isNull);
    });

    test('a new touch stops the momentum', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h
        ..drag({1: const Offset(0, 160), 2: const Offset(0, 160)}, ms: 120)
        ..up(1)
        ..up(2)
        ..idle(40)
        ..down(4, start);
      expect(h.engine.nextDeadline, isNull);
    });

    test('the finger left over after a scroll does not move the cursor', () {
      final h = hand(PointerMode.trackpad);
      twoDown(h);
      h
        ..drag({1: const Offset(0, 80), 2: const Offset(0, 80)}, ms: 600)
        ..up(1)
        ..drag({2: const Offset(90, 0)})
        ..up(2);
      expect(h.of<MoveCursorBy>(), isEmpty);
      expect(h.of<ClickButton>(), isEmpty);
    });
  });

  group('touch mode', () {
    test('a tap clicks where the finger is', () {
      final h = hand(PointerMode.touch)..tap(1, start);
      expect(h.actions, hasLength(2));
      expect((h.actions[0] as MoveCursorTo).position, start);
      expect((h.actions[1] as ClickButton).button, MouseButton.left);
    });

    test('the second click of a double tap lands on the same spot', () {
      final h = hand(PointerMode.touch)
        ..tap(1, start)
        ..wait(90)
        ..tap(2, start + const Offset(14, 9));
      expect(h.of<MoveCursorTo>().map((a) => a.position), [start, start]);
    });

    test('a long press is a right click, and lifting the finger adds nothing', () {
      final h = hand(PointerMode.touch)
        ..down(1, start)
        ..idle(700)
        ..up(1);
      expect(h.of<ClickButton>().single.button, MouseButton.right);
    });

    test('one finger scrolls, or pans while zoomed in', () {
      final scrolling = hand(PointerMode.touch)..down(1, start);
      scrolling.drag({1: const Offset(0, 60)});
      expect(scrolling.actions, everyElement(isA<ScrollContentBy>()));

      final panning = hand(PointerMode.touch, const GestureTuning(panInsteadOfScroll: true))
        ..down(1, start);
      panning
        ..drag({1: const Offset(0, 60)})
        ..up(1)
        ..idle(500);
      expect(panning.actions, everyElement(isA<PanView>()));
    });

    test('tap, then drag selects from the first to the last position', () {
      final h = hand(PointerMode.touch)
        ..tap(1, start)
        ..wait(80)
        ..down(2, start);
      h
        ..drag({2: const Offset(100, 0)})
        ..up(2);
      final after = h.actions.skipWhile((a) => a is! StartDrag).toList();
      expect((after[after.length - 2] as MoveCursorTo).position.dx, closeTo(300, 0.01));
      expect(after.last, isA<EndDrag>());
    });
  });

  test('a cancelled gesture releases the button', () {
    final h = hand(PointerMode.trackpad)
      ..tap(1, start)
      ..wait(80)
      ..down(2, start);
    h.drag({2: const Offset(40, 0)});
    expect(h.engine.cancel().single, isA<EndDrag>());
    expect(h.engine.isActive, isFalse);
    expect(h.engine.move(2, start, h.time), isEmpty);
  });
}
