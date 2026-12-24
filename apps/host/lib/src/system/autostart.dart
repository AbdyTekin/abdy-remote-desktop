import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// "Start with Windows" switch.
abstract interface class Autostart {
  bool get isEnabled;

  /// Returns false when Windows refused the change.
  bool setEnabled({required bool enabled});
}

/// Uses the per-user Run key, which needs no administrator rights. The entry is visible
/// in the Task Manager, where the owner can switch it off as well.
class RegistryAutostart implements Autostart {
  const RegistryAutostart();

  static const String _keyPath = r'Software\Microsoft\Windows\CurrentVersion\Run';
  static const String _valueName = 'AbdyRemoteDesktop';

  /// `--hidden` starts the program in the tray only.
  static String get _command => '"${Platform.resolvedExecutable}" --hidden';

  @override
  bool get isEnabled => using((arena) {
    final size = arena<Uint32>()..value = 2048;
    final buffer = arena<Uint8>(2048);
    final result = RegGetValue(
      HKEY_CURRENT_USER,
      arena.pcwstr(_keyPath),
      arena.pcwstr(_valueName),
      RRF_RT_REG_SZ,
      null,
      buffer,
      size,
    );
    // An entry of an older copy in another folder doesn't start this program.
    return result == ERROR_SUCCESS && buffer.cast<Utf16>().toDartString() == _command;
  });

  @override
  bool setEnabled({required bool enabled}) => using((arena) {
    final key = arena.pcwstr(_keyPath);
    final name = arena.pcwstr(_valueName);
    if (!enabled) {
      final result = RegDeleteKeyValue(HKEY_CURRENT_USER, key, name);
      return result == ERROR_SUCCESS || result == ERROR_FILE_NOT_FOUND;
    }
    final command = _command;
    return RegSetKeyValue(
          HKEY_CURRENT_USER,
          key,
          name,
          REG_SZ,
          arena.pcwstr(command),
          (command.length + 1) * sizeOf<Uint16>(),
        ) ==
        ERROR_SUCCESS;
  });
}
