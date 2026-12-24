import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

/// Primitive events of the operating system. All decisions are made before this point,
/// so the platform side only copies them into `SendInput`.
@immutable
sealed class InputEvent {
  const InputEvent();
}

class MoveEvent extends InputEvent {
  const MoveEvent(this.pixel);

  /// Physical pixel of the virtual desktop.
  final Point<int> pixel;

  @override
  bool operator ==(Object other) => other is MoveEvent && other.pixel == pixel;

  @override
  int get hashCode => pixel.hashCode;

  @override
  String toString() => 'move(${pixel.x}, ${pixel.y})';
}

class ButtonEvent extends InputEvent {
  const ButtonEvent(this.button, {required this.down});

  final MouseButton button;
  final bool down;

  @override
  bool operator ==(Object other) =>
      other is ButtonEvent && other.button == button && other.down == down;

  @override
  int get hashCode => Object.hash(button, down);

  @override
  String toString() => '${button.name}${down ? '+' : '-'}';
}

/// Wheel movement in the unit of Windows, where 120 is one notch.
class WheelEvent extends InputEvent {
  const WheelEvent(this.delta, {this.horizontal = false});

  final int delta;
  final bool horizontal;

  @override
  bool operator ==(Object other) =>
      other is WheelEvent && other.delta == delta && other.horizontal == horizontal;

  @override
  int get hashCode => Object.hash(delta, horizontal);

  @override
  String toString() => 'wheel${horizontal ? 'H' : 'V'}($delta)';
}

class KeyEvent extends InputEvent {
  const KeyEvent(this.key, {required this.down});

  final VirtualKey key;
  final bool down;

  @override
  bool operator ==(Object other) => other is KeyEvent && other.key == key && other.down == down;

  @override
  int get hashCode => Object.hash(key, down);

  @override
  String toString() => '$key${down ? '+' : '-'}';
}

/// One UTF-16 code unit. Characters outside the basic plane, such as most emoji, are two
/// units that Windows puts together again.
class UnicodeEvent extends InputEvent {
  const UnicodeEvent(this.codeUnit, {required this.down});

  final int codeUnit;
  final bool down;

  @override
  bool operator ==(Object other) =>
      other is UnicodeEvent && other.codeUnit == codeUnit && other.down == down;

  @override
  int get hashCode => Object.hash(codeUnit, down);

  @override
  String toString() => 'unicode${down ? '+' : '-'}';
}

/// A Windows virtual key. [extended] marks the keys whose hardware code has the E0
/// prefix; without it the arrows would act as number pad keys.
@immutable
class VirtualKey {
  const VirtualKey(this.code, {this.extended = false});

  final int code;
  final bool extended;

  @override
  bool operator ==(Object other) =>
      other is VirtualKey && other.code == code && other.extended == extended;

  @override
  int get hashCode => Object.hash(code, extended);

  @override
  String toString() => 'vk${code.toRadixString(16)}';
}

/// Delivers events to the desktop.
abstract interface class InputInjector {
  /// Sends all events without anything else getting in between. Returns false when
  /// Windows refused them, which happens while an elevated window has the focus.
  bool send(List<InputEvent> events);
}
