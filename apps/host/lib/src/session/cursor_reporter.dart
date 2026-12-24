import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../system/cursor_source.dart';
import '../system/monitors.dart';

/// Tells the phone where the mouse pointer is, so that it follows when somebody moves
/// the mouse at the PC, and which shape it has. While the phone types, it also tells where
/// the text appears.
class CursorReporter {
  CursorReporter({
    required CursorSource source,
    required DisplayMonitor? Function() monitor,
    required bool Function(CursorPosition position) send,
    required Future<({int x, int y})?> Function() readCaret,
    DateTime Function()? clock,
  }) : _source = source,
       _monitor = monitor,
       _send = send,
       _readCaret = readCaret,
       _clock = clock ?? DateTime.now;

  static const Duration interval = Duration(milliseconds: 33);

  /// The channel may lose messages, so an unchanged position is repeated now and then.
  static const int _heartbeatTicks = 30;

  /// How long the text cursor is followed after the last key, and how often it is read.
  static const Duration _typingTime = Duration(seconds: 4);
  static const Duration _caretInterval = Duration(milliseconds: 150);

  final CursorSource _source;
  final DisplayMonitor? Function() _monitor;
  final bool Function(CursorPosition position) _send;
  final Future<({int x, int y})?> Function() _readCaret;
  final DateTime Function() _clock;
  Timer? _timer;
  CursorState? _last;
  int _quietTicks = 0;
  DateTime? _typedAt;
  DateTime? _caretReadAt;
  bool _isReadingCaret = false;
  ({int x, int y})? _caret;
  bool _caretChanged = false;

  void start() => _timer ??= Timer.periodic(interval, (_) => poll());

  void stop() {
    _timer?.cancel();
    _timer = null;
    _last = null;
  }

  /// The phone has typed something.
  void onTyping() => _typedAt = _clock();

  void poll() {
    _updateCaret();
    final monitor = _monitor();
    final state = _source.read();
    if (monitor == null || state == null) return;
    if (state == _last && !_caretChanged && ++_quietTicks < _heartbeatTicks) return;
    _caretChanged = false;
    _last = state;
    _quietTicks = 0;
    final at = monitor.fractionAt(state.x, state.y);
    final caret = _caret;
    final caretAt = caret != null && monitor.contains(caret.x, caret.y)
        ? monitor.fractionAt(caret.x, caret.y)
        : null;
    _send(
      CursorPosition(
        x: at.x,
        y: at.y,
        visible: state.visible && monitor.contains(state.x, state.y),
        shape: state.shape,
        caret: caretAt == null ? null : (x: caretAt.x, y: caretAt.y),
      ),
    );
  }

  void _updateCaret() {
    final now = _clock();
    final typedAt = _typedAt;
    if (typedAt == null || now.difference(typedAt) > _typingTime) {
      _typedAt = null;
      _setCaret(null);
      return;
    }
    final readAt = _caretReadAt;
    if (_isReadingCaret || readAt != null && now.difference(readAt) < _caretInterval) return;
    _caretReadAt = now;
    _isReadingCaret = true;
    unawaited(
      _readCaret()
          .then(_setCaret, onError: (Object _) => _setCaret(null))
          .whenComplete(() => _isReadingCaret = false),
    );
  }

  void _setCaret(({int x, int y})? caret) {
    if (caret == _caret) return;
    _caret = caret;
    _caretChanged = true;
  }
}
