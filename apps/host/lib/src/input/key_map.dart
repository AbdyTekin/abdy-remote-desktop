import 'package:ard_protocol/ard_protocol.dart';

import 'input_events.dart';

/// Virtual key for each key a phone can press.
VirtualKey virtualKeyFor(RemoteKey key) => switch (key) {
  RemoteKey.ctrl => const VirtualKey(0x11),
  RemoteKey.alt => const VirtualKey(0x12),
  RemoteKey.shift => const VirtualKey(0x10),
  RemoteKey.win => const VirtualKey(0x5B, extended: true),
  RemoteKey.enter => enterKey,
  RemoteKey.escape => const VirtualKey(0x1B),
  RemoteKey.tab => tabKey,
  RemoteKey.space => const VirtualKey(0x20),
  RemoteKey.backspace => const VirtualKey(0x08),
  RemoteKey.delete => const VirtualKey(0x2E, extended: true),
  RemoteKey.insert => const VirtualKey(0x2D, extended: true),
  RemoteKey.home => const VirtualKey(0x24, extended: true),
  RemoteKey.end => const VirtualKey(0x23, extended: true),
  RemoteKey.pageUp => const VirtualKey(0x21, extended: true),
  RemoteKey.pageDown => const VirtualKey(0x22, extended: true),
  RemoteKey.arrowUp => const VirtualKey(0x26, extended: true),
  RemoteKey.arrowDown => const VirtualKey(0x28, extended: true),
  RemoteKey.arrowLeft => const VirtualKey(0x25, extended: true),
  RemoteKey.arrowRight => const VirtualKey(0x27, extended: true),
  RemoteKey.capsLock => const VirtualKey(0x14),
  RemoteKey.printScreen => const VirtualKey(0x2C, extended: true),
  RemoteKey.menu => const VirtualKey(0x5D, extended: true),
  RemoteKey.minus => const VirtualKey(0xBD),
  RemoteKey.equal => const VirtualKey(0xBB),
  RemoteKey.comma => const VirtualKey(0xBC),
  RemoteKey.period => const VirtualKey(0xBE),
  // The number pad versions mean the same on every layout. On a Turkish keyboard the
  // main block has other characters in these places.
  RemoteKey.slash => const VirtualKey(0x6F, extended: true),
  RemoteKey.plus => const VirtualKey(0x6B),
  _ when _isBetween(key, RemoteKey.f1, RemoteKey.f12) => VirtualKey(
    0x70 + key.index - RemoteKey.f1.index,
  ),
  _ when _isBetween(key, RemoteKey.a, RemoteKey.z) => VirtualKey(
    0x41 + key.index - RemoteKey.a.index,
  ),
  _ when _isBetween(key, RemoteKey.digit0, RemoteKey.digit9) => VirtualKey(
    0x30 + key.index - RemoteKey.digit0.index,
  ),
  _ => throw StateError('no virtual key for ${key.name}'),
};

bool _isBetween(RemoteKey key, RemoteKey first, RemoteKey last) =>
    key.index >= first.index && key.index <= last.index;

const VirtualKey enterKey = VirtualKey(0x0D);
const VirtualKey tabKey = VirtualKey(0x09);

VirtualKey mediaKeyFor(MediaAction action) => switch (action) {
  MediaAction.playPause => const VirtualKey(0xB3, extended: true),
  MediaAction.next => const VirtualKey(0xB0, extended: true),
  MediaAction.previous => const VirtualKey(0xB1, extended: true),
  MediaAction.stop => const VirtualKey(0xB2, extended: true),
  MediaAction.volumeUp => const VirtualKey(0xAF, extended: true),
  MediaAction.volumeDown => const VirtualKey(0xAE, extended: true),
  MediaAction.toggleMute => const VirtualKey(0xAD, extended: true),
};
