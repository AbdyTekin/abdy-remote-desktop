import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';

import '../system/monitors.dart';
import 'input_events.dart';
import 'key_map.dart';

/// Turns messages from the phone into input events for the streamed display, and
/// remembers what is held down so that nothing stays pressed after the session.
class InputController {
  InputController({required InputInjector injector, this.onBlocked}) : _injector = injector;

  static const int _wheelNotch = 120;

  final InputInjector _injector;

  /// Called when Windows refused an event.
  final void Function()? onBlocked;

  final SequenceFilter _pointerOrder = SequenceFilter();
  final Set<MouseButton> _heldButtons = {};
  final Set<RemoteKey> _heldKeys = {};
  double _wheelRestX = 0;
  double _wheelRestY = 0;

  /// The display that positions refer to. Null in a data-only session, where the phone
  /// can't see the desktop and pointer input is ignored.
  DisplayMonitor? monitor;

  bool get isHoldingAnything => _heldButtons.isNotEmpty || _heldKeys.isNotEmpty;

  /// Handles a packet of the unreliable `pointer` channel.
  void onPointer(Uint8List bytes) {
    final PointerMove move;
    try {
      move = PointerMove.decode(bytes);
    } on ProtocolException {
      return;
    }
    final target = monitor;
    if (target == null || !_pointerOrder.accept(move.seq)) return;
    _send([MoveEvent(target.pixelAt(move.fractionX, move.fractionY))]);
  }

  void button(PointerButton message) {
    final target = monitor;
    if (target == null) return;
    if (message.down) {
      _heldButtons.add(message.button);
    } else if (!_heldButtons.remove(message.button)) {
      // A lone release would end a drag the person at the PC is doing.
      return;
    }
    // The position comes along because the last move may have been lost.
    _send([
      MoveEvent(target.pixelAt(message.x, message.y)),
      ButtonEvent(message.button, down: message.down),
    ]);
  }

  /// Small finger movements add up until they are worth one unit of the wheel.
  void scroll(Scroll message) {
    _wheelRestX += message.dx * _wheelNotch;
    _wheelRestY += message.dy * _wheelNotch;
    final x = _wheelRestX.truncate();
    final y = _wheelRestY.truncate();
    _wheelRestX -= x;
    _wheelRestY -= y;
    _send([if (y != 0) WheelEvent(y), if (x != 0) WheelEvent(x, horizontal: true)]);
  }

  void key(KeyStroke message) {
    if (message.down) {
      _heldKeys.add(message.key);
    } else if (!_heldKeys.remove(message.key)) {
      return;
    }
    _send([KeyEvent(virtualKeyFor(message.key), down: message.down)]);
  }

  /// Presses in order and releases in reverse. A key that is already held, such as a
  /// sticky Ctrl, stays held.
  void combo(List<RemoteKey> keys) {
    final pressed = <RemoteKey>[];
    for (final key in keys) {
      if (!_heldKeys.contains(key) && !pressed.contains(key)) pressed.add(key);
    }
    _send([
      for (final key in pressed) KeyEvent(virtualKeyFor(key), down: true),
      for (final key in pressed.reversed) KeyEvent(virtualKeyFor(key), down: false),
    ]);
  }

  void text(String text) => _send(eventsForText(text));

  void media(MediaAction action) {
    final key = mediaKeyFor(action);
    _send([KeyEvent(key, down: true), KeyEvent(key, down: false)]);
  }

  /// Lets go of everything. Has to run whenever a session ends or its path breaks.
  void releaseAll() {
    final events = <InputEvent>[
      for (final key in _heldKeys.toList().reversed) KeyEvent(virtualKeyFor(key), down: false),
      for (final button in _heldButtons) ButtonEvent(button, down: false),
    ];
    _heldKeys.clear();
    _heldButtons.clear();
    _wheelRestX = _wheelRestY = 0;
    _send(events);
  }

  void _send(List<InputEvent> events) {
    if (events.isEmpty) return;
    if (!_injector.send(events)) onBlocked?.call();
  }
}

/// Typed text as Unicode events, so the result doesn't depend on the keyboard layout of
/// the PC (FR-22). Line breaks and tabs become real keys, because many programs ignore
/// the characters; other control characters are dropped.
List<InputEvent> eventsForText(String text) {
  final events = <InputEvent>[];
  void press(VirtualKey key) =>
      events.addAll([KeyEvent(key, down: true), KeyEvent(key, down: false)]);

  for (final unit in text.replaceAll('\r\n', '\n').codeUnits) {
    switch (unit) {
      case 0x0A || 0x0D:
        press(enterKey);
      case 0x09:
        press(tabKey);
      case < 0x20 || 0x7F:
        break;
      default:
        events.addAll([UnicodeEvent(unit, down: true), UnicodeEvent(unit, down: false)]);
    }
  }
  return events;
}
