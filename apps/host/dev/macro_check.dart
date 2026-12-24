import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/input/input_controller.dart';
import 'package:ard_host/src/input/send_input_injector.dart';
import 'package:ard_host/src/session/macro_runner.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_host/src/system/app_windows.dart';
import 'package:ard_host/src/system/win32_monitors.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens real programs on this desktop: `flutter test dev/macro_check.dart`. It takes the
/// foreground, so only run it while nobody uses the PC. Types and sends nothing.
void main() {
  const windows = Win32AppWindows();
  const notepad = ApprovedApp(id: 'n', name: 'N', path: r'C:\Windows\System32\notepad.exe');
  const zen = ApprovedApp(
    id: 'z',
    name: 'Z',
    path: r'C:\Program Files\Zen Browser\zen.exe',
    kind: AppKind.browser,
  );
  const claude = ApprovedApp(id: 'c', name: 'C', path: 'claude:', kind: AppKind.claude);
  final runner = MacroRunner(
    input: InputController(injector: SendInputInjector(const Win32MonitorSource())),
    launcher: ProcessAppLauncher(windows),
    allowedApps: () => const [notepad, zen, claude],
  );

  Future<void> check(String name, MacroStep step, String program) async {
    final time = Stopwatch()..start();
    final code = await runner.run([step]);
    final front = windows.programOf(windows.foreground);
    // ignore: avoid_print
    print('$name: $code, in front: $front, ${time.elapsedMilliseconds} ms');
    expect((code, front), ('ok', program), reason: name);
  }

  test('programs open and come to the front', () async {
    await check('start notepad', const MacroOpenApp('n'), 'notepad.exe');
    final first = windows.windowOf('notepad.exe');
    await check(
      'site',
      const MacroOpenLink(appId: 'z', url: 'https://example.com/'),
      'zen.exe',
    );
    await check('notepad again', const MacroOpenApp('n'), 'notepad.exe');
    expect(windows.windowOf('notepad.exe'), first, reason: 'no second window');
    await check('zen again', const MacroOpenApp('z'), 'zen.exe');
    await check('claude', const MacroClaudeChat(appId: 'c', prompt: 'deneme'), 'claude.exe');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
