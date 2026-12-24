import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:ard_protocol/ard_protocol.dart' show MouseButton;

/// How fingers control the remote pointer (FR-21).
enum PointerMode {
  /// The surface works like a laptop's trackpad: the cursor moves by the finger's movement.
  trackpad,

  /// The finger touches the picture itself: the cursor jumps to it.
  touch,
}

/// What the engine wants to happen. Offsets are logical pixels.
sealed class GestureAction {
  const GestureAction();
}

/// Moves the cursor by [delta] (trackpad mode).
class MoveCursorBy extends GestureAction {
  const MoveCursorBy(this.delta);

  final Offset delta;
}

/// Puts the cursor at [position] (touch mode).
class MoveCursorTo extends GestureAction {
  const MoveCursorTo(this.position);

  final Offset position;
}

class ClickButton extends GestureAction {
  const ClickButton(this.button);

  final MouseButton button;
}

/// Left button goes down and stays down until [EndDrag].
class StartDrag extends GestureAction {
  const StartDrag();
}

class EndDrag extends GestureAction {
  const EndDrag();
}

/// Finger movement that scrolls; the content should follow the fingers.
class ScrollContentBy extends GestureAction {
  const ScrollContentBy(this.delta);

  final Offset delta;
}

/// Pinch: magnifies around [focal] and moves the picture by [pan].
class ZoomView extends GestureAction {
  const ZoomView({required this.factor, required this.focal, required this.pan});

  final double factor;
  final Offset focal;
  final Offset pan;
}

class PanView extends GestureAction {
  const PanView(this.delta);

  final Offset delta;
}

class GestureTuning {
  const GestureTuning({this.sensitivity = 1, this.panInsteadOfScroll = false});

  /// Factor on the cursor's speed, set by the user.
  final double sensitivity;

  /// Touch mode while zoomed in: one finger moves the picture instead of scrolling.
  final bool panInsteadOfScroll;
}

enum _State { idle, pressed, moving, secondPress, dragging, twoFingers, scrolling, pinching, dead }

/// Turns raw touches into pointer actions.
///
/// A plain state machine with an explicit clock instead of Flutter's recognizers: those
/// compete with each other, which delays the first movement, and "tap, then drag" can't be
/// expressed with them. It also makes every rule testable with synthetic events.
///
/// Times are milliseconds on any monotonic clock. The owner calls [tick] at [nextDeadline]
/// (or on every frame), because a long press and momentum happen without a touch event.
class GestureEngine {
  GestureEngine({required this.mode, this.tuning = const GestureTuning()});

  /// Movement below this is a trembling finger.
  static const double slop = 9;
  static const int tapTimeout = 250;

  /// The second touch of "tap, then drag" must follow within this time.
  static const int doubleTapWindow = 280;
  static const double doubleTapDistance = 60;
  static const int longPressTimeout = 480;

  /// Change of the finger distance that makes two fingers a pinch.
  static const double pinchSlop = 22;
  static const double _momentumDecay = 0.0045;
  static const double _momentumStart = 0.35;
  static const double _momentumStop = 0.04;

  PointerMode mode;
  GestureTuning tuning;

  _State _state = _State.idle;
  final Map<int, Offset> _pointers = {};
  final Map<int, Offset> _downAt = {};
  int _downTime = 0;
  int _maxPointers = 0;
  int? _lastTapTime;
  Offset _lastTapAt = Offset.zero;

  int _lastMoveTime = 0;
  Offset _lastCentroid = Offset.zero;
  double _lastSpread = 0;
  double _startSpread = 0;
  Offset _startCentroid = Offset.zero;

  Offset _velocity = Offset.zero;
  int? _momentumTime;

  bool get isDragging => _state == _State.dragging;
  bool get isActive => _pointers.isNotEmpty;

  /// When [tick] has to be called next, or null when nothing is pending.
  int? get nextDeadline {
    if (_momentumTime != null) return _momentumTime! + 16;
    return switch (_state) {
      _State.pressed when mode == PointerMode.touch => _downTime + longPressTimeout,
      _State.secondPress => _downTime + longPressTimeout,
      _ => null,
    };
  }

  List<GestureAction> down(int id, Offset position, int time) {
    _momentumTime = null;
    _pointers[id] = position;
    _downAt[id] = position;
    if (_pointers.length == 1) {
      _maxPointers = 1;
      _downTime = time;
      _lastMoveTime = time;
      _lastCentroid = position;
      _velocity = Offset.zero;
      final lastTap = _lastTapTime;
      final isSecond =
          lastTap != null &&
          time - lastTap <= doubleTapWindow &&
          (position - _lastTapAt).distance <= doubleTapDistance;
      _state = isSecond ? _State.secondPress : _State.pressed;
      return const [];
    }
    _maxPointers = math.max(_maxPointers, _pointers.length);
    // A finger added while dragging must not drop what is being dragged.
    if (_state == _State.dragging) return const [];
    if (_pointers.length == 2 && _state != _State.dead) {
      _state = _State.twoFingers;
      _startCentroid = _lastCentroid = _centroid;
      _startSpread = _lastSpread = _spread;
    } else if (_state == _State.scrolling || _state == _State.pinching) {
      _lastCentroid = _centroid;
      _lastSpread = _spread;
    }
    return const [];
  }

  List<GestureAction> move(int id, Offset position, int time) {
    final previous = _pointers[id];
    if (previous == null) return const [];
    _pointers[id] = position;
    return switch (_state) {
      _State.pressed => _movePressed(id, position, time),
      _State.secondPress => _moveSecondPress(id, position, time),
      _State.moving || _State.dragging => _moveOne(id, previous, position, time),
      _State.twoFingers || _State.scrolling || _State.pinching => _moveTwo(time),
      _State.idle || _State.dead => const [],
    };
  }

  List<GestureAction> _movePressed(int id, Offset position, int time) {
    final start = _downAt[id]!;
    if ((position - start).distance < slop) return const [];
    _lastTapTime = null;
    _state = _State.moving;
    _lastMoveTime = time;
    _lastCentroid = position;
    // The slop is not replayed: the cursor would jump by it.
    return const [];
  }

  List<GestureAction> _moveSecondPress(int id, Offset position, int time) {
    final start = _downAt[id]!;
    if ((position - start).distance < slop) return const [];
    _state = _State.dragging;
    _lastMoveTime = time;
    return [
      if (mode == PointerMode.touch) MoveCursorTo(start),
      const StartDrag(),
      if (mode == PointerMode.touch) MoveCursorTo(position),
    ];
  }

  List<GestureAction> _moveOne(int id, Offset previous, Offset position, int time) {
    final delta = position - previous;
    final elapsed = math.max(1, time - _lastMoveTime);
    _lastMoveTime = time;
    if (mode == PointerMode.touch) {
      if (_state == _State.dragging) return [MoveCursorTo(position)];
      if (tuning.panInsteadOfScroll) return [PanView(delta)];
      _trackVelocity(delta, elapsed);
      return [ScrollContentBy(delta)];
    }
    return [MoveCursorBy(delta * _gain(delta.distance / elapsed))];
  }

  /// Light acceleration: slow movements are precise, a quick swipe crosses the screen.
  double _gain(double speed) =>
      tuning.sensitivity * (1.0 + 1.6 * ((speed - 0.15) / 1.6).clamp(0.0, 1.0));

  List<GestureAction> _moveTwo(int time) {
    if (_pointers.length < 2) return const [];
    final centroid = _centroid;
    final spread = _spread;
    if (_state == _State.twoFingers) {
      final spreadChange = (spread - _startSpread).abs();
      final travel = (centroid - _startCentroid).distance;
      if (spreadChange > pinchSlop && spreadChange > travel) {
        _state = _State.pinching;
      } else if (travel > slop) {
        _state = _State.scrolling;
      } else {
        return const [];
      }
      _lastTapTime = null;
      _lastCentroid = centroid;
      _lastSpread = spread;
      _lastMoveTime = time;
      return const [];
    }
    final delta = centroid - _lastCentroid;
    final elapsed = math.max(1, time - _lastMoveTime);
    final factor = _lastSpread > 1 ? spread / _lastSpread : 1.0;
    _lastCentroid = centroid;
    _lastSpread = spread;
    _lastMoveTime = time;
    if (_state == _State.pinching) {
      return [ZoomView(factor: factor, focal: centroid, pan: delta)];
    }
    _trackVelocity(delta, elapsed);
    return [ScrollContentBy(delta)];
  }

  List<GestureAction> up(int id, Offset position, int time) {
    if (!_pointers.containsKey(id)) return const [];
    final start = _downAt[id]!;
    final wasScrolling = _state == _State.scrolling || _isTouchScroll;
    _pointers.remove(id);
    _downAt.remove(id);
    if (_state == _State.dragging) {
      if (_pointers.isNotEmpty) return const [];
      _state = _State.idle;
      _lastTapTime = null;
      return const [EndDrag()];
    }
    if (_state == _State.pressed || _state == _State.secondPress) {
      final isTap = time - _downTime <= tapTimeout && (position - start).distance < slop;
      final second = _state == _State.secondPress;
      _state = _State.idle;
      if (!isTap && !second) return const [];
      // A double click needs both clicks on the same spot; fingers aren't that precise.
      final target = second ? _lastTapAt : position;
      // A third tap starts over instead of turning a double click into a drag.
      _lastTapTime = second ? null : time;
      _lastTapAt = position;
      return [
        if (mode == PointerMode.touch) MoveCursorTo(target),
        const ClickButton(MouseButton.left),
      ];
    }
    if (_state == _State.twoFingers) {
      // Fingers never leave at the same moment: wait for the last one.
      if (_pointers.isNotEmpty) return const [];
      _state = _State.idle;
      if (time - _downTime > tapTimeout + 80) return const [];
      return [
        if (mode == PointerMode.touch) MoveCursorTo(_startCentroid),
        ClickButton(_maxPointers >= 3 ? MouseButton.middle : MouseButton.right),
      ];
    }
    if (_pointers.isNotEmpty) {
      // The remaining finger must not move the cursor after a scroll or a pinch.
      if (_state != _State.dead && wasScrolling) _startMomentum(time);
      _state = _State.dead;
      return const [];
    }
    if (wasScrolling) _startMomentum(time);
    _state = _State.idle;
    return const [];
  }

  bool get _isTouchScroll =>
      _state == _State.moving && mode == PointerMode.touch && !tuning.panInsteadOfScroll;

  /// The system took the touches away, for example for its own back gesture.
  List<GestureAction> cancel() {
    final wasDragging = _state == _State.dragging;
    _pointers.clear();
    _downAt.clear();
    _state = _State.idle;
    _lastTapTime = null;
    _momentumTime = null;
    return wasDragging ? const [EndDrag()] : const [];
  }

  List<GestureAction> tick(int time) {
    final momentum = _momentumTime;
    if (momentum != null) return _continueMomentum(time - momentum, time);
    if (time - _downTime < longPressTimeout) return const [];
    if (_state == _State.pressed && mode == PointerMode.touch) {
      _state = _State.dead;
      return [MoveCursorTo(_pointers.values.first), const ClickButton(MouseButton.right)];
    }
    if (_state == _State.secondPress) {
      // Tap, then hold: grabs without having to move first.
      _state = _State.dragging;
      return [
        if (mode == PointerMode.touch) MoveCursorTo(_pointers.values.first),
        const StartDrag(),
      ];
    }
    return const [];
  }

  void _trackVelocity(Offset delta, int elapsed) {
    final current = delta / elapsed.toDouble();
    _velocity = _velocity * 0.6 + current * 0.4;
  }

  void _startMomentum(int time) {
    // A finger that rested before it was lifted wants the page to stay where it is.
    if (time - _lastMoveTime > 60 || _velocity.distance < _momentumStart) return;
    _momentumTime = time;
  }

  List<GestureAction> _continueMomentum(int elapsed, int time) {
    if (elapsed <= 0) return const [];
    final delta = _velocity * elapsed.toDouble();
    _velocity *= math.exp(-_momentumDecay * elapsed);
    _momentumTime = _velocity.distance < _momentumStop ? null : time;
    return [ScrollContentBy(delta)];
  }

  Offset get _centroid =>
      _pointers.values.fold(Offset.zero, (sum, p) => sum + p) / _pointers.length.toDouble();

  double get _spread {
    final points = _pointers.values.take(2).toList();
    return points.length < 2 ? 0 : (points[0] - points[1]).distance;
  }
}

/// Finger distance that equals one notch of a mouse wheel.
const double kPixelsPerNotch = 36;
