import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/input/input_controller.dart';
import 'package:ard_host/src/session/macro_runner.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:fake_async/fake_async.dart';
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
    allowed = const [
      ApprovedApp(id: 'notepad', name: 'Not Defteri', path: r'C:\n.exe'),
      ApprovedApp(id: 'zen', name: 'Zen', path: r'C:\zen.exe', kind: AppKind.browser),
      ApprovedApp(id: 'claude', name: 'Claude', path: 'claude:', kind: AppKind.claude),
    ];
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

  test('a site opens in the browser after the keys that choose a space', () async {
    final code = await runner.run(const [
      MacroOpenApp('zen'),
      MacroKeys([RemoteKey.alt, RemoteKey.digit2]),
      MacroOpenLink(appId: 'zen', url: 'https://example.com/a?b=c'),
    ]);
    expect(code, 'ok');
    expect(launcher.launched.map((app) => app.id), ['zen', 'zen']);
    expect(launcher.links, [null, Uri.parse('https://example.com/a?b=c')]);
    expect('${injector.events}', '[vk12+, vk32+, vk32-, vk12-]');
  });

  test('only a browser gets a site, and only Claude a session', () async {
    for (final step in const [
      MacroOpenLink(appId: 'notepad', url: 'https://example.com'),
      MacroOpenLink(appId: 'claude', url: 'https://example.com'),
      MacroOpenLink(appId: 'gone', url: 'https://example.com'),
      MacroOpenLink(appId: 'zen', url: 'file:///C:/Windows/System32/cmd.exe'),
      MacroClaudeChat(appId: 'zen', prompt: 'a'),
    ]) {
      expect(await runner.run([const MacroText('a'), step]), 'app_not_allowed');
    }
    expect(injector.events, isEmpty);
    expect(launcher.launched, isEmpty);
  });

  test('keys are not typed into another program when the window stays away', () {
    fakeAsync((async) {
      launcher.comesToFront = false;
      String? code;
      runner.run(const [MacroOpenApp('notepad'), MacroText('a')]).then((c) => code = c);
      async.elapse(MacroRunner.windowTimeout + const Duration(seconds: 1));
      expect(code, 'app_not_in_front');
      expect(injector.events, isEmpty);
    });
  });

  test('a Claude session is only sent when that was asked for', () async {
    expect(await runner.run(const [MacroClaudeChat(appId: 'claude', prompt: 'merhaba')]), 'ok');
    expect(injector.events, isEmpty);
    const step = MacroClaudeChat(appId: 'claude', prompt: 'ığ & "x"', send: true);
    expect(await runner.run(const [step]), 'ok');
    expect('${injector.events}', '[vkd+, vkd-]');
    expect(launcher.links.last!.queryParameters['q'], 'ığ & "x"');
    expect('${launcher.links.last}', isNot(contains('"')));
  });

  test('can be cancelled in the middle of a delay', () async {
    final result = runner.run(const [MacroDelay(5000), MacroText('a')]);
    expect(await runner.run(const [MacroText('b')]), 'busy');
    runner.cancel();
    expect(await result.timeout(const Duration(seconds: 1)), 'cancelled');
    expect(injector.events, isEmpty);
    expect(await runner.run(const [MacroText('c')]), 'ok');
  });

  group('starting programs', () {
    late FakeWindows windows;
    late ProcessAppLauncher real;
    const notepad = ApprovedApp(id: 'n', name: 'N', path: r'C:\x\Notepad.exe');

    setUp(() => real = ProcessAppLauncher(windows = FakeWindows()));

    test('a claude link never goes to another program and no other link to Claude', () async {
      const claude = ApprovedApp(id: 'c', name: 'C', path: 'claude:', kind: AppKind.claude);
      expect(await real.open(claude), isTrue);
      expect('${windows.opened}', '[claude://code/main-window]');
      expect(await real.open(notepad, link: Uri.parse('https://example.com')), isFalse);
      expect(
        await real.open(
          const ApprovedApp(id: 'z', name: 'Z', path: r'C:\zen.exe', kind: AppKind.browser),
          link: Uri.parse('claude://code/new'),
        ),
        isFalse,
      );
    });

    test('the program counts as in front, or what it started itself', () async {
      windows.foreground = 1;
      windows.programs = {1: 'zen.exe', 2: 'notepad.exe', 3: 'other.exe'};
      expect(await real.open(notepad), isFalse, reason: 'the file does not exist');
      expect(real.isInFront(notepad), isFalse);
      windows.foreground = 3;
      expect(real.isInFront(notepad), isFalse, reason: 'its window is behind');
      real.bringToFront(notepad);
      expect(windows.foreground, 2);
      expect(real.isInFront(notepad), isTrue);
      windows
        ..programs = {3: 'calculatorapp.exe'}
        ..foreground = 3;
      expect(real.isInFront(notepad), isTrue);
    });
  });

  test('browsers are recognized when they are added', () {
    expect(kindForProgram(r'C:\Program Files\Zen Browser\zen.exe'), AppKind.browser);
    expect(kindForProgram(r'C:\Windows\notepad.exe'), AppKind.program);
  });

  test('only complete paths to programs can be started', () {
    expect(isProgramPath(r'C:\Windows\notepad.exe'), isTrue);
    for (final path in ['notepad.exe', r'C:\a.bat', r'C:\a.lnk', r'C:\a.exe /c dir', '']) {
      expect(isProgramPath(path), isFalse, reason: path);
    }
  });
}
