import 'dart:async';

import '../system/native_shell.dart';

/// Holds off sleep and the automatic lock while the PC is plugged in (FR-09).
class KeepAwake {
  KeepAwake(this._shell);

  final NativeShell _shell;
  bool _enabled = false;
  bool _pluggedIn = false;
  bool _active = false;

  bool get isActive => _active;

  void setEnabled({required bool enabled}) {
    _enabled = enabled;
    _apply();
  }

  void setPluggedIn({required bool pluggedIn}) {
    _pluggedIn = pluggedIn;
    _apply();
  }

  /// Windows dropped the request, for example for going to sleep.
  void renew() {
    _active = false;
    _apply();
  }

  void _apply() {
    final wanted = _enabled && _pluggedIn;
    if (wanted == _active) return;
    _active = wanted;
    unawaited(_shell.keepAwake(on: wanted));
  }
}
