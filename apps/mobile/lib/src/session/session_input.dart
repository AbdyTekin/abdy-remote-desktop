import 'dart:ui';

import 'package:ard_protocol/ard_protocol.dart';

import 'gesture_engine.dart';
import 'remote_session.dart';
import 'sticky_modifiers.dart';
import 'typing.dart';
import 'viewport.dart';

/// Kind of feedback a finger should feel (FR-24).
enum HapticCue { click, rightClick, grab, modeChange, key }

/// Translates gestures, keys and typing into messages for the PC.
class SessionInput {
  SessionInput({
    required this.session,
    required this.modifiers,
    required RemoteViewport Function() viewport,
    required void Function(RemoteViewport viewport) onViewport,
    required void Function(HapticCue cue) haptic,
  }) : _viewport = viewport,
       _onViewport = onViewport,
       _haptic = haptic;

  /// Windows treats a press within a few pixels of the last click as a double click, which
  /// would maximize a window instead of dragging it. The grab therefore starts this many
  /// remote pixels further on.
  static const double _grabOffset = 7;
  static const int _doubleClickMs = 550;

  RemoteSession session;
  final StickyModifiers modifiers;
  final RemoteViewport Function() _viewport;
  final void Function(RemoteViewport viewport) _onViewport;
  final void Function(HapticCue cue) _haptic;

  bool naturalScroll = true;
  double scrollSensitivity = 1;

  Offset _lastDirection = const Offset(1, 0);
  DateTime? _lastClick;
  List<RemoteKey> _dragModifiers = const [];
  Offset _scrollRest = Offset.zero;

  void handle(Iterable<GestureAction> actions) {
    for (final action in actions) {
      _handle(action);
    }
  }

  void _handle(GestureAction action) {
    switch (action) {
      case MoveCursorBy(:final delta):
        if (delta != Offset.zero) _lastDirection = delta / delta.distance;
        moveBy(delta);
      case MoveCursorTo(:final position):
        session.moveCursorTo(_viewport().toFraction(position));
      case ClickButton(:final button):
        click(button);
      case StartDrag():
        _startDrag();
      case EndDrag():
        endDrag();
      case ScrollContentBy(:final delta):
        scrollBy(delta);
      case ZoomView(:final factor, :final focal, :final pan):
        _onViewport(_viewport().zoomedBy(factor, focal).pannedBy(pan));
      case PanView(:final delta):
        _onViewport(_viewport().pannedBy(delta));
    }
  }

  /// Moves the cursor by logical pixels of the picture as it is shown, so that it is as
  /// precise as the user has zoomed in.
  void moveBy(Offset delta) {
    final size = _viewport().pictureSize;
    if (size.isEmpty) return;
    session.moveCursorBy(Offset(delta.dx / size.width, delta.dy / size.height));
    _onViewport(_viewport().following(session.cursor.position));
  }

  void click(MouseButton button) {
    _haptic(button == MouseButton.left ? HapticCue.click : HapticCue.rightClick);
    final held = _holdModifiers();
    session.click(button);
    _letGo(held);
    _lastClick = DateTime.now();
  }

  void _startDrag() {
    _haptic(HapticCue.grab);
    final last = _lastClick;
    final content = _viewport().content;
    if (last != null &&
        DateTime.now().difference(last).inMilliseconds < _doubleClickMs &&
        !content.isEmpty) {
      session.moveCursorBy(
        Offset(
          _lastDirection.dx * _grabOffset / content.width,
          _lastDirection.dy * _grabOffset / content.height,
        ),
      );
    }
    _dragModifiers = _holdModifiers();
    session.button(MouseButton.left, down: true);
  }

  void endDrag() {
    session.button(MouseButton.left, down: false);
    _letGo(_dragModifiers);
    _dragModifiers = const [];
  }

  /// Ctrl+click and Shift+click need the keys to be down on the PC while it clicks.
  List<RemoteKey> _holdModifiers() {
    if (!modifiers.isActive) return const [];
    final keys = modifiers.combine(const []);
    for (final key in keys) {
      session.send(KeyStroke(key: key, down: true));
    }
    return keys;
  }

  void _letGo(List<RemoteKey> keys) {
    for (final key in keys.reversed) {
      session.send(KeyStroke(key: key, down: false));
    }
  }

  void scrollBy(Offset delta) {
    final direction = naturalScroll ? 1.0 : -1.0;
    _scrollRest += delta * (direction * scrollSensitivity / kPixelsPerNotch);
    // Tiny steps are collected; a message for a hundredth of a notch only costs traffic.
    if (_scrollRest.distance < 0.04) return;
    // Content that moves right shows what is further left, hence the minus sign.
    session.send(Scroll(dx: (-_scrollRest.dx).clamp(-50, 50), dy: _scrollRest.dy.clamp(-50, 50)));
    _scrollRest = Offset.zero;
  }

  /// Sends a key or combination together with the active modifiers.
  void press(List<RemoteKey> keys) {
    _haptic(HapticCue.key);
    session.send(KeyCombo(modifiers.combine(keys)));
  }

  /// Carries out what the keyboard did. Returns false when the text turned into a shortcut:
  /// then nothing was typed on the PC and the phone's copy of the text has to be reset.
  bool type(List<TypingAction> actions) {
    var typed = true;
    for (final action in actions) {
      switch (action) {
        case PressKey(:final key, :final count):
          final keys = modifiers.combine([key]);
          if (keys.length > 1) typed = false;
          for (var i = 0; i < count; i++) {
            session.send(KeyCombo(keys));
          }
        case TypeText(:final text):
          final key = modifiers.isActive ? keyForCharacter(text) : null;
          if (key != null) {
            session.send(KeyCombo(modifiers.combine([key])));
            typed = false;
          } else {
            modifiers.releaseOnce();
            sendText(text);
          }
      }
    }
    if (actions.isNotEmpty) _onViewport(_viewport().following(session.cursor.position));
    return typed;
  }

  void sendText(String text) {
    for (var start = 0; start < text.length;) {
      var end = start + TextInput.maxLength;
      if (end >= text.length) {
        end = text.length;
      } else if (text.codeUnitAt(end - 1) & 0xFC00 == 0xD800) {
        end--; // Never cut an emoji in half.
      }
      session.send(TextInput(text.substring(start, end)));
      start = end;
    }
  }
}
