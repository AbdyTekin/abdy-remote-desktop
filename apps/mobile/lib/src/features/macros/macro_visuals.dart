import 'package:ard_protocol/ard_protocol.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../data/macro.dart';

IconData iconOf(MacroIcon icon) => switch (icon) {
  MacroIcon.bolt => Icons.bolt,
  MacroIcon.next => Icons.skip_next,
  MacroIcon.previous => Icons.skip_previous,
  MacroIcon.play => Icons.play_arrow,
  MacroIcon.desktop => Icons.desktop_windows_outlined,
  MacroIcon.lock => Icons.lock_outline,
  MacroIcon.screenshot => Icons.screenshot_monitor,
  MacroIcon.keyboard => Icons.keyboard_outlined,
  MacroIcon.text => Icons.text_fields,
  MacroIcon.folder => Icons.folder_outlined,
  MacroIcon.web => Icons.language,
  MacroIcon.volume => Icons.volume_up_outlined,
  MacroIcon.video => Icons.videocam_outlined,
  MacroIcon.mail => Icons.mail_outline,
  MacroIcon.code => Icons.code,
  MacroIcon.star => Icons.star_outline,
};

String iconName(L10n l10n, MacroIcon icon) => switch (icon) {
  MacroIcon.bolt => l10n.iconBolt,
  MacroIcon.next => l10n.iconNext,
  MacroIcon.previous => l10n.iconPrevious,
  MacroIcon.play => l10n.iconPlay,
  MacroIcon.desktop => l10n.iconDesktop,
  MacroIcon.lock => l10n.iconLock,
  MacroIcon.screenshot => l10n.iconScreenshot,
  MacroIcon.keyboard => l10n.iconKeyboard,
  MacroIcon.text => l10n.iconText,
  MacroIcon.folder => l10n.iconFolder,
  MacroIcon.web => l10n.iconWeb,
  MacroIcon.volume => l10n.iconVolume,
  MacroIcon.video => l10n.iconVideo,
  MacroIcon.mail => l10n.iconMail,
  MacroIcon.code => l10n.iconCode,
  MacroIcon.star => l10n.iconStar,
};

String colorName(L10n l10n, MacroColor color) => switch (color) {
  MacroColor.teal => l10n.colorTeal,
  MacroColor.orange => l10n.colorOrange,
  MacroColor.blue => l10n.colorBlue,
  MacroColor.violet => l10n.colorViolet,
  MacroColor.green => l10n.colorGreen,
  MacroColor.slate => l10n.colorSlate,
};

/// Accent of a macro with enough contrast for a white (light) or dark (dark) symbol.
Color colorOf(MacroColor color, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (color) {
    MacroColor.teal => dark ? const Color(0xFF7FD1C0) : const Color(0xFF0F5E52),
    MacroColor.orange => dark ? const Color(0xFFFF9A70) : const Color(0xFFC8401B),
    MacroColor.blue => dark ? const Color(0xFF9CC3F5) : const Color(0xFF2B5F9E),
    MacroColor.violet => dark ? const Color(0xFFCDB4F2) : const Color(0xFF6B4A9C),
    MacroColor.green => dark ? const Color(0xFFB4D58A) : const Color(0xFF4B6B1F),
    MacroColor.slate => dark ? const Color(0xFFB5C4BE) : const Color(0xFF43524E),
  };
}

/// The names printed on a Turkish and an English keyboard are the same for most keys.
String keyLabel(RemoteKey key) => switch (key) {
  RemoteKey.ctrl => 'Ctrl',
  RemoteKey.alt => 'Alt',
  RemoteKey.shift => 'Shift',
  RemoteKey.win => 'Win',
  RemoteKey.enter => 'Enter',
  RemoteKey.escape => 'Esc',
  RemoteKey.tab => 'Tab',
  RemoteKey.space => 'Space',
  RemoteKey.backspace => '⌫',
  RemoteKey.delete => 'Del',
  RemoteKey.insert => 'Ins',
  RemoteKey.home => 'Home',
  RemoteKey.end => 'End',
  RemoteKey.pageUp => 'PgUp',
  RemoteKey.pageDown => 'PgDn',
  RemoteKey.arrowUp => '↑',
  RemoteKey.arrowDown => '↓',
  RemoteKey.arrowLeft => '←',
  RemoteKey.arrowRight => '→',
  RemoteKey.capsLock => 'Caps',
  RemoteKey.printScreen => 'PrtSc',
  RemoteKey.menu => 'Menu',
  RemoteKey.minus => '-',
  RemoteKey.equal => '=',
  RemoteKey.comma => ',',
  RemoteKey.period => '.',
  RemoteKey.slash => '/',
  RemoteKey.plus => '+',
  _ when key.name.startsWith('digit') => key.name.substring(5),
  _ => key.name.toUpperCase(),
};

String comboLabel(List<RemoteKey> keys) => keys.map(keyLabel).join('+');

/// Spoken names, because a screen reader can't pronounce an arrow or "PgUp".
String keySemantics(L10n l10n, List<RemoteKey> keys) => keys
    .map(
      (key) => switch (key) {
        RemoteKey.arrowUp => l10n.keyUp,
        RemoteKey.arrowDown => l10n.keyDown,
        RemoteKey.arrowLeft => l10n.keyLeft,
        RemoteKey.arrowRight => l10n.keyRight,
        RemoteKey.backspace => l10n.keyBackspace,
        RemoteKey.delete => l10n.keyDelete,
        RemoteKey.pageUp => 'Page Up',
        RemoteKey.pageDown => 'Page Down',
        RemoteKey.printScreen => 'Print Screen',
        _ => keyLabel(key),
      },
    )
    .join(' + ');

String mediaLabel(L10n l10n, MediaAction action) => switch (action) {
  MediaAction.playPause => l10n.mediaPlayPause,
  MediaAction.next => l10n.mediaNext,
  MediaAction.previous => l10n.mediaPrevious,
  MediaAction.stop => l10n.mediaStop,
  MediaAction.volumeUp => l10n.mediaVolumeUp,
  MediaAction.volumeDown => l10n.mediaVolumeDown,
  MediaAction.toggleMute => l10n.mediaMute,
};
