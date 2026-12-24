import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/app_settings.dart';
import '../../session/gesture_engine.dart';
import '../../session/remote_session.dart';
import '../../session/session_input.dart';
import '../../session/sticky_modifiers.dart';
import '../../session/viewport.dart';

/// Holds the visible part of the remote desktop.
class ViewportController extends ChangeNotifier {
  RemoteViewport _value = const RemoteViewport(view: Size.zero, content: Size(1600, 1000));

  RemoteViewport get value => _value;

  void update(RemoteViewport next) {
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  /// Takes over a new size while the page is being laid out. Doesn't notify: whoever draws
  /// the viewport is built right after this, in the same frame.
  void layout({required Size view, required Size content, double? baseScale, Offset? keepVisible}) {
    var next = _value.resized(view: view, content: content, baseScale: baseScale);
    if (keepVisible != null) next = next.following(keepVisible);
    _value = next;
  }
}

/// Everything the widgets of a running session share: the picture's position, gestures,
/// modifiers and typing. Lives as long as the session page, so that a reconnect or a turn
/// of the phone doesn't lose the zoom or a locked Ctrl key (FR-07).
class SessionDesk extends ChangeNotifier {
  SessionDesk({required RemoteSession session, required AppSettings settings})
    : _settings = settings,
      engine = GestureEngine(mode: settings.pointerMode) {
    input = SessionInput(
      session: session,
      modifiers: modifiers,
      viewport: () => viewport.value,
      onViewport: viewport.update,
      haptic: _feel,
    );
    session.cursor.addListener(_followCaret);
    applySettings(settings);
  }

  final ViewportController viewport = ViewportController();
  final StickyModifiers modifiers = StickyModifiers();
  final GestureEngine engine;
  late final SessionInput input;
  AppSettings _settings;

  bool _isKeyboardOpen = false;
  bool _isDockOpen = true;

  RemoteSession get session => input.session;

  /// A new session after a reconnect keeps the zoom and the controls.
  set session(RemoteSession session) {
    input.session.cursor.removeListener(_followCaret);
    input.session = session;
    session.cursor.addListener(_followCaret);
  }

  /// The PC reports the new place of the caret a moment after the key was sent.
  void _followCaret() {
    final caret = session.cursor.caret;
    if (caret != null && _isKeyboardOpen) viewport.update(viewport.value.following(caret));
  }

  PointerMode get mode => engine.mode;
  bool get isKeyboardOpen => _isKeyboardOpen;
  bool get isDockOpen => _isDockOpen;

  set isKeyboardOpen(bool value) {
    if (_isKeyboardOpen == value) return;
    _isKeyboardOpen = value;
    notifyListeners();
  }

  set isDockOpen(bool value) {
    if (_isDockOpen == value) return;
    _isDockOpen = value;
    notifyListeners();
  }

  void applySettings(AppSettings settings) {
    final modeChanged = settings.pointerMode != engine.mode;
    _settings = settings;
    engine
      ..mode = settings.pointerMode
      ..tuning = GestureTuning(sensitivity: settings.pointerSensitivity);
    input
      ..naturalScroll = settings.naturalScroll
      ..scrollSensitivity = settings.scrollSensitivity;
    if (modeChanged) {
      input.handle(engine.cancel());
      _feel(HapticCue.modeChange);
      notifyListeners();
    }
  }

  /// Runs [actions] of the engine. While zoomed in, touch mode pans with one finger.
  void run(List<GestureAction> actions) {
    if (actions.isNotEmpty) input.handle(actions);
    final pan = viewport.value.isZoomed;
    if (engine.tuning.panInsteadOfScroll != pan) {
      engine.tuning = GestureTuning(
        sensitivity: _settings.pointerSensitivity,
        panInsteadOfScroll: pan,
      );
    }
  }

  void _feel(HapticCue cue) {
    if (!_settings.haptics) return;
    unawaited(switch (cue) {
      HapticCue.click => HapticFeedback.lightImpact(),
      HapticCue.rightClick => HapticFeedback.mediumImpact(),
      HapticCue.grab => HapticFeedback.heavyImpact(),
      HapticCue.modeChange => HapticFeedback.mediumImpact(),
      HapticCue.key => HapticFeedback.selectionClick(),
    });
  }

  void feel(HapticCue cue) => _feel(cue);

  /// Physical size of the streamed monitor, or of the picture until the PC has told it.
  Size contentSize() {
    final info = session.hostInfo.value;
    final monitor = _activeMonitor(info);
    if (monitor != null) return Size(monitor.width.toDouble(), monitor.height.toDouble());
    return session.video?.size.value ?? const Size(1600, 1000);
  }

  static MonitorInfo? _activeMonitor(HostInfo? info) {
    if (info == null || info.monitors.isEmpty) return null;
    return info.monitors.where((m) => m.id == info.activeMonitorId).firstOrNull ??
        info.monitors.where((m) => m.primary).firstOrNull;
  }

  @override
  void dispose() {
    session.cursor.removeListener(_followCaret);
    viewport.dispose();
    modifiers.dispose();
    super.dispose();
  }
}
