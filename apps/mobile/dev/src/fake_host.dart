import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:ard_mobile/src/services/signaling_port.dart';
import 'package:ard_mobile/src/session/peer_link.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:crypto/crypto.dart';

import 'desktop_picture.dart';

/// A PC that exists only in this process. Used by the developer preview and by the tests:
/// it answers the same messages as the real host, without a network and without WebRTC.
class FakeHost {
  FakeHost(this.identity, {this.name = 'Dizüstü', this.monitors = defaultMonitors});

  static Future<FakeHost> create({
    String name = 'Dizüstü',
    List<MonitorInfo> monitors = defaultMonitors,
  }) async => FakeHost(
    // A fixed seed, so that the preview keeps its data between starts.
    await DeviceIdentity.fromSeed(sha256.convert(name.codeUnits).bytes),
    name: name,
    monitors: monitors,
  );

  static const List<MonitorInfo> defaultMonitors = [
    MonitorInfo(id: 'm1', name: 'Dizüstü ekranı', width: 2560, height: 1600, primary: true),
    MonitorInfo(id: 'm2', name: 'Harici ekran', width: 1920, height: 1080, primary: false),
  ];

  static final PairingCode pairingCode = PairingCode.parse('ABCDEFGHJKMN');

  final DeviceIdentity identity;
  final String name;
  final List<MonitorInfo> monitors;

  bool isOnline = true;

  /// Set to refuse the next session.
  SessionRejectReason? rejectWith;

  /// Set to refuse the next pairing with this code.
  String? pairingRejection;
  Duration delay = const Duration(milliseconds: 350);

  /// Time for each piece of a file in the preview, so that the progress can be seen.
  Duration chunkDelay = const Duration(milliseconds: 3);
  List<AllowedApp> apps = const [
    AllowedApp(id: 'browser', name: 'Tarayıcı', kind: AppKind.browser),
    AllowedApp(id: 'claude', name: 'Claude', kind: AppKind.claude),
    AllowedApp(id: 'slides', name: 'Sunum'),
    AllowedApp(id: 'music', name: 'Müzik'),
  ];
  String macroResult = ActionResult.okCode;

  /// Everything the phone has sent, for the tests.
  final List<ControlMessage> received = [];
  final List<PointerMove> moves = [];
  final Map<String, Uint8List> savedFiles = {};
  Map<String, Uint8List> sharedFiles = {
    'Belgeler/notlar.txt': Uint8List.fromList(List.generate(300000, (i) => i % 251)),
  };

  String get id => identity.deviceId;

  PeerPresence get presence => PeerPresence(
    deviceId: id,
    name: name,
    kind: DeviceKind.host,
    online: isOnline,
    lastSeen: DateTime.now().subtract(Duration(minutes: isOnline ? 0 : 42)),
  );
}

/// The connection to a server that knows [hosts].
class FakeSignaling implements SignalingPort {
  FakeSignaling({
    required this.identity,
    required this.hosts,
    this.isReachable = true,
    this.isEmpty = false,
  });

  final DeviceIdentity identity;
  final List<FakeHost> hosts;
  bool isReachable;

  /// PC that shows the pairing code, if it isn't one of [hosts] yet.
  FakeHost? pairingHost;

  /// True to report no pairings, as for a phone that was just installed.
  bool isEmpty;

  // Closed in dispose.
  // ignore_for_file: close_sinks
  final StreamController<SignalingStatus> _statuses = StreamController.broadcast();
  final StreamController<Envelope> _messages = StreamController.broadcast();
  final StreamController<Envelope> _pairing = StreamController.broadcast();
  final StreamController<PresenceUpdate> _presence = StreamController.broadcast();
  final StreamController<RelayError> _errors = StreamController.broadcast();
  final StreamController<String> _revocations = StreamController.broadcast();

  @override
  SignalingStatus status = SignalingStatus.offline;

  @override
  String? lastError;

  @override
  Stream<SignalingStatus> get statuses => _statuses.stream;

  @override
  Stream<Envelope> get messages => _messages.stream;

  @override
  Stream<Envelope> get pairing => _pairing.stream;

  @override
  Stream<PresenceUpdate> get presence => _presence.stream;

  @override
  Stream<RelayError> get relayErrors => _errors.stream;

  @override
  Stream<String> get revocations => _revocations.stream;

  final List<Envelope> sent = [];

  void _setStatus(SignalingStatus next) {
    if (status == next) return;
    status = next;
    if (!_statuses.isClosed) _statuses.add(next);
  }

  @override
  void start() => unawaited(connect());

  Future<void> connect() async {
    _setStatus(SignalingStatus.connecting);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (_statuses.isClosed) return;
    if (!isReachable) {
      lastError = 'unreachable';
      return _setStatus(SignalingStatus.offline);
    }
    _setStatus(SignalingStatus.online);
    if (!isEmpty) announce();
  }

  void report(PresenceUpdate update) => _presence.add(update);

  void announce() {
    if (!_presence.isClosed) {
      _presence.add(PresenceUpdate([for (final host in hosts) host.presence], full: true));
    }
  }

  void drop() {
    isReachable = false;
    lastError = 'disconnected';
    _setStatus(SignalingStatus.offline);
  }

  void revoke(String hostId) => _revocations.add(hostId);

  void deliver(Envelope envelope) => _messages.add(envelope);

  void deliverPairing(Envelope envelope) => _pairing.add(envelope);

  @override
  void retryNow() {
    if (status == SignalingStatus.offline) unawaited(connect());
  }

  @override
  Future<void> reconnect() async {
    _setStatus(SignalingStatus.offline);
    await connect();
  }

  @override
  Future<Envelope> send(String to, SignalPayload payload) async {
    if (status != SignalingStatus.online) throw const ProtocolException('offline');
    final envelope = await Envelope.signed(
      identity: identity,
      type: payload.type,
      to: to,
      payload: payload.toJson(),
    );
    sent.add(envelope);
    unawaited(_answer(envelope, payload));
    return envelope;
  }

  Future<void> _answer(Envelope envelope, SignalPayload payload) async {
    void fail(String code) => _errors.add(RelayError(ref: envelope.id, code: code));
    if (payload is PairRequest) return _answerPairing(envelope, payload, fail);
    if (payload is! SessionRequest) return;
    final host = hosts.where((host) => host.id == envelope.to).firstOrNull;
    if (host == null) return fail('not_paired');
    if (!host.isOnline) return fail('offline');
    await Future<void>.delayed(host.delay);
    if (_messages.isClosed) return;
    final reject = host.rejectWith;
    final answer = reject != null
        ? SessionReject(sessionId: payload.sessionId, reason: reject)
        : SessionDescription.offer(sessionId: payload.sessionId, sdp: 'fake');
    _messages.add(
      await Envelope.signed(
        identity: host.identity,
        type: answer.type,
        to: identity.deviceId,
        payload: answer.toJson(),
      ),
    );
  }

  Future<void> _answerPairing(
    Envelope envelope,
    PairRequest request,
    void Function(String code) fail,
  ) async {
    final code = FakeHost.pairingCode;
    if (envelope.to != code.address) return fail('pair_not_found');
    final host = pairingHost ?? hosts.first;
    await Future<void>.delayed(host.delay * 4);
    if (_pairing.isClosed) return;
    final rejection = host.pairingRejection;
    final answer = rejection != null
        ? PairReject(rejection)
        : PairAccept(
            publicKey: host.identity.publicKey,
            name: host.name,
            proof: code.acceptProof(
              host: host.identity.publicKey,
              client: request.publicKey,
              hostName: host.name,
            ),
          );
    _pairing.add(
      await Envelope.signed(
        identity: host.identity,
        type: answer.type,
        to: envelope.from,
        payload: answer.toJson(),
      ),
    );
    if (rejection == null) {
      isEmpty = false;
      if (!hosts.contains(host)) hosts.add(host);
      announce();
    }
  }

  @override
  Future<void> dispose() async {
    status = SignalingStatus.offline;
    for (final controller in <StreamController<Object?>>[
      _statuses,
      _messages,
      _pairing,
      _presence,
      _errors,
      _revocations,
    ]) {
      await controller.close();
    }
  }
}

/// The direct connection to a [FakeHost].
class FakePeerLink implements PeerLink {
  FakePeerLink({required this.host, required this.mode, this.isLive = true}) {
    unawaited(_open());
  }

  final FakeHost host;
  final SessionMode mode;

  /// True to send telemetry and a wandering cursor like a real PC. Off in tests, which
  /// can't finish while a timer is running.
  final bool isLive;

  final StreamController<LinkState> _states = StreamController.broadcast();
  final Completer<void> _channels = Completer();
  final List<Timer> _timers = [];
  final Map<int, _Incoming> _incoming = {};
  late void Function(ControlMessage message) _onControl;
  late void Function(StatsMessage message) _onStats;
  late void Function(FileMessage message) _onFileMessage;
  late void Function(FileChunk chunk) _onFileChunk;
  late String _monitorId = host.monitors.first.id;
  bool _audio = false;
  double _volume = 0.42;
  bool _muted = false;
  int _tick = 0;
  int _received = 0;

  /// True to deliver nothing, like a network that has just gone away.
  bool isSilent = false;

  @override
  LinkState state = LinkState.connecting;

  @override
  late final DesktopVideo video = DesktopVideo(host.monitors.first);

  @override
  Stream<LinkState> get states => _states.stream;

  @override
  Future<void> get channelsOpen => _channels.future;

  @override
  set onControl(void Function(ControlMessage message) handler) => _onControl = handler;

  @override
  set onStats(void Function(StatsMessage message) handler) => _onStats = handler;

  @override
  set onFileMessage(void Function(FileMessage message) handler) => _onFileMessage = handler;

  @override
  set onFileChunk(void Function(FileChunk chunk) handler) => _onFileChunk = handler;

  void setState(LinkState next) {
    state = next;
    if (!_states.isClosed) _states.add(next);
  }

  Future<void> _open() async {
    await Future<void>.delayed(host.delay * 2.5);
    if (state == LinkState.closed) return;
    setState(LinkState.connected);
    _channels.complete();
    await Future<void>.delayed(Duration.zero);
    sendHostInfo();
    sendTelemetry();
    if (isLive) {
      _timers.add(Timer.periodic(const Duration(seconds: 2), (_) => sendTelemetry()));
    }
    if (mode == SessionMode.data) return;
    await Future<void>.delayed(host.delay);
    if (state != LinkState.closed) video.start();
  }

  void sendHostInfo() => _onControl(
    HostInfo(
      name: host.name,
      monitors: mode == SessionMode.screen ? host.monitors : const [],
      apps: host.apps,
      activeMonitorId: mode == SessionMode.screen ? _monitorId : null,
      audioAvailable: mode == SessionMode.screen,
      audioEnabled: _audio,
      fileBrowsing: true,
    ),
  );

  void sendTelemetry() {
    if (state == LinkState.closed) return;
    final t = _tick++;
    double wave(double period, double low, double high) =>
        low + (high - low) * (0.5 + 0.5 * math.sin(t / period) * math.cos(t / (period * 2.7)));
    _onStats(
      Telemetry(
        cpu: wave(2.3, 0.08, 0.46),
        memoryUsed: (wave(9, 9.2, 10.4) * 1073741824).round(),
        memoryTotal: 16 * 1073741824,
        network: NetworkKind.wifi,
        receiveRate: (wave(1.7, 0.05, 3.4) * 1048576).round(),
        sendRate: (wave(2.9, 0.02, 0.6) * 1048576).round(),
        uptimeSeconds: 3 * 3600 + 24 * 60 + t * 2,
        batteryLevel: 0.82,
        charging: true,
        volume: _volume,
        muted: _muted,
        diskFree: 212 * 1073741824,
        diskTotal: 953 * 1073741824,
      ),
    );
  }

  @override
  Future<int?> receivedBytes() async => isSilent ? _received : _received += 1000;

  @override
  Future<void> handleSignal(Envelope envelope) async {}

  @override
  bool sendControl(ControlMessage message) {
    if (state != LinkState.connected) return false;
    host.received.add(message);
    video.onMessage(message);
    void reply(ControlMessage answer) => Timer(host.delay, () {
      if (state != LinkState.closed) _onControl(answer);
    });
    switch (message) {
      case RunMacro(:final ref):
        reply(ActionResult(ref: ref, code: host.macroResult));
      case PowerCommand(:final ref):
        reply(ActionResult(ref: ref, code: ActionResult.okCode));
      case ListFolder(:final ref, :final path):
        reply(FolderListing(ref: ref, path: path, entries: _folder(path)));
      case SelectMonitor(:final monitorId):
        _monitorId = monitorId;
        video.monitor = host.monitors.firstWhere((monitor) => monitor.id == monitorId);
        sendHostInfo();
      case SetAudio(:final enabled):
        _audio = enabled;
        sendHostInfo();
      case SetVolume(:final level):
        _volume = level;
        sendTelemetry();
      case MediaCommand(action: MediaAction.toggleMute):
        _muted = !_muted;
        sendTelemetry();
      default:
        break;
    }
    return true;
  }

  static List<FolderEntry> _folder(String path) {
    final now = DateTime(2026, 12, 20, 14, 5).millisecondsSinceEpoch;
    if (path.isEmpty) {
      return const [
        FolderEntry(name: 'Belgeler', isFolder: true),
        FolderEntry(name: 'Resimler', isFolder: true),
      ];
    }
    return [
      const FolderEntry(name: 'Ders notları', isFolder: true),
      FolderEntry(name: 'notlar.txt', isFolder: false, size: 300000, modified: now),
      FolderEntry(name: 'proje-raporu.pdf', isFolder: false, size: 2483200, modified: now),
      FolderEntry(name: 'sunum.pptx', isFolder: false, size: 18874368, modified: now),
    ];
  }

  @override
  bool sendPointer(PointerMove move) {
    if (state != LinkState.connected) return false;
    host.moves.add(move);
    return true;
  }

  @override
  bool sendFileMessage(FileMessage message) {
    if (state != LinkState.connected) return false;
    switch (message) {
      case FileOffer(:final transfer):
        _incoming[transfer] = _Incoming(message);
        scheduleMicrotask(() => _onFileMessage(FileAccept(transfer)));
      case FileDone(:final transfer, sha256: final expected):
        final file = _incoming.remove(transfer);
        if (file == null) return true;
        final bytes = file.bytes.takeBytes();
        final isOk = sha256.convert(bytes).toString() == expected;
        if (isOk) host.savedFiles[file.offer.name] = bytes;
        scheduleMicrotask(
          () => _onFileMessage(
            FileResult(
              transfer: transfer,
              code: isOk ? FileResult.okCode : 'hash_mismatch',
              savedName: file.offer.name,
            ),
          ),
        );
      case FileCancel(:final transfer):
        _incoming.remove(transfer);
      case FileGet(:final ref, :final path):
        unawaited(_sendShared(ref, path));
      default:
        break;
    }
    return true;
  }

  Future<void> _sendShared(String ref, String path) async {
    final bytes = host.sharedFiles[path];
    await Future<void>.delayed(host.delay);
    if (bytes == null) return _onFileMessage(FileGetFailed(ref: ref, code: 'not_found'));
    _onFileMessage(
      FileOffer(transfer: 1, name: path.split('/').last, size: bytes.length, ref: ref),
    );
    await Future<void>.delayed(host.delay);
    for (var offset = 0; offset < bytes.length; offset += kFileChunkSize) {
      final end = math.min(bytes.length, offset + kFileChunkSize);
      if (isLive) await Future<void>.delayed(host.chunkDelay);
      _onFileChunk(
        FileChunk(transfer: 1, offset: offset, data: Uint8List.sublistView(bytes, offset, end)),
      );
    }
    _onFileMessage(FileDone(transfer: 1, sha256: sha256.convert(bytes).toString()));
  }

  @override
  Future<void> sendFileChunk(FileChunk chunk) async {
    if (state != LinkState.connected) throw const ProtocolException('channel_closed');
    final file = _incoming[chunk.transfer];
    if (file == null) return;
    // Makes progress visible in the preview.
    if (isLive) await Future<void>.delayed(host.chunkDelay);
    file.bytes.add(chunk.data);
    _onFileMessage(FileProgress(transfer: chunk.transfer, received: file.bytes.length));
  }

  @override
  Future<LinkStats> readStats() async => LinkStats(
    rttMs: 14 + _tick % 5,
    fps: isSilent ? 0 : 29.6 + (_tick % 3) * 0.3,
    bitrate: 3400000 + (_tick % 7) * 180000,
    width: 1920,
    height: 1200,
    codec: 'VP8',
    connection: ConnectionKind.tailscale,
  );

  @override
  void reconnect() {
    if (!isLive || state != LinkState.connected) return;
    setState(LinkState.reconnecting);
    _timers.add(Timer(const Duration(seconds: 3), () => setState(LinkState.connected)));
  }

  void sendClipboard(String text) => _onControl(ClipboardText(text));

  void sendNotice(String code) =>
      _onControl(ActionResult(ref: ActionResult.hostNoticeRef, code: code));

  void sendCursor(CursorPosition position) => _onStats(position);

  @override
  Future<void> close() async {
    if (state == LinkState.closed) return;
    setState(LinkState.closed);
    for (final timer in _timers) {
      timer.cancel();
    }
    if (!_channels.isCompleted) {
      _channels.future.ignore();
      _channels.completeError(const ProtocolException('channel_closed'));
    }
    await _states.close();
  }
}

class _Incoming {
  _Incoming(this.offer);

  final FileOffer offer;
  final BytesBuilder bytes = BytesBuilder();
}
