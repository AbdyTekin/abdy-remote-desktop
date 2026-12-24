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

  /// Shows only [region] of the monitor, or all of it again.
  void focus(Rect region) => update(_value.focusedOn(region));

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
    _follow(session);
    applySettings(settings);
  }

  final ViewportController viewport = ViewportController();
  final StickyModifiers modifiers = StickyModifiers();
  final GestureEngine engine;
  late final SessionInput input;
  AppSettings _settings;

  bool _isKeyboardOpen = false;
  bool _isDockOpen = true;
  bool _isChoosingRegion = false;
  Rect _regionBefore = RemoteViewport.fullRegion;
  String? _monitorId;

  RemoteSession get session => input.session;

  /// A new session after a reconnect keeps the zoom and the controls.
  set session(RemoteSession session) {
    _unfollow(input.session);
    input.session = session;
    _follow(session);
  }

  void _follow(RemoteSession session) {
    session.cursor
      ..bounds = region
      ..addListener(_followCaret);
    session.hostInfo.addListener(_onHostInfo);
    _onHostInfo();
  }

  void _unfollow(RemoteSession session) {
    session.cursor.removeListener(_followCaret);
    session.hostInfo.removeListener(_onHostInfo);
  }

  /// A region belongs to its monitor; on another one it would show an arbitrary piece.
  void _onHostInfo() {
    final monitor = _activeMonitor(session.hostInfo.value)?.id;
    if (monitor == null || monitor == _monitorId) return;
    if (_monitorId != null) {
      _isChoosingRegion = false;
      region = RemoteViewport.fullRegion;
    }
    _monitorId = monitor;
  }

  /// The PC reports the new place of the caret a moment after the key was sent.
  void _followCaret() {
    final caret = session.cursor.caret;
    if (caret != null && _isKeyboardOpen) viewport.update(viewport.value.following(caret));
  }

  PointerMode get mode => engine.mode;
  bool get isKeyboardOpen => _isKeyboardOpen;
  bool get isDockOpen => _isDockOpen;

  /// True while the see-through keyboard of the app is on the screen.
  bool get showsOwnKeyboard => _isKeyboardOpen && _settings.usesOwnKeyboard;
  bool get usesOwnKeyboard => _settings.usesOwnKeyboard;

  /// The part of the monitor the user has focused on (FR-26).
  Rect get region => viewport.value.region;
  bool get isFocused => viewport.value.isFocused;

  set region(Rect value) {
    if (region == value) return;
    viewport.focus(value);
    session.cursor.bounds = value;
    // The pointer would otherwise wait outside, where it can't be seen.
    if (!session.cursor.isInBounds) session.moveCursorTo(value.center);
    notifyListeners();
  }

  bool get isChoosingRegion => _isChoosingRegion;

  /// Region to start the choice with.
  Rect get regionBefore => _regionBefore;

  /// Shows the whole monitor, so that a region can be drawn on it.
  void chooseRegion() {
    _regionBefore = region;
    _isKeyboardOpen = false;
    _isChoosingRegion = true;
    region = RemoteViewport.fullRegion;
    viewport.focus(RemoteViewport.fullRegion);
    notifyListeners();
  }

  /// Ends the choice with [chosen], or with what there was before.
  void finishRegion([Rect? chosen]) {
    _isChoosingRegion = false;
    region = chosen ?? _regionBefore;
    notifyListeners();
  }

  List<MonitorInfo> get monitors => session.hostInfo.value?.monitors ?? const [];

  /// Position of the streamed monitor in [monitors].
  int get monitorIndex {
    final active = _activeMonitor(session.hostInfo.value);
    return active == null ? 0 : monitors.indexOf(active);
  }

  void showNextMonitor() {
    if (monitors.length < 2) return;
    session.send(SelectMonitor(monitors[(monitorIndex + 1) % monitors.length].id));
  }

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

  /// The same for what is shown of it.
  Size shownSize() {
    final content = contentSize();
    return Size(content.width * region.width, content.height * region.height);
  }

  static MonitorInfo? _activeMonitor(HostInfo? info) {
    if (info == null || info.monitors.isEmpty) return null;
    return info.monitors.where((m) => m.id == info.activeMonitorId).firstOrNull ??
        info.monitors.where((m) => m.primary).firstOrNull;
  }

  @override
  void dispose() {
    _unfollow(session);
    viewport.dispose();
    modifiers.dispose();
    super.dispose();
  }
}
