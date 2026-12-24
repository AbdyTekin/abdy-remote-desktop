import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:flutter/services.dart';

/// Keys of a hardware keyboard that are sent as keys (FR-25). Everything that produces a
/// character goes as text instead, so that the phone's keyboard layout applies.
final Map<LogicalKeyboardKey, RemoteKey> _named = {
  LogicalKeyboardKey.controlLeft: RemoteKey.ctrl,
  LogicalKeyboardKey.controlRight: RemoteKey.ctrl,
  LogicalKeyboardKey.altLeft: RemoteKey.alt,
  LogicalKeyboardKey.shiftLeft: RemoteKey.shift,
  LogicalKeyboardKey.shiftRight: RemoteKey.shift,
  LogicalKeyboardKey.metaLeft: RemoteKey.win,
  LogicalKeyboardKey.metaRight: RemoteKey.win,
  LogicalKeyboardKey.enter: RemoteKey.enter,
  LogicalKeyboardKey.numpadEnter: RemoteKey.enter,
  LogicalKeyboardKey.escape: RemoteKey.escape,
  LogicalKeyboardKey.tab: RemoteKey.tab,
  LogicalKeyboardKey.backspace: RemoteKey.backspace,
  LogicalKeyboardKey.delete: RemoteKey.delete,
  LogicalKeyboardKey.insert: RemoteKey.insert,
  LogicalKeyboardKey.home: RemoteKey.home,
  LogicalKeyboardKey.end: RemoteKey.end,
  LogicalKeyboardKey.pageUp: RemoteKey.pageUp,
  LogicalKeyboardKey.pageDown: RemoteKey.pageDown,
  LogicalKeyboardKey.arrowUp: RemoteKey.arrowUp,
  LogicalKeyboardKey.arrowDown: RemoteKey.arrowDown,
  LogicalKeyboardKey.arrowLeft: RemoteKey.arrowLeft,
  LogicalKeyboardKey.arrowRight: RemoteKey.arrowRight,
  LogicalKeyboardKey.capsLock: RemoteKey.capsLock,
  LogicalKeyboardKey.printScreen: RemoteKey.printScreen,
  LogicalKeyboardKey.contextMenu: RemoteKey.menu,
  LogicalKeyboardKey.f1: RemoteKey.f1,
  LogicalKeyboardKey.f2: RemoteKey.f2,
  LogicalKeyboardKey.f3: RemoteKey.f3,
  LogicalKeyboardKey.f4: RemoteKey.f4,
  LogicalKeyboardKey.f5: RemoteKey.f5,
  LogicalKeyboardKey.f6: RemoteKey.f6,
  LogicalKeyboardKey.f7: RemoteKey.f7,
  LogicalKeyboardKey.f8: RemoteKey.f8,
  LogicalKeyboardKey.f9: RemoteKey.f9,
  LogicalKeyboardKey.f10: RemoteKey.f10,
  LogicalKeyboardKey.f11: RemoteKey.f11,
  LogicalKeyboardKey.f12: RemoteKey.f12,
};

/// AltGr is missing on purpose: Android has already turned it into a character.
RemoteKey? remoteKeyFor(LogicalKeyboardKey key) => _named[key];
