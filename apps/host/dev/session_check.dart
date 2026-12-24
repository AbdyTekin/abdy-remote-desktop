// Runs the real session code against a scripted phone in the same process: real screen
// capture, WebRTC, files and native shell, but a fake input injector. Measures and checks
// what the unit tests can't. See "Commands" in AGENTS.md.

import 'dart:async';
import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:ard_host/src/core/app_log.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/input/input_events.dart';
import 'package:ard_host/src/input/send_input_injector.dart';
import 'package:ard_host/src/session/rtc_session_transport.dart';
import 'package:ard_host/src/session/session_controller.dart';
import 'package:ard_host/src/session/session_services.dart';
import 'package:ard_host/src/session/session_transport.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_host/src/system/app_windows.dart';
import 'package:ard_host/src/system/cursor_source.dart';
import 'package:ard_host/src/system/native_shell.dart';
import 'package:ard_host/src/system/power_control.dart';
import 'package:ard_host/src/system/win32_monitors.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:crypto/crypto.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart' hide KeyEvent;
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart' show GetForegroundWindow, GetWindowThreadProcessId;

import 'src/report.dart';
import 'src/scripted_phone.dart';

final GlobalKey<_CheckAppState> _app = GlobalKey();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeWebRtc();
  runApp(CheckApp(key: _app));
  await Future<void>.delayed(const Duration(seconds: 1));
  await runChecks(_run);
}

class _RecordingInjector implements InputInjector {
  final List<InputEvent> events = [];

  @override
  bool send(List<InputEvent> batch) {
    events.addAll(batch);
    return true;
  }
}

class _NoPower implements PowerControl {
  @override
  Future<bool> lock() async => false;

  @override
  Future<bool> sleep() async => false;
}

Future<void> _run(Directory folder) async {
  final shell = ChannelNativeShell();
  const monitors = Win32MonitorSource();
  final injector = _RecordingInjector();
  final phone = await DeviceIdentity.generate();
  final host = await DeviceIdentity.generate();
  final received = Directory(p.join(folder.path, 'received'));
  final shared = Directory(p.join(folder.path, 'shared'))..createSync();
  final log = AppLog();
  var config = HostConfig(
    deviceName: 'Dizüstü',
    clipboardSync: false,
    folders: [SharedFolder(name: 'Ortak', path: shared.path)],
  ).withDevice(PairedDevice(publicKey: phone.publicKey, name: 'Telefon', pairedAt: DateTime.now()));
  SessionTransport? transport;
  late final ScriptedPhone client;
  final sessions = SessionController(
    onConnected: (_, _) {},
    services: SessionServices(
      config: () => config,
      shell: shell,
      monitors: monitors,
      cursor: Win32CursorSource(),
      injector: injector,
      launcher: ProcessAppLauncher(const Win32AppWindows()),
      power: _NoPower(),
      receiveFolder: () => received.path,
      monitorName: (monitor) => 'Ekran ${monitor.number}',
      onFilesSaved: (_) {},
      isLocked: () => false,
      log: log,
      createTransport: ({required sessionId, required handlers, required sendSignal}) async =>
          transport = await RtcSessionTransport.create(
            sessionId: sessionId,
            handlers: handlers,
            sendSignal: sendSignal,
          ),
    ),
    send: (to, payload) async {
      final envelope = await Envelope.signed(
        identity: host,
        type: payload.type,
        to: to,
        payload: payload.toJson(),
      );
      unawaited(client.onSignal(envelope));
      return envelope;
    },
  );
  client = ScriptedPhone(
    (payload) async => sessions.handle(
      await Envelope.signed(
        identity: phone,
        type: payload.type,
        to: host.deviceId,
        payload: payload.toJson(),
      ),
    ),
  );
  sessions.addListener(() {
    final session = sessions.value;
    unawaited(
      session == null
          ? shell.hidePill()
          : shell.showPill(
              text: '${session.deviceName} ekranı görüyor',
              button: 'Bitir',
              screen: session.mode == SessionMode.screen,
            ),
    );
  });

  // Displays: our numbering has to match the capture library's.
  final ours = monitors.monitors();
  final theirs = await desktopCapturer.getSources(types: [SourceType.Screen]);
  check(
    'display IDs match the capture sources',
    ours.map((m) => m.id).toSet().containsAll(theirs.map((s) => s.id)),
    'ours ${ours.map((m) => '${m.id}:${m.width}x${m.height}@${m.left},${m.top}').join(' ')}, '
        'theirs ${theirs.map((s) => s.id).join(' ')}',
  );

  await _checkRealInput(monitors);

  // Connecting.
  for (var i = 0; i < 3; i++) {
    final start = await client.connect(SessionMode.screen);
    await _app.currentState!.show(client.stream!);
    final frame = await _app.currentState!.nextFrame(client.watch);
    note('      connect ${i + 1}: ready $start ms, first frame $frame ms');
    if (i < 2) await client.leave(until: () => sessions.value == null);
  }
  final info = client.info!;
  check('host info came first', client.firstControl is HostInfo, 'monitor ${info.activeMonitorId}');
  await client.waitFor(() => client.telemetry != null);
  final telemetry = client.telemetry!;
  check(
    'telemetry',
    telemetry.memoryTotal > 0 && telemetry.uptimeSeconds > 0 && telemetry.diskTotal != null,
    'after ${client.telemetryAfter} ms: cpu ${(telemetry.cpu * 100).round()}%, '
        'memory ${telemetry.memoryUsed >> 20}/${telemetry.memoryTotal >> 20} MB, '
        '${telemetry.network.name}, battery ${telemetry.batteryLevel}, volume ${telemetry.volume}',
  );
  await client.waitFor(() => client.cursors > 0);
  check('cursor position', client.cursors > 0);
  client.link!
    ..sendPointer(PointerMove.fromFraction(seq: 1, x: 0.5, y: 0.5))
    ..sendControl(const TextInput('ğ'));
  await client.waitFor(() => injector.events.length >= 3);
  check('input arrives', injector.events.first is MoveEvent, '${injector.events}');

  final pillShot = Platform.environment['ARD_CHECK_PAUSE'];
  if (pillShot != null) await Future<void>.delayed(Duration(seconds: int.parse(pillShot)));

  // Quality.
  for (final mode in QualityMode.values) {
    client.link!.sendControl(SetQuality(mode));
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await client.link!.readStats();
    await Future<void>.delayed(const Duration(seconds: 3));
    final stats = await client.link!.readStats();
    final limit = QualityProfile.of(mode).maxWidth;
    check(
      'quality ${mode.name}',
      (stats.width ?? 0) > 0 && stats.width! <= limit && (stats.fps ?? 0) > 5,
      '${stats.width}x${stats.height}, ${stats.fps?.toStringAsFixed(1)} fps, '
          '${((stats.bitrate ?? 0) / 1e6).toStringAsFixed(1)} Mbit/s, rtt ${stats.rttMs} ms',
    );
  }
  client.link!.sendControl(const SetQuality(QualityMode.balanced));

  // Another capture inside the same session, as after choosing another display.
  final switchWatch = Stopwatch()..start();
  await transport!.switchMonitor(ours.first);
  await _app.currentState!.nextFrame(switchWatch);
  check('capture can be replaced', true, '${switchWatch.elapsedMilliseconds} ms');

  // Sound.
  final audioWatch = Stopwatch()..start();
  client.link!.sendControl(const SetAudio(enabled: true));
  await client.waitFor(() => client.info!.audioEnabled);
  final audioReady = audioWatch.elapsedMilliseconds;
  final before = await client.audioPackets();
  await Future<void>.delayed(const Duration(seconds: 2));
  final packets = await client.audioPackets() - before;
  await client.link!.readStats();
  await Future<void>.delayed(const Duration(seconds: 2));
  final withAudio = await client.link!.readStats();
  check(
    'sound can be added',
    packets > 0,
    'on after $audioReady ms, $packets packets in 2 s, picture ${withAudio.fps?.round()} fps, '
        'buffer ${withAudio.jitterBufferMs?.toStringAsFixed(1)} ms',
  );
  await transport!.switchMonitor(ours.first);
  final beforeSwitch = await client.audioPackets();
  await Future<void>.delayed(const Duration(seconds: 1));
  check('sound survives a new capture', await client.audioPackets() > beforeSwitch);
  client.link!.sendControl(const SetAudio(enabled: false));
  await client.waitFor(() => !client.info!.audioEnabled);
  await Future<void>.delayed(const Duration(milliseconds: 500));
  final silent = await client.audioPackets();
  await Future<void>.delayed(const Duration(seconds: 1));
  check('sound can be removed', await client.audioPackets() - silent < 5);

  // Files.
  final data = Uint8List(100 * 1024 * 1024);
  final random = Random(7);
  for (var i = 0; i < data.length; i += 4) {
    data.buffer.asByteData().setUint32(i, random.nextInt(1 << 32));
  }
  final hash = sha256.convert(data).toString();
  final pause = _LongestPause();
  final up = Stopwatch()..start();
  final result = await client.sendFile('büyük.bin', data, hash);
  up.stop();
  final saved = File(p.join(received.path, result.savedName ?? '-'));
  check(
    'phone to PC, 100 MB',
    result.isOk && sha256.convert(saved.readAsBytesSync()).toString() == hash,
    '${_speed(data.length, up)}, longest pause of the interface ${pause.stop()} ms',
  );
  saved.renameSync(p.join(shared.path, 'büyük.bin'));
  final down = Stopwatch()..start();
  final downloaded = await client.getFile('Ortak/büyük.bin');
  down.stop();
  check('PC to phone, 100 MB', downloaded == hash, _speed(data.length, down));
  final listing = await client.list('Ortak');
  check('folder listing', listing.entries.single.name == 'büyük.bin');

  // Reconnecting: the phone asks for a new path in the running session.
  final offers = client.offers;
  await client.signal(SessionRestart(client.sessionId));
  await client.waitFor(() => client.offers > offers);
  await Future<void>.delayed(const Duration(seconds: 1));
  final pongs = client.pongs;
  client.link!.sendControl(const Ping(1));
  await client.waitFor(() => client.pongs > pongs);
  await _app.currentState!.nextFrame(Stopwatch()..start());
  check('session survives an ICE restart', client.link!.state == LinkState.connected);

  // The same phone starts over while its session runs and a transfer is open.
  await client.offerOnly('yarım.bin', 1000000);
  client.link!.sendControl(const KeyStroke(key: RemoteKey.ctrl, down: true));
  await client.waitFor(() => injector.events.last is KeyEvent);
  await client.connect(SessionMode.data, expectReplaced: true);
  check('replaced by a data session', client.info!.monitors.isEmpty, '${injector.events.last}');
  check(
    'held key was released',
    injector.events.last == const KeyEvent(VirtualKey(0x11), down: false),
  );
  check(
    'partial file was deleted',
    received.listSync().where((f) => f.path.endsWith('.part')).isEmpty,
  );

  // The end.
  await sessions.end(SessionEndReason.hostEnded);
  await client.waitFor(() => client.ended != null);
  check('phone learns the reason', client.ended == SessionEndReason.hostEnded);
  note('      log: ${log.entries.map((e) => '${e.area}:${e.code}').join(' ')}');
  config = config.copyWith(devices: []);
}

/// True while the window in front belongs to this process.
bool isOwnWindowActive() => using((arena) {
  final processId = arena<Uint32>();
  GetWindowThreadProcessId(GetForegroundWindow(), processId);
  return processId.value == pid;
});

/// Types into a field of this window with the real injector, and only while this window
/// has the focus.
Future<void> _checkRealInput(Win32MonitorSource monitors) async {
  final state = _app.currentState!;
  state.focus.requestFocus();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  if (!state.focus.hasFocus || !isOwnWindowActive()) {
    note('skip  real typing: this window does not have the focus');
    return;
  }
  const text = 'ğüşıİöç🙂';
  final injector = SendInputInjector(monitors);
  injector.send([
    for (final unit in text.codeUnits) ...[
      UnicodeEvent(unit, down: true),
      UnicodeEvent(unit, down: false),
    ],
  ]);
  await Future<void>.delayed(const Duration(milliseconds: 300));
  check('real typing', state.text.text == text, state.text.text);

  final cursor = Win32CursorSource();
  final home = cursor.read();
  if (home == null) return;
  final wrong = <String>[];
  for (final m in monitors.monitors()) {
    for (final (x, y) in [(0.25, 0.25), (0.5, 0.5), (0.7, 0.4)]) {
      final target = m.pixelAt(x, y);
      injector.send([MoveEvent(target)]);
      final at = cursor.read();
      if (at == null || at.x != target.x || at.y != target.y)
        wrong.add('$target ${at?.x},${at?.y}');
    }
  }
  injector.send([MoveEvent(Point(home.x, home.y))]);
  check('real pointer hits the exact pixel', wrong.isEmpty, wrong.join(' '));
}

String _speed(int bytes, Stopwatch watch) {
  final seconds = watch.elapsedMilliseconds / 1000;
  return '${seconds.toStringAsFixed(1)} s, ${(bytes / 1e6 / seconds).toStringAsFixed(1)} MB/s';
}

/// Longest time the main isolate didn't get to run a timer.
class _LongestPause {
  _LongestPause() {
    _timer = Timer.periodic(const Duration(milliseconds: 5), (_) {
      _longest = max(_longest, _watch.elapsedMilliseconds);
      _watch.reset();
    });
  }

  final Stopwatch _watch = Stopwatch()..start();
  late final Timer _timer;
  int _longest = 0;

  int stop() {
    _timer.cancel();
    return _longest;
  }
}

class CheckApp extends StatefulWidget {
  const CheckApp({super.key});

  @override
  State<CheckApp> createState() => _CheckAppState();
}

class _CheckAppState extends State<CheckApp> {
  final RTCVideoRenderer _renderer = RTCVideoRenderer();
  final FocusNode focus = FocusNode();
  final TextEditingController text = TextEditingController();
  late final Future<void> _ready = _renderer.initialize();
  Completer<void>? _frame;

  Future<void> show(MediaStream stream) async {
    await _ready;
    _frame = Completer();
    _renderer
      ..onFirstFrameRendered = _onFrame
      ..srcObject = stream;
    setState(() {});
  }

  void _onFrame() {
    final frame = _frame;
    if (frame != null && !frame.isCompleted) frame.complete();
  }

  /// Time on [watch] when the picture is there.
  Future<int> nextFrame(Stopwatch watch) async {
    await _ready;
    await _frame?.future.timeout(const Duration(seconds: 10));
    return watch.elapsedMilliseconds;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Column(
        children: [
          TextField(focusNode: focus, controller: text),
          Expanded(child: RTCVideoView(_renderer)),
        ],
      ),
    ),
  );
}
