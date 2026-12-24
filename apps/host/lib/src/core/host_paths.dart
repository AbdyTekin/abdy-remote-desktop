import 'dart:io';

import 'package:path/path.dart' as p;

import '../system/windows_files.dart';

/// Folders of this program. A profile, set with `ARD_PROFILE`, gets its own, so a test
/// run never touches the real settings.
class HostPaths {
  const HostPaths({required this.profile, required this.configFolder, required this.receiveFolder});

  factory HostPaths.fromEnvironment(Map<String, String> environment) {
    // The same rule as ProfileName() in the runner, which names the instance lock.
    final profile = (environment['ARD_PROFILE'] ?? '').replaceAll(RegExp('[^a-z0-9-]'), '');
    final base = environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    final suffix = profile.isEmpty ? '' : ' ($profile)';
    return HostPaths(
      profile: profile,
      configFolder: Directory(p.join(base, 'Abdy Remote Desktop$suffix')),
      receiveFolder: p.join(downloadsFolder(), 'Abdy Remote$suffix'),
    );
  }

  final String profile;
  final Directory configFolder;

  /// Default target for files from a phone.
  final String receiveFolder;
}
