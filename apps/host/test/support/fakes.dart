// The fakes live as long as their test.
// ignore_for_file: close_sinks

import 'dart:async';
import 'dart:ui' show Locale;

import 'package:ard_host/src/app/host_runtime.dart';
import 'package:ard_host/src/core/app_log.dart';
import 'package:ard_host/src/core/config_store.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/input/input_events.dart';
import 'package:ard_host/src/session/session_services.dart';
import 'package:ard_host/src/session/session_transport.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_host/src/system/app_windows.dart';
import 'package:ard_host/src/system/autostart.dart';
import 'package:ard_host/src/system/cursor_source.dart';
import 'package:ard_host/src/system/monitors.dart';
import 'package:ard_host/src/system/native_shell.dart';
import 'package:ard_host/src/system/power_control.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

const DisplayMonitor primaryMonitor = DisplayMonitor(
  id: '0',
  number: 1,
  left: 0,
  top: 0,
  width: 2560,
  height: 1440,
  primary: true,
);

/// Left of the primary display and a little higher, so both coordinates are negative.
const DisplayMonitor leftMonitor = DisplayMonitor(
  id: '3',
  number: 2,
  left: -1920,
  top: -200,
  width: 1920,
  height: 1080,
  primary: false,
);

class RecordingInjector implements InputInjector {
  final List<InputEvent> events = [];
  bool accepts = true;

  @override
  bool send(List<InputEvent> batch) {
    events.addAll(batch);
    return accepts;
  }

  List<InputEvent> take() {
    final result = List.of(events);
    events.clear();
    return result;
  }
}

class FakeMonitors implements MonitorSource {
  List<DisplayMonitor> list = [primaryMonitor, leftMonitor];

  @override
  List<DisplayMonitor> monitors() => list;
}

class FakeCursor implements CursorSource {
  CursorState? state = (x: 1280, y: 720, visible: true, shape: CursorShape.arrow);

  @override
  CursorState? read() => state;
}

class FakeLauncher implements AppLauncher {
  final List<ApprovedApp> launched = [];
  final List<Uri?> links = [];
  bool succeeds = true;

  /// False for an app whose window never shows up.
  bool comesToFront = true;

  @override
  Future<bool> open(ApprovedApp app, {Uri? link}) async {
    launched.add(app);
    links.add(link);
    return succeeds;
  }

  @override
  bool isInFront(ApprovedApp app) => comesToFront;

  @override
  void bringToFront(ApprovedApp app) {}
}

class FakeWindows implements AppWindows {
  Map<int, String> programs = {};
  final List<Uri> opened = [];

  @override
  int foreground = 0;

  @override
  String? programOf(int window) => programs[window];

  @override
  int windowOf(String program) =>
      programs.entries.where((entry) => entry.value == program).firstOrNull?.key ?? 0;

  @override
  void activate(int window) => foreground = window;

  @override
  void allowForeground() {}

  @override
  bool openLink(Uri link) {
    opened.add(link);
    return true;
  }

  @override
  bool get hasClaude => true;
}

class FakePower implements PowerControl {
  final List<String> calls = [];
  bool sleeps = true;

  @override
  Future<bool> lock() async {
    calls.add('lock');
    return true;
  }

  @override
  Future<bool> sleep() async {
    calls.add('sleep');
    return sleeps;
  }
}

class FakeAutostart implements Autostart {
  @override
  bool isEnabled = false;

  @override
  bool setEnabled({required bool enabled}) {
    isEnabled = enabled;
    return true;
  }
}

class FakeShell implements NativeShell {
  final StreamController<ShellEvent> eventSink = StreamController.broadcast(sync: true);
  final StreamController<String> menuSink = StreamController.broadcast(sync: true);
  final List<String> calls = [];
  ({String text, String button, bool screen})? pill;
  TrayStatus? tray;
  List<TrayMenuEntry> menu = const [];
  final List<(String, String)> notifications = [];
  String? clipboard;
  bool clipboardIsPrivate = false;
  double? volume;
  bool awake = false;
  int awakeRequests = 0;
  bool pillFails = false;
  bool onAcPower = true;
  String? folderToPick;
  String? appToPick;

  @override
  Stream<ShellEvent> get events => eventSink.stream;

  @override
  Stream<String> get menuSelections => menuSink.stream;

  @override
  Future<void> showWindow() async => calls.add('showWindow');

  @override
  Future<void> hideWindow() async => calls.add('hideWindow');

  @override
  Future<void> setDarkFrame({required bool dark}) async {}

  @override
  Future<void> quit() async => calls.add('quit');

  @override
  Future<void> updateTray(TrayStatus status, String tooltip, List<TrayMenuEntry> entries) async {
    tray = status;
    menu = entries;
  }

  @override
  Future<void> notify(String title, String body) async => notifications.add((title, body));

  @override
  Future<void> showPill({
    required String text,
    required String button,
    required bool screen,
  }) async {
    if (pillFails) throw StateError('no window');
    pill = (text: text, button: button, screen: screen);
  }

  @override
  Future<void> hidePill() async => pill = null;

  @override
  Future<String?> pickFolder(String title) async => folderToPick;

  @override
  Future<String?> pickApp(String title, String filterName) async => appToPick;

  @override
  Future<String?> readClipboard() async => clipboardIsPrivate ? null : clipboard;

  /// Like Windows, this announces its own change.
  @override
  Future<bool> writeClipboard(String text) async {
    clipboard = text;
    eventSink.add(ShellEvent.clipboardChanged);
    return true;
  }

  @override
  Future<SystemSnapshot> systemSnapshot() async =>
      const SystemSnapshot(memoryFree: 8, memoryTotal: 16, network: NetworkKind.wifi);

  @override
  Future<List<String>> wiredMacAddresses() async => const [];

  ({int x, int y})? caret;

  @override
  Future<({int x, int y})?> caretPosition() async => caret;

  @override
  Future<bool> setVolume(double level) async {
    volume = level;
    return true;
  }

  @override
  Future<bool> isOnAcPower() async => onAcPower;

  @override
  Future<void> keepAwake({required bool on}) async {
    awake = on;
    awakeRequests++;
  }

  @override
  Future<bool> sleep() async => true;
}

/// A connection without a network. The test decides when it connects and breaks.
class FakeTransport implements SessionTransport {
  FakeTransport(this.sessionId, this.handlers);

  final String sessionId;
  final TransportHandlers handlers;
  final StreamController<LinkState> _states = StreamController.broadcast(sync: true);
  final Completer<void> _ready = Completer()..future.ignore();
  final List<ControlMessage> control = [];
  final List<StatsMessage> stats = [];
  final List<FileMessage> files = [];
  final List<Envelope> signals = [];
  final List<DisplayMonitor?> opened = [];
  final List<DisplayMonitor> switched = [];
  final List<QualityMode> qualities = [];
  bool captureFails = false;
  bool audio = false;
  bool audioFails = false;
  bool switchFails = false;
  int signalingReturns = 0;
  bool closed = false;

  @override
  LinkState state = LinkState.connecting;

  void connect() {
    setState(LinkState.connected);
    _ready.complete();
  }

  void setState(LinkState next) {
    state = next;
    _states.add(next);
  }

  void receive(ControlMessage message) => handlers.onControl(message.encode());

  T last<T extends ControlMessage>() => control.whereType<T>().last;

  @override
  Stream<LinkState> get states => _states.stream;

  @override
  Future<void> get ready => _ready.future;

  @override
  Future<void> open(DisplayMonitor? monitor) async {
    if (captureFails) throw const CaptureException();
    opened.add(monitor);
  }

  @override
  Future<void> handleSignal(Envelope envelope) async => signals.add(envelope);

  @override
  Future<void> switchMonitor(DisplayMonitor monitor) async {
    if (switchFails) throw const CaptureException();
    switched.add(monitor);
  }

  @override
  Future<void> setQuality(QualityMode mode) async => qualities.add(mode);

  @override
  Future<void> setAudio({required bool enabled}) async {
    if (audioFails) throw const ProtocolException('offline');
    audio = enabled;
  }

  @override
  bool get isAudioOn => audio;

  @override
  Future<void> onSignalingBack() async => signalingReturns++;

  @override
  bool sendControl(ControlMessage message) {
    if (closed) return false;
    control.add(message);
    return true;
  }

  @override
  bool sendStats(StatsMessage message) {
    if (closed) return false;
    stats.add(message);
    return true;
  }

  @override
  bool sendFileMessage(FileMessage message) {
    if (closed) return false;
    files.add(message);
    return true;
  }

  @override
  Future<void> sendFileChunk(FileChunk chunk) async {}

  @override
  Future<void> close() async {
    closed = true;
    if (!_ready.isCompleted) _ready.completeError(const ProtocolException('channel_closed'));
  }
}

/// Remembers every transport it made.
class FakeTransports {
  final List<FakeTransport> all = [];
  bool captureFails = false;
  bool audioFails = false;

  FakeTransport get last => all.last;

  Future<SessionTransport> create({
    required String sessionId,
    required TransportHandlers handlers,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) async {
    final transport = FakeTransport(sessionId, handlers)
      ..captureFails = captureFails
      ..audioFails = audioFails;
    all.add(transport);
    return transport;
  }
}

/// Everything a session needs, without a desktop.
class SessionBench {
  SessionBench({HostConfig config = const HostConfig(deviceName: 'Dizüstü')})
    : config = ConfigController(config);

  final ConfigController config;
  final FakeShell shell = FakeShell();
  final FakeMonitors monitors = FakeMonitors();
  final FakeCursor cursor = FakeCursor();
  final RecordingInjector injector = RecordingInjector();
  final FakeLauncher launcher = FakeLauncher();
  final FakePower power = FakePower();
  final FakeTransports transports = FakeTransports();
  final AppLog log = AppLog();
  String receiveFolder = 'unused';

  late final SessionServices services = SessionServices(
    config: () => config.value,
    shell: shell,
    monitors: monitors,
    cursor: cursor,
    injector: injector,
    launcher: launcher,
    power: power,
    createTransport: transports.create,
    receiveFolder: () => receiveFolder,
    monitorName: (monitor) => 'Ekran ${monitor.number}',
    onFilesSaved: (_) {},
    isLocked: () => false,
    log: log,
  );
}

/// A relay with one connected host, reduced to what the host sees of it.
class FakeRelay {
  FakeRelay(this.host);

  final DeviceIdentity host;
  final List<Envelope> received = [];
  _FakeSocket? _socket;
  int connections = 0;

  /// While false, connections fail.
  bool reachable = true;

  WebSocketChannel connect(Uri uri) {
    if (!reachable) throw StateError('unreachable');
    connections++;
    final socket = _socket = _FakeSocket(_onFrame);
    say(SignalType.authChallenge, {'nonce': 'n'});
    return socket;
  }

  void _onFrame(Object? frame) {
    final envelope = Envelope.decode(frame! as String);
    if (envelope.type == SignalType.authHello) {
      say(SignalType.authOk, const {});
    } else {
      received.add(envelope);
    }
  }

  void say(String type, Map<String, Object?> payload) => _socket?.incoming.add(
    Envelope.fromServer(type: type, to: host.deviceId, payload: payload).encode(),
  );

  /// Ends the connection and refuses new ones until [reachable] is set again.
  Future<void> drop() async {
    reachable = false;
    await _socket?.incoming.close();
    _socket = null;
  }

  void deliver(Envelope envelope) => _socket?.incoming.add(envelope.encode());

  Iterable<Envelope> ofType(String type) => received.where((e) => e.type == type);
}

class _FakeSocket extends StreamChannelMixin<Object?> implements WebSocketChannel {
  _FakeSocket(this._onFrame);

  final void Function(Object? frame) _onFrame;
  final StreamController<Object?> incoming = StreamController();

  @override
  Stream<Object?> get stream => incoming.stream;

  @override
  late final WebSocketSink sink = _FakeSink(_onFrame);

  @override
  Future<void> get ready => Future.value();

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;
}

class _FakeSink implements WebSocketSink {
  _FakeSink(this._onFrame);

  final void Function(Object? frame) _onFrame;

  @override
  void add(Object? data) => _onFrame(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<Object?> stream) async {}

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}

  @override
  Future<void> get done => Completer<void>().future;
}

/// A complete host on fakes.
class RuntimeBench {
  RuntimeBench._(this.session, this.relay, this.runtime, this.autostart);

  static Future<RuntimeBench> create({
    HostConfig config = const HostConfig(deviceName: 'Dizüstü'),
    DeviceIdentity? identity,
  }) async {
    final host = identity ?? await DeviceIdentity.generate();
    final bench = SessionBench(config: config);
    final relay = FakeRelay(host);
    final autostart = FakeAutostart();
    final runtime = HostRuntime(
      identity: host,
      config: bench.config,
      log: bench.log,
      defaultReceiveFolder: r'C:\Users\Kullanıcı\Downloads\Abdy Remote',
      systemLocale: () => const Locale('tr', 'TR'),
      startedAt: DateTime.now().subtract(const Duration(seconds: 1)),
      platform: HostPlatform(
        shell: bench.shell,
        monitors: bench.monitors,
        cursor: bench.cursor,
        injector: bench.injector,
        launcher: bench.launcher,
        power: bench.power,
        autostart: autostart,
        createTransport: bench.transports.create,
        createClient: ({required server, required deviceName, required replayGuard}) =>
            SignalingClient(
              identity: host,
              server: server,
              deviceName: deviceName,
              kind: DeviceKind.host,
              appVersion: '1.0.0',
              replayGuard: replayGuard,
              keyFor: (id) => bench.config.value.device(id)?.publicKey,
              connect: relay.connect,
            ),
      ),
    );
    return RuntimeBench._(bench, relay, runtime, autostart);
  }

  final SessionBench session;
  final FakeRelay relay;
  final HostRuntime runtime;
  final FakeAutostart autostart;

  FakeShell get shell => session.shell;

  Future<void> goOnline() async {
    await runtime.start();
    await until(() => runtime.link.value.isOnline);
  }

  /// A signed message from [phone] to this host.
  Future<void> fromPhone(DeviceIdentity phone, SignalPayload payload, {String? to}) async =>
      relay.deliver(
        await Envelope.signed(
          identity: phone,
          type: payload.type,
          to: to ?? runtime.identity.deviceId,
          payload: payload.toJson(),
        ),
      );
}

PairedDevice paired(DeviceIdentity phone, {String name = 'Telefon', DateTime? at}) => PairedDevice(
  publicKey: phone.publicKey,
  name: name,
  pairedAt: at ?? DateTime(2026, 12, 1),
  server: 'https://ard.example.ts.net',
);

/// Lets pending work run until [condition] holds.
Future<void> until(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final watch = Stopwatch()..start();
  while (!condition()) {
    if (watch.elapsed > timeout) throw TimeoutException('condition was never met');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
