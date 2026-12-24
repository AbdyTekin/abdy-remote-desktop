import 'dart:ui';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

/// The mouse pointer as the phone draws it.
///
/// It moves the moment the finger does and doesn't wait for the PC, so the video's delay
/// can't be felt. The PC still reports the real position: it wins as soon as the phone has
/// been still for a moment, for example when somebody uses the mouse at the desk.
class RemoteCursor extends ChangeNotifier {
  RemoteCursor({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// Reports that were sent before our last movement arrived would pull the cursor back.
  static const Duration localPriority = Duration(milliseconds: 350);

  final DateTime Function() _clock;
  DateTime? _lastLocalMove;
  Offset _position = const Offset(0.5, 0.5);
  CursorShape _shape = CursorShape.arrow;
  bool _visible = true;
  Offset? _caret;

  /// The phone never moves the pointer out of this part of the monitor (FR-26).
  Rect bounds = const Rect.fromLTRB(0, 0, 1, 1);

  /// Fraction of the streamed monitor.
  Offset get position => _position;
  CursorShape get shape => _shape;

  /// False while the pointer is on another monitor or hidden, unless the phone moves it.
  bool get visible => _visible;

  /// Text cursor on the PC, which the host sends while the phone types. Null when Windows
  /// doesn't know it, or once the finger has moved the pointer somewhere else.
  Offset? get caret => _caret;

  /// What a zoomed view should keep visible.
  Offset get focus => _caret ?? _position;

  void moveTo(Offset fraction) {
    _lastLocalMove = _clock();
    _caret = null;
    _visible = true;
    _position = _clamp(fraction);
    notifyListeners();
  }

  Offset _clamp(Offset fraction) => Offset(
    fraction.dx.clamp(bounds.left, bounds.right),
    fraction.dy.clamp(bounds.top, bounds.bottom),
  );

  /// False after the mouse at the desk has left [bounds].
  bool get isInBounds => _clamp(_position) == _position;

  void moveBy(Offset delta) => moveTo(_position + delta);

  void onHostReport(CursorPosition report) {
    final last = _lastLocalMove;
    final isLocal = last != null && _clock().difference(last) < localPriority;
    final position = isLocal ? _position : Offset(report.x, report.y);
    final visible = isLocal || report.visible;
    final caret = switch (report.caret) {
      (:final x, :final y) when !isLocal => Offset(x, y),
      _ => null,
    };
    if (position == _position && report.shape == _shape && visible == _visible && caret == _caret) {
      return;
    }
    _caret = caret;
    _position = position;
    _shape = report.shape;
    _visible = visible;
    notifyListeners();
  }
}
