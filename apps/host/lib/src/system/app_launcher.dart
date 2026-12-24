import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/host_config.dart';

/// Starts programs from the allow list.
abstract interface class AppLauncher {
  Future<bool> launch(ApprovedApp app);
}

class ProcessAppLauncher implements AppLauncher {
  const ProcessAppLauncher();

  /// No shell and no arguments: the path goes to `CreateProcess` as it is, so nothing in
  /// it can be read as a command.
  @override
  Future<bool> launch(ApprovedApp app) async {
    if (!isProgramPath(app.path) || !File(app.path).existsSync()) return false;
    try {
      await Process.start(
        app.path,
        const [],
        workingDirectory: p.dirname(app.path),
        mode: ProcessStartMode.detached,
      );
      return true;
    } on ProcessException {
      // For example a program that insists on administrator rights.
      return false;
    }
  }
}

/// Only complete paths to an .exe are accepted; batch files would start a shell.
bool isProgramPath(String path) =>
    p.windows.isAbsolute(path) && p.windows.extension(path).toLowerCase() == '.exe';

/// Programs that every Windows has, offered as a quick start for the allow list.
List<ApprovedApp> builtInApps({required String windowsFolder}) => [
  ApprovedApp(
    id: 'notepad',
    name: 'Notepad',
    path: p.windows.join(windowsFolder, 'System32', 'notepad.exe'),
  ),
  ApprovedApp(
    id: 'calculator',
    name: 'Calculator',
    path: p.windows.join(windowsFolder, 'System32', 'calc.exe'),
  ),
  ApprovedApp(
    id: 'explorer',
    name: 'File Explorer',
    path: p.windows.join(windowsFolder, 'explorer.exe'),
  ),
];
