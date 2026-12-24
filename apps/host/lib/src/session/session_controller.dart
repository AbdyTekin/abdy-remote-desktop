import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/foundation.dart';

import '../core/host_config.dart';
import '../core/server_link.dart';
import 'host_session.dart';
import 'session_services.dart';
import 'session_transport.dart';

/// What the person at the PC sees about the running session.
@immutable
class ActiveSession {
  const ActiveSession({
    required this.sessionId,
    required this.deviceId,
    required this.deviceName,
    required this.mode,
    required this.startedAt,
    this.state = LinkState.connecting,
  });

  final String sessionId;
  final String deviceId;
  final String deviceName;
  final SessionMode mode;
  final DateTime startedAt;
  final LinkState state;

  ActiveSession withState(LinkState state) => ActiveSession(
    sessionId: sessionId,
    deviceId: deviceId,
    deviceName: deviceName,
    mode: mode,
    startedAt: startedAt,
    state: state,
  );
}

/// Decides who may connect and makes sure that there is at most one session.
///
/// [value] is set before anything is captured or connected and cleared as the session
/// ends, so whatever shows it can't miss a session (FR-06).
class SessionController extends ValueNotifier<ActiveSession?> {
  SessionController({
    required SessionServices services,
    required SendSignal send,
    required void Function(String deviceId, DateTime time) onConnected,
    this.connectTimeout = const Duration(seconds: 25),
  }) : _services = services,
       _send = send,
       _onConnected = onConnected,
       super(null);

  final SessionServices _services;
  final SendSignal _send;
  final void Function(String deviceId, DateTime time) _onConnected;

  /// How long a phone may take to connect after its request.
  final Duration connectTimeout;

  HostSession? _session;
  Timer? _connectTimer;

  /// The end of the previous session. The next one waits for it, so that two never hold
  /// the capture at the same time.
  Future<void> _closing = Future.value();

  /// Handles a verified `session.*` message.
  Future<void> handle(Envelope envelope) async {
    final PairedDevice? device = _services.config().device(envelope.from);
    // The signature was checked against the paired key, but the owner may have revoked
    // the phone while the message was on its way.
    if (device == null) return;
    try {
      if (envelope.type == SignalType.sessionRequest) {
        await _onRequest(device, SessionRequest.fromJson(envelope.reader));
      } else {
        await _onSessionMessage(envelope, envelope.reader.string('sessionId', max: 64));
      }
    } on ProtocolException catch (error) {
      _services.log.add('session', error.code);
    }
  }

  Future<void> _onRequest(PairedDevice device, SessionRequest request) async {
    final current = value;
    if (current != null) {
      if (current.deviceId != device.id) {
        await _reply(
          device.id,
          SessionReject(sessionId: request.sessionId, reason: SessionRejectReason.busy),
        );
        return;
      }
      if (current.sessionId == request.sessionId) return;
      // The same phone starts over, for example after its app was restarted.
      unawaited(end(SessionEndReason.replaced));
    }
    await _start(device, request);
  }

  Future<void> _onSessionMessage(Envelope envelope, String sessionId) async {
    final current = value;
    if (current == null || current.sessionId != sessionId || current.deviceId != envelope.from) {
      if (envelope.type == SignalType.sessionRestart) {
        // The phone tries to revive a session that this host no longer has.
        await _reply(
          envelope.from,
          SessionEnd(sessionId: sessionId, reason: SessionEndReason.connectionLost),
        );
      }
      return;
    }
    if (envelope.type == SignalType.sessionEnd || envelope.type == SignalType.sessionReject) {
      await end(SessionEndReason.clientLeft, notify: false);
    } else {
      await _session?.handleSignal(envelope);
    }
  }

  Future<void> _start(PairedDevice device, SessionRequest request) async {
    final session = HostSession(
      request: request,
      services: _services,
      sendSignal: (payload) async => _send(device.id, payload),
    );
    _session = session;
    value = ActiveSession(
      sessionId: request.sessionId,
      deviceId: device.id,
      deviceName: device.name,
      mode: request.mode,
      startedAt: DateTime.now(),
    );
    _services.log.add('session', 'started_${request.mode.name}');
    await _closing;
    if (!identical(_session, session)) return;
    _connectTimer = Timer(connectTimeout, () => unawaited(end(SessionEndReason.connectionLost)));
    try {
      await session.open(onLinkState: (state) => _onLinkState(session, state));
      if (!identical(_session, session)) return;
      _connectTimer?.cancel();
      _onConnected(device.id, DateTime.now());
    } on Object catch (error) {
      if (!identical(_session, session)) return;
      _services.log.error('session', error);
      final reason = error is CaptureException
          ? SessionRejectReason.captureFailed
          : SessionRejectReason.internalError;
      await end(SessionEndReason.connectionLost, notify: false);
      await _reply(device.id, SessionReject(sessionId: request.sessionId, reason: reason));
    }
  }

  void _onLinkState(HostSession session, LinkState state) {
    if (!identical(_session, session)) return;
    if (state == LinkState.closed) {
      unawaited(end(SessionEndReason.connectionLost));
    } else {
      value = value?.withState(state);
    }
  }

  /// Ends the running session, if there is one. With [notify] the phone learns why.
  Future<void> end(SessionEndReason reason, {bool notify = true}) async {
    final session = _session;
    final current = value;
    if (session == null || current == null) return;
    _session = null;
    _connectTimer?.cancel();
    _services.log.add('session', 'ended_${reason.name}');
    // The phone is told while the message can still be sent, before the slower cleanup.
    final told = notify
        ? _reply(current.deviceId, SessionEnd(sessionId: current.sessionId, reason: reason))
        : Future<void>.value();
    final closing = _closing = _closing
        .then((_) => session.close())
        .catchError((Object error) => _services.log.error('session', error));
    value = null;
    await told;
    await closing;
  }

  /// Called when a pairing ends: its session must not outlive it.
  Future<void> onRevoked(String deviceId) async {
    if (value?.deviceId == deviceId) await end(SessionEndReason.revoked);
  }

  /// Passes something that happened on the PC to the running session.
  void withSession(void Function(HostSession session) action) {
    final session = _session;
    if (session != null) action(session);
  }

  Future<void> _reply(String to, SignalPayload payload) async {
    try {
      await _send(to, payload);
    } on ProtocolException {
      _services.log.add('session', 'reply_not_sent');
    }
  }
}
