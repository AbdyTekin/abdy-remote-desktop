import 'dart:async';

import 'package:flutter/services.dart';

/// Hides Android's bars while a session is on the screen.
///
/// When one session page replaces another, the old one is disposed after the new one has
/// started. The pages are therefore counted: only the last one brings the bars back.
abstract final class FullScreen {
  static int _pages = 0;

  static void enter() {
    _pages++;
    apply();
  }

  static void leave() {
    _pages--;
    if (_pages == 0) unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  /// Hides the bars again after something has shown them, such as a change of the allowed
  /// orientations.
  static void apply() {
    if (_pages > 0) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
    }
  }
}
