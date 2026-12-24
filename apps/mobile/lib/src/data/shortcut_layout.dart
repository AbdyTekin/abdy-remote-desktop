import 'package:ard_protocol/ard_protocol.dart';

/// One button on the shortcut bar: a single key, a sticky modifier or a combination.
class Shortcut {
  const Shortcut(this.keys);

  final List<RemoteKey> keys;

  /// A modifier alone is sticky; everything else is sent at once.
  bool get isModifier => keys.length == 1 && keys.first.isModifier;

  @override
  bool operator ==(Object other) =>
      other is Shortcut &&
      other.keys.length == keys.length &&
      Iterable<int>.generate(keys.length).every((i) => other.keys[i] == keys[i]);

  @override
  int get hashCode => Object.hashAll(keys);
}

/// The user's shortcut bar (FR-23).
class ShortcutLayout {
  const ShortcutLayout(this.shortcuts);

  factory ShortcutLayout.fromData(Map<String, Object?> data) => ShortcutLayout(
    JsonReader(data).list('shortcuts', (item) {
      final keys = JsonReader.of(item).list('keys', RemoteKey.decode, max: 6);
      if (keys.isEmpty) throw const ProtocolException('bad_field', 'keys');
      return Shortcut(keys);
    }, max: maxShortcuts),
  );

  static const int maxShortcuts = 60;

  /// The ID of the only layout a PC has for now; the server's format allows more.
  static const String mainId = 'main';

  static const ShortcutLayout standard = ShortcutLayout([
    Shortcut([RemoteKey.ctrl]),
    Shortcut([RemoteKey.shift]),
    Shortcut([RemoteKey.alt]),
    Shortcut([RemoteKey.win]),
    Shortcut([RemoteKey.escape]),
    Shortcut([RemoteKey.tab]),
    Shortcut([RemoteKey.arrowLeft]),
    Shortcut([RemoteKey.arrowRight]),
    Shortcut([RemoteKey.arrowUp]),
    Shortcut([RemoteKey.arrowDown]),
    Shortcut([RemoteKey.ctrl, RemoteKey.c]),
    Shortcut([RemoteKey.ctrl, RemoteKey.v]),
    Shortcut([RemoteKey.ctrl, RemoteKey.z]),
    Shortcut([RemoteKey.delete]),
    Shortcut([RemoteKey.alt, RemoteKey.tab]),
    Shortcut([RemoteKey.win, RemoteKey.d]),
    Shortcut([RemoteKey.home]),
    Shortcut([RemoteKey.end]),
    Shortcut([RemoteKey.ctrl, RemoteKey.shift, RemoteKey.escape]),
    Shortcut([RemoteKey.f5]),
  ]);

  final List<Shortcut> shortcuts;

  Map<String, Object?> toData() => {
    'shortcuts': [
      for (final shortcut in shortcuts)
        {
          'keys': [for (final key in shortcut.keys) key.name],
        },
    ],
  };
}
