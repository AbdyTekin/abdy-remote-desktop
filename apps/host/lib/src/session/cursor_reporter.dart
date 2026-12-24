import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../system/cursor_source.dart';
import '../system/monitors.dart';

/// Tells the phone where the mouse pointer is, so that it follows when somebody moves
/// the mouse at the PC, and which shape it has.
class CursorReporter {
  CursorReporter({
    required CursorSource source,
    required DisplayMonitor? Function() monitor,
    required bool Function(CursorPosition position) send,
  }) : _source = source,
       _monitor = monitor,
       _send = send;

  static const Duration interval = Duration(milliseconds: 33);

  /// The channel may lose messages, so an unchanged position is repeated now and then.
  static const int _heartbeatTicks = 30;

  final CursorSource _source;
  final DisplayMonitor? Function() _monitor;
  final bool Function(CursorPosition position) _send;
  Timer? _timer;
  CursorState? _last;
  int _quietTicks = 0;

  void start() => _timer ??= Timer.periodic(interval, (_) => poll());

  void stop() {
    _timer?.cancel();
    _timer = null;
    _last = null;
  }

  void poll() {
    final monitor = _monitor();
    final state = _source.read();
    if (monitor == null || state == null) return;
    if (state == _last && ++_quietTicks < _heartbeatTicks) return;
    _last = state;
    _quietTicks = 0;
    final at = monitor.fractionAt(state.x, state.y);
    _send(
      CursorPosition(
        x: at.x,
        y: at.y,
        visible: state.visible && monitor.contains(state.x, state.y),
        shape: state.shape,
      ),
    );
  }
}
