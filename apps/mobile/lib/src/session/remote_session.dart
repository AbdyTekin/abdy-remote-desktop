import 'dart:async';
import 'dart:ui' show Offset;

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../services/signaling_port.dart';
import 'peer_link.dart';
import 'remote_cursor.dart';
import 'session_status.dart';

/// What the user chose for a new session.
class SessionOptions {
  const SessionOptions({this.quality = QualityMode.balanced, this.audio = false, this.monitorId});

  final QualityMode quality;
  final bool audio;
  final String? monitorId;
}

/// Time limits of a session, shortened in tests.
class SessionTimeouts {
  const SessionTimeouts({
    this.server = const Duration(seconds: 12),
    this.answer = const Duration(seconds: 12),
    this.path = const Duration(seconds: 20),
    this.picture = const Duration(seconds: 12),
    this.statistics = const Duration(seconds: 2),
    this.silence = const Duration(milliseconds: 500),
  });

  final Duration server;
  final Duration answer;
  final Duration path;
  final Duration picture;
  final Duration statistics;

  /// How often to check that something still arrives.
  final Duration silence;
}

/// One session with a PC, from the request to its end (FR-04, FR-07).
///
/// State that changes many times a second (cursor, telemetry, statistics) is exposed as
/// listenables and not through Riverpod: only the widgets that draw it have to rebuild.
class RemoteSession {
  RemoteSession({
    required this.hostId,
    required this.mode,
    required SignalingPort signaling,
    required PeerLinkFactory openLink,
    this.options = const SessionOptions(),
    this.timeouts = const SessionTimeouts(),
    void Function(void Function() flush)? scheduleFlush,
  }) : _signaling = signaling,
       _openLink = openLink,
       _scheduleFlush = scheduleFlush ?? _onNextFrame {
    // Whoever doesn't wait for it must not get an unhandled error.
    _usable.future.ignore();
  }

  static const int _historyLength = 40;

  /// Checks without anything new before [isStalled] is set: after a second and a half.
  static const int _silentChecks = 3;

  final String id = newId();
  final String hostId;
  final SessionMode mode;
  final SessionOptions options;
  final SessionTimeouts timeouts;
  final SignalingPort _signaling;
  final PeerLinkFactory _openLink;
  final void Function(void Function() flush) _scheduleFlush;

  final ValueNotifier<SessionStatus> status = ValueNotifier(
    const SessionStatus(SessionPhase.reachingServer),
  );
  final ValueNotifier<HostInfo?> hostInfo = ValueNotifier(null);

  /// The last few minutes, newest last.
  final ValueNotifier<List<Telemetry>> telemetry = ValueNotifier(const []);
  final ValueNotifier<LinkStats> stats = ValueNotifier(const LinkStats());
  final RemoteCursor cursor = RemoteCursor();

  /// True when nothing arrives any more although the connection counts as alive. WebRTC
  /// needs several seconds to notice that the network is gone; until then only this tells
  /// the user why nothing moves. A PC whose screen doesn't change still sends pictures.
  final ValueNotifier<bool> isStalled = ValueNotifier(false);

  final StreamController<String> _clipboard = StreamController.broadcast();
  final StreamController<String> _notices = StreamController.broadcast();
  final StreamController<FileMessage> _fileMessages = StreamController.broadcast(sync: true);
  final StreamController<FileChunk> _fileChunks = StreamController.broadcast(sync: true);
  final Completer<void> _usable = Completer();
  final Completer<void> _ended = Completer();
  final Map<String, Completer<ControlMessage>> _pending = {};
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final List<Envelope> _earlySignals = [];
  final Stopwatch _sinceStart = Stopwatch();

  PeerLink? _link;
  Timer? _phaseTimer;
  Timer? _statsTimer;
  Timer? _silenceTimer;
  int? _receivedBytes;
  int _silent = 0;
  Timer? _settleTimer;
  String? _requestId;
  DateTime? _startedAt;
  DateTime? _connectedAt;
  int? _firstFrameMs;
  int _rttSum = 0;
  int _rttCount = 0;
  int _sequence = 0;
  bool _flushScheduled = false;
  String _endReason = SessionEndReason.clientLeft.name;

  /// Clipboard texts copied on the PC.
  Stream<String> get clipboard => _clipboard.stream;

  /// Notices of the PC, for example `input_blocked` or `locked`.
  Stream<String> get notices => _notices.stream;
  Stream<FileMessage> get fileMessages => _fileMessages.stream;
  Stream<FileChunk> get fileChunks => _fileChunks.stream;
  RemoteVideo? get video => _link?.video;

  /// Completes when messages can be sent, or fails with a [SessionException].
  Future<void> get usable => _usable.future;
  Future<void> get ended => _ended.future;

  /// Milliseconds from the tap to the first picture (NFR-01).
  int? get firstFrameMs => _firstFrameMs;
  DateTime? get connectedAt => _connectedAt;

  static void _onNextFrame(void Function() flush) =>
      SchedulerBinding.instance.scheduleFrameCallback((_) => flush());

  Future<void> start() async {
    _startedAt = DateTime.now();
    _sinceStart.start();
    _subscriptions
      ..add(_signaling.messages.listen(_onSignal))
      ..add(_signaling.relayErrors.listen(_onRelayError));
    if (!await _waitForServer()) return;
    try {
      final link = await _openLink(sessionId: id, mode: mode, sendSignal: _sendSignal);
      if (status.value.isEnded) return await link.close();
      _attach(link);
      _setPhase(SessionPhase.askingHost, timeouts.answer, SessionProblem.noAnswer);
      final request = await _signaling.send(
        hostId,
        SessionRequest(
          sessionId: id,
          mode: mode,
          quality: options.quality,
          monitorId: options.monitorId,
          audio: options.audio && mode == SessionMode.screen,
        ),
      );
      _requestId = request.id;
    } on ProtocolException {
      _fail(SessionProblem.serverUnreachable);
    } on Object catch (error) {
      debugPrint('session could not start: ${error.runtimeType}');
      _fail(SessionProblem.hostError);
    }
  }

  Future<bool> _waitForServer() async {
    if (_signaling.status == SignalingStatus.online) return true;
    _signaling.retryNow();
    try {
      await Future.any([
        _signaling.statuses.firstWhere((status) => status == SignalingStatus.online),
        ended,
      ]).timeout(timeouts.server);
    } on Exception {
      _fail(
        _signaling.lastError == 'clock_skew'
            ? SessionProblem.clockSkew
            : SessionProblem.serverUnreachable,
      );
    } on StateError {
      _fail(SessionProblem.serverUnreachable);
    }
    return !status.value.isEnded;
  }

  Future<void> _sendSignal(SignalPayload payload) => _signaling.send(hostId, payload);

  void _attach(PeerLink link) {
    _link = link;
    link
      ..onControl = _onControl
      ..onStats = _onStats
      ..onFileMessage = _fileMessages.add
      ..onFileChunk = _fileChunks.add;
    _subscriptions.add(link.states.listen(_onLinkState));
    link.video.size.addListener(_onVideoSize);
    unawaited(link.channelsOpen.then((_) => _onChannelsOpen(), onError: (Object _) {}));
    for (final signal in _earlySignals) {
      unawaited(link.handleSignal(signal).catchError((Object _) {}));
    }
    _earlySignals.clear();
  }

  void _onSignal(Envelope envelope) {
    if (envelope.from != hostId || status.value.isEnded) return;
    if (envelope.payload['sessionId'] != id) return;
    try {
      switch (envelope.type) {
        case SignalType.sessionReject:
          _fail(problemForReject(SessionReject.fromJson(envelope.reader).reason));
        case SignalType.sessionEnd:
          _fail(problemForEnd(SessionEnd.fromJson(envelope.reader).reason));
        case SignalType.sessionOffer || SignalType.sessionCandidate:
          if (status.value.phase == SessionPhase.askingHost) {
            _setPhase(SessionPhase.findingPath, timeouts.path, SessionProblem.noPath);
          }
          final link = _link;
          if (link == null) {
            _earlySignals.add(envelope);
          } else {
            unawaited(link.handleSignal(envelope).catchError((Object _) {}));
          }
      }
    } on ProtocolException catch (error) {
      debugPrint('session message skipped (${error.code})');
    }
  }

  /// Only the request decides about the session. Lost candidates are normal, and a restart
  /// that couldn't be delivered is repeated by the link.
  void _onRelayError(RelayError error) {
    if (error.ref == _requestId && !_usable.isCompleted) _fail(problemForRelayError(error.code));
  }

  void _onChannelsOpen() {
    if (status.value.isEnded) return;
    _connectedAt = DateTime.now();
    if (!_usable.isCompleted) _usable.complete();
    _statsTimer = Timer.periodic(timeouts.statistics, (_) => unawaited(_readStats()));
    if (mode == SessionMode.screen) {
      _silenceTimer = Timer.periodic(timeouts.silence, (_) => unawaited(_checkSilence()));
    }
    if (mode == SessionMode.data || _firstFrameMs != null) {
      _setPhase(SessionPhase.live);
    } else {
      _setPhase(SessionPhase.waitingForPicture, timeouts.picture, SessionProblem.captureFailed);
    }
  }

  void _onVideoSize() {
    if (_firstFrameMs != null || _link?.video.size.value == null) return;
    _firstFrameMs = _sinceStart.elapsedMilliseconds;
    if (status.value.phase == SessionPhase.waitingForPicture) _setPhase(SessionPhase.live);
  }

  void _onLinkState(LinkState state) {
    if (status.value.isEnded) return;
    switch (state) {
      case LinkState.reconnecting when _usable.isCompleted:
        _setPhase(SessionPhase.reconnecting);
      case LinkState.connected when status.value.phase == SessionPhase.reconnecting:
        _setPhase(SessionPhase.live);
      case LinkState.closed:
        _fail(_usable.isCompleted ? SessionProblem.connectionLost : SessionProblem.noPath);
      default:
        break;
    }
  }

  void _setPhase(SessionPhase phase, [Duration? limit, SessionProblem? problem]) {
    if (status.value.isEnded) return;
    _phaseTimer?.cancel();
    _phaseTimer = limit == null ? null : Timer(limit, () => _fail(problem!));
    status.value = SessionStatus(phase);
    if (phase != SessionPhase.live) _heard();
  }

  Future<void> _readStats() async {
    final link = _link;
    if (link == null || link.state != LinkState.connected) return;
    try {
      final next = await link.readStats();
      if (status.value.isEnded) return;
      stats.value = next;
      final rtt = next.rttMs;
      if (rtt != null) {
        _rttSum += rtt;
        _rttCount++;
      }
    } on Object catch (error) {
      debugPrint('statistics failed: ${error.runtimeType}');
    }
  }

  Future<void> _checkSilence() async {
    final link = _link;
    if (link == null || status.value.phase != SessionPhase.live) return;
    final int? bytes;
    try {
      bytes = await link.receivedBytes();
    } on Object {
      return; // The connection was closed meanwhile.
    }
    if (status.value.phase != SessionPhase.live) return;
    if (bytes == null || bytes != _receivedBytes) {
      _receivedBytes = bytes;
      _heard();
    } else if (++_silent >= _silentChecks) {
      isStalled.value = true;
    }
  }

  void _heard() {
    _silent = 0;
    isStalled.value = false;
  }

  void _onControl(ControlMessage message) {
    switch (message) {
      case HostInfo():
        hostInfo.value = message;
      case ClipboardText(:final text):
        _clipboard.add(text);
      case ActionResult(ref: ActionResult.hostNoticeRef, :final code):
        _notices.add(code);
      case ActionResult(:final ref):
        _pending.remove(ref)?.complete(message);
      case FolderListing(:final ref):
        _pending.remove(ref)?.complete(message);
      default:
        break;
    }
  }

  void _onStats(StatsMessage message) {
    switch (message) {
      case Telemetry():
        final history = [...telemetry.value, message];
        telemetry.value = history.length > _historyLength
            ? history.sublist(history.length - _historyLength)
            : history;
      case CursorPosition():
        cursor.onHostReport(message);
    }
  }

  // Commands. All of them return false, and do nothing, while the connection is down.

  bool send(ControlMessage message) => _link?.sendControl(message) ?? false;
  bool sendFileMessage(FileMessage message) => _link?.sendFileMessage(message) ?? false;

  Future<void> sendFileChunk(FileChunk chunk) {
    final link = _link;
    if (link == null) throw const ProtocolException('channel_closed');
    return link.sendFileChunk(chunk);
  }

  /// Sends a message that the PC answers, and returns the answer.
  Future<ControlMessage> ask(
    ControlMessage Function(String ref) build, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final ref = newId();
    final answer = Completer<ControlMessage>();
    _pending[ref] = answer;
    if (!send(build(ref))) {
      _pending.remove(ref);
      throw const SessionException(SessionProblem.connectionLost);
    }
    try {
      return await answer.future.timeout(timeout);
    } on TimeoutException {
      throw const SessionException(SessionProblem.noAnswer);
    } finally {
      _pending.remove(ref);
    }
  }

  void moveCursorBy(Offset fraction) {
    cursor.moveBy(fraction);
    _queueMove();
  }

  void moveCursorTo(Offset fraction) {
    cursor.moveTo(fraction);
    _queueMove();
  }

  /// At most one position per frame: a touch screen reports twice as often, and only the
  /// newest position counts.
  void _queueMove() {
    if (_flushScheduled) return;
    _flushScheduled = true;
    _scheduleFlush(_flushMove);
  }

  void _flushMove() {
    _flushScheduled = false;
    if (status.value.isEnded) return;
    _sendMove();
    // The channel may lose the very last position, and nothing would follow to correct it.
    _settleTimer?.cancel();
    _settleTimer = Timer(const Duration(milliseconds: 70), _sendMove);
  }

  void _sendMove() => _link?.sendPointer(
    PointerMove.fromFraction(seq: _sequence++, x: cursor.position.dx, y: cursor.position.dy),
  );

  /// Clicks and scrolls hit what is under the pointer, so it has to be back inside first.
  void _keepInBounds() {
    if (!cursor.isInBounds) moveCursorTo(cursor.position);
  }

  bool button(MouseButton button, {required bool down}) {
    _keepInBounds();
    return send(
      PointerButton(button: button, down: down, x: cursor.position.dx, y: cursor.position.dy),
    );
  }

  bool scroll(double dx, double dy) {
    _keepInBounds();
    return send(Scroll(dx: dx.clamp(-50, 50), dy: dy.clamp(-50, 50)));
  }

  bool click(MouseButton which) {
    final pressed = button(which, down: true);
    return button(which, down: false) && pressed;
  }

  /// The network has changed: look for a new path right away instead of waiting until the
  /// old one is declared dead.
  void onNetworkChanged() {
    if (_usable.isCompleted && !status.value.isEnded) _link?.reconnect();
  }

  void _fail(SessionProblem problem) {
    if (status.value.isEnded) return;
    _endReason = problem.name;
    unawaited(_finish(SessionStatus(SessionPhase.ended, problem)));
  }

  /// Ends the session because the user wants to.
  Future<void> close() async {
    if (status.value.isEnded) return;
    _endReason = SessionEndReason.clientLeft.name;
    await _finish(const SessionStatus(SessionPhase.ended));
  }

  Future<void> _finish(SessionStatus last) async {
    _phaseTimer?.cancel();
    _statsTimer?.cancel();
    _silenceTimer?.cancel();
    _settleTimer?.cancel();
    status.value = last;
    _heard();
    if (!_usable.isCompleted) {
      _usable.completeError(SessionException(last.problem ?? SessionProblem.connectionLost));
    }
    for (final answer in _pending.values) {
      if (!answer.isCompleted) {
        answer.completeError(const SessionException(SessionProblem.connectionLost));
      }
    }
    _pending.clear();
    // The host would notice by itself after a while; telling it frees the PC at once.
    if (last.problem != SessionProblem.endedByHost && last.problem != SessionProblem.replaced) {
      try {
        await _sendSignal(SessionEnd(sessionId: id, reason: SessionEndReason.clientLeft));
      } on Object {
        // Without a server there is nobody to tell.
      }
    }
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    final link = _link;
    link?.video.size.removeListener(_onVideoSize);
    await link?.close();
    await _clipboard.close();
    await _notices.close();
    await _fileMessages.close();
    await _fileChunks.close();
    if (!_ended.isCompleted) _ended.complete();
  }

  /// Record for the history (FR-63), or null if the session never got a connection.
  SessionLogEntry? toLogEntry({DateTime? now}) {
    final connected = _connectedAt;
    final started = _startedAt;
    if (connected == null || started == null) return null;
    return SessionLogEntry(
      id: id,
      hostId: hostId,
      startedAt: started.millisecondsSinceEpoch,
      durationSeconds: (now ?? DateTime.now()).difference(connected).inSeconds,
      mode: mode,
      connection: stats.value.connection,
      endReason: _endReason,
      averageRttMs: _rttCount == 0 ? null : (_rttSum / _rttCount).round(),
      firstFrameMs: _firstFrameMs,
    );
  }
}

class SessionException implements Exception {
  const SessionException(this.problem);

  final SessionProblem problem;

  @override
  String toString() => 'SessionException(${problem.name})';
}
