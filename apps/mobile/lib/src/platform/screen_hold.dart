import 'dart:async';

import 'system_bridge.dart';

/// Keeps the screen on for as long as at least one session page wants it.
///
/// Two of them can be open at once: the air mouse of the PC panel lies above the session it
/// was opened from, and closing it must not let the screen below go dark.
class ScreenHold {
  ScreenHold(this._system);

  final SystemBridge _system;
  int _holders = 0;

  void acquire() {
    if (_holders++ == 0) unawaited(_system.keepScreenOn(enabled: true));
  }

  void release() {
    if (--_holders == 0) unawaited(_system.keepScreenOn(enabled: false));
  }
}
