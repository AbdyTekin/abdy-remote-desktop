import 'dart:async';

import 'input_events.dart';

/// Makes sure that whatever was pressed is released in the end.
///
/// Windows refuses input while the lock screen, a UAC prompt or an elevated window has the
/// desktop. A key-up that is lost there would leave the key pressed for the person at the
/// PC. This wrapper keeps such releases and repeats them until they are accepted. It lives
/// as long as the program, because the session that pressed the key is usually over.
class ReleaseGuard implements InputInjector {
  ReleaseGuard(this._inner, {this.retryInterval = const Duration(milliseconds: 500)});

  final InputInjector _inner;
  final Duration retryInterval;
  final Set<InputEvent> _missed = {};
  Timer? _timer;

  bool get hasMissed => _missed.isNotEmpty;

  @override
  bool send(List<InputEvent> events) {
    // A key that is pressed again belongs to the new press; its old release is void.
    for (final event in events) {
      if (_releaseOf(event) case final release?) _missed.remove(release);
    }
    final accepted = _inner.send(events);
    if (!accepted) {
      _missed.addAll(events.where(_isRelease));
      if (hasMissed) _timer ??= Timer.periodic(retryInterval, (_) => retry());
    }
    return accepted;
  }

  /// Called by the timer, and right away when the desktop is available again.
  void retry() {
    if (hasMissed && _inner.send(_missed.toList())) _missed.clear();
    if (!hasMissed) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void dispose() => _timer?.cancel();

  static bool _isRelease(InputEvent event) =>
      event is KeyEvent && !event.down || event is ButtonEvent && !event.down;

  /// The release that belongs to a press, or null for any other event.
  static InputEvent? _releaseOf(InputEvent event) => switch (event) {
    KeyEvent(:final key, down: true) => KeyEvent(key, down: false),
    ButtonEvent(:final button, down: true) => ButtonEvent(button, down: false),
    _ => null,
  };
}
