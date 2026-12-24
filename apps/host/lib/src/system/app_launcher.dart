import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:path/path.dart' as p;

import '../core/host_config.dart';
import 'app_windows.dart';

/// Opens programs from the allow list.
abstract interface class AppLauncher {
  /// Brings the app's window to the front, or starts the app when it isn't running. With a
  /// [link] the app opens that. Returns false when it couldn't be started.
  Future<bool> open(ApprovedApp app, {Uri? link});

  /// True while a window of the app opened last has the keyboard.
  bool isInFront(ApprovedApp app);

  /// Tries again: Windows doesn't always let a program take the foreground.
  void bringToFront(ApprovedApp app);
}

class ProcessAppLauncher implements AppLauncher {
  ProcessAppLauncher(this._windows);

  final AppWindows _windows;

  /// What had the keyboard before [open].
  int _before = 0;

  /// No shell: the path goes to `CreateProcess` as it is, so nothing in it can be read as a
  /// command. The only argument there can ever be is a checked web address.
  @override
  Future<bool> open(ApprovedApp app, {Uri? link}) async {
    _before = _windows.foreground;
    if (app.kind == AppKind.claude) return _windows.openLink(link ?? claudeWindowLink);
    if (link != null && (app.kind != AppKind.browser || parseWebLink('$link') == null)) {
      return false;
    }
    if (!isProgramPath(app.path) || !File(app.path).existsSync()) return false;
    if (link == null) {
      final window = _windows.windowOf(_programOf(app));
      if (window != 0) {
        _windows.activate(window);
        return true;
      }
    }
    _windows.allowForeground();
    try {
      await Process.start(
        app.path,
        [if (link != null) '$link'],
        workingDirectory: p.dirname(app.path),
        mode: ProcessStartMode.detached,
      );
      return true;
    } on ProcessException {
      // For example a program that insists on administrator rights.
      return false;
    }
  }

  @override
  bool isInFront(ApprovedApp app) {
    final current = _windows.foreground;
    if (current == 0) return false;
    final program = _programOf(app);
    if (_windows.programOf(current) == program) return true;
    // Some programs only start another one, as calc.exe does with the calculator.
    return current != _before && _windows.windowOf(program) == 0;
  }

  @override
  void bringToFront(ApprovedApp app) {
    final window = _windows.windowOf(_programOf(app));
    if (window != 0) _windows.activate(window);
  }

  static String _programOf(ApprovedApp app) =>
      app.kind == AppKind.claude ? 'claude.exe' : p.windows.basename(app.path).toLowerCase();
}

/// Shows the Claude app as it is.
final Uri claudeWindowLink = Uri.parse('claude://code/main-window');

/// A new session in the Code tab. Everything but letters and digits of [prompt] is encoded.
Uri claudeChatLink(String prompt) =>
    Uri.parse('claude://code/new${prompt.isEmpty ? '' : '?q=${Uri.encodeComponent(prompt)}'}');

/// Only complete paths to an .exe are accepted; batch files would start a shell.
bool isProgramPath(String path) =>
    p.windows.isAbsolute(path) && p.windows.extension(path).toLowerCase() == '.exe';

/// Browsers get the right to open links when they are added; the owner can take it back.
AppKind kindForProgram(String path) =>
    _browsers.contains(p.windows.basenameWithoutExtension(path).toLowerCase())
    ? AppKind.browser
    : AppKind.program;

const Set<String> _browsers = {
  'zen',
  'firefox',
  'chrome',
  'msedge',
  'brave',
  'opera',
  'vivaldi',
  'librewolf',
  'waterfox',
  'arc',
};

/// Programs offered as a quick start for the allow list: some that every Windows has, and
/// the browsers and the Claude app if they are installed.
List<ApprovedApp> suggestedApps({
  required Map<String, String> environment,
  required bool hasClaude,
  required bool Function(String path) exists,
}) {
  final windowsFolder = environment['SystemRoot'] ?? r'C:\Windows';
  String system(String name) => p.windows.join(windowsFolder, 'System32', name);
  final roots = [
    environment['ProgramFiles'],
    environment['ProgramFiles(x86)'],
    environment['LOCALAPPDATA'],
  ].nonNulls;
  ApprovedApp? browser(String id, String name, String path) {
    final found = roots.map((root) => p.windows.join(root, path)).where(exists).firstOrNull;
    return found == null
        ? null
        : ApprovedApp(id: id, name: name, path: found, kind: AppKind.browser);
  }

  return [
    if (hasClaude)
      const ApprovedApp(id: 'claude', name: 'Claude', path: 'claude:', kind: AppKind.claude),
    ?browser('zen', 'Zen', r'Zen Browser\zen.exe'),
    ?browser('firefox', 'Firefox', r'Mozilla Firefox\firefox.exe'),
    ?browser('chrome', 'Chrome', r'Google\Chrome\Application\chrome.exe'),
    ?browser('brave', 'Brave', r'BraveSoftware\Brave-Browser\Application\brave.exe'),
    ?browser('edge', 'Edge', r'Microsoft\Edge\Application\msedge.exe'),
    ApprovedApp(id: 'notepad', name: 'Notepad', path: system('notepad.exe')),
    ApprovedApp(id: 'calculator', name: 'Calculator', path: system('calc.exe')),
    ApprovedApp(
      id: 'explorer',
      name: 'File Explorer',
      path: p.windows.join(windowsFolder, 'explorer.exe'),
    ),
  ];
}
