import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/input/input_controller.dart';
import 'package:ard_host/src/session/macro_runner.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late RecordingInjector injector;
  late FakeLauncher launcher;
  late List<ApprovedApp> allowed;
  late MacroRunner runner;

  setUp(() {
    injector = RecordingInjector();
    launcher = FakeLauncher();
    allowed = const [ApprovedApp(id: 'notepad', name: 'Not Defteri', path: r'C:\n.exe')];
    runner = MacroRunner(
      input: InputController(injector: injector),
      launcher: launcher,
      allowedApps: () => allowed,
    );
  });

  test('runs the steps in order', () async {
    final code = await runner.run(const [
      MacroOpenApp('notepad'),
      MacroDelay(10),
      MacroKeys([RemoteKey.ctrl, RemoteKey.n]),
      MacroText('ğ'),
      MacroMedia(MediaAction.playPause),
    ]);
    expect(code, 'ok');
    expect(launcher.launched.single.path, r'C:\n.exe');
    expect('${injector.events}', '[vk11+, vk4e+, vk4e-, vk11-, unicode+, unicode-, vkb3+, vkb3-]');
  });

  test('one app that is not allowed stops the whole macro before it starts', () async {
    final code = await runner.run(const [
      MacroText('a'),
      MacroOpenApp('notepad'),
      MacroOpenApp(r'C:\Windows\System32\cmd.exe'),
    ]);
    expect(code, 'app_not_allowed');
    expect(injector.events, isEmpty);
    expect(launcher.launched, isEmpty);
  });

  test('an empty allow list allows no app', () async {
    allowed = const [];
    expect(await runner.run(const [MacroOpenApp('notepad')]), 'app_not_allowed');
  });

  test('stops at a failed start', () async {
    launcher.succeeds = false;
    expect(await runner.run(const [MacroOpenApp('notepad'), MacroText('a')]), 'launch_failed');
    expect(injector.events, isEmpty);
  });

  test('can be cancelled in the middle of a delay', () async {
    final result = runner.run(const [MacroDelay(5000), MacroText('a')]);
    expect(await runner.run(const [MacroText('b')]), 'busy');
    runner.cancel();
    expect(await result.timeout(const Duration(seconds: 1)), 'cancelled');
    expect(injector.events, isEmpty);
    expect(await runner.run(const [MacroText('c')]), 'ok');
  });

  test('only complete paths to programs can be started', () {
    expect(isProgramPath(r'C:\Windows\notepad.exe'), isTrue);
    for (final path in ['notepad.exe', r'C:\a.bat', r'C:\a.lnk', r'C:\a.exe /c dir', '']) {
      expect(isProgramPath(path), isFalse, reason: path);
    }
  });
}
