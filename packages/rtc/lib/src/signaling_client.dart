import 'dart:async';
import 'dart:io' show WebSocket;
import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

enum SignalingStatus { offline, connecting, online }

/// Keeps an authenticated WebSocket to the relay open and hands out verified messages.
class SignalingClient {
  SignalingClient({
    required this.identity,
    required this.server,
    required this.deviceName,
    required this.kind,
    required this.appVersion,
    required DevicePublicKey? Function(String deviceId) keyFor,
    this.macAddresses = const [],
    ReplayGuard? replayGuard,
    Duration pingInterval = defaultPingInterval,
    WebSocketChannel Function(Uri uri)? connect,
  }) : _connect =
           connect ??
           ((uri) => IOWebSocketChannel(
             WebSocket.connect(
               '$uri',
               maxPayloadLength: _maxFrameBytes,
             ).then((socket) => socket..pingInterval = pingInterval).timeout(_connectTimeout),
           )),
       _verifier = EnvelopeVerifier(
         selfAddress: identity.deviceId,
         keyFor: keyFor,
         replayGuard: replayGuard,
       );

  /// A connection that died without a word, for example during sleep, is noticed when a
  /// ping stays unanswered: after at most two intervals and a few seconds for closing.
  static const Duration defaultPingInterval = Duration(seconds: 5);

  /// [Envelope.decode] refuses longer messages too, but only after they were received
  /// completely. A UTF-16 unit needs up to three bytes.
  static const int _maxFrameBytes = 3 * 256 * 1024;
  static const Duration _connectTimeout = Duration(seconds: 8);
  static const Duration _handshakeTimeout = Duration(seconds: 10);
  static const Duration _maxBackoff = Duration(seconds: 15);

  final DeviceIdentity identity;
  final Uri server;
  final String deviceName;
  final DeviceKind kind;
  final String appVersion;
  final List<String> macAddresses;
  final WebSocketChannel Function(Uri uri) _connect;
  final EnvelopeVerifier _verifier;

  final StreamController<SignalingStatus> _statuses = StreamController.broadcast();
  final StreamController<Envelope> _messages = StreamController.broadcast();
  final StreamController<Envelope> _pairing = StreamController.broadcast();
  final StreamController<PresenceUpdate> _presence = StreamController.broadcast();
  final StreamController<RelayError> _errors = StreamController.broadcast();
  final StreamController<String> _revocations = StreamController.broadcast();

  WebSocketChannel? _channel;
  // Cancelled in _drop.
  // ignore: cancel_subscriptions
  StreamSubscription<Object?>? _subscription;
  Timer? _retryTimer;
  Timer? _handshakeTimer;
  int _attempt = 0;
  bool _running = false;
  SignalingStatus _status = SignalingStatus.offline;
  String? _lastError;

  SignalingStatus get status => _status;

  /// Stable code of the last failure, for example `unreachable` or `clock_skew`.
  String? get lastError => _lastError;
  Stream<SignalingStatus> get statuses => _statuses.stream;

  /// Messages from paired devices whose signature, age and uniqueness were checked.
  Stream<Envelope> get messages => _messages.stream;

  /// `pair.*` messages. The sender isn't trusted yet, so these are NOT verified: pass
  /// them to [verifyPairRequest] or [verifyPairAccept].
  Stream<Envelope> get pairing => _pairing.stream;
  Stream<PresenceUpdate> get presence => _presence.stream;
  Stream<RelayError> get relayErrors => _errors.stream;

  /// IDs of devices that ended the pairing.
  Stream<String> get revocations => _revocations.stream;

  void start() {
    if (_running) return;
    _running = true;
    _open();
  }

  /// Skips the waiting time, for example when the network has just come back.
  void retryNow() {
    if (!_running || _status != SignalingStatus.offline) return;
    _attempt = 0;
    _retryTimer?.cancel();
    _open();
  }

  /// Replaces the connection, whatever its state. For moments when the old one is probably
  /// dead but nobody has noticed: after sleep, or when the network has changed.
  void reconnect() {
    if (!_running) return;
    _attempt = 0;
    _retryTimer?.cancel();
    unawaited(_drop());
    _open();
  }

  Future<void> stop() async {
    _running = false;
    _retryTimer?.cancel();
    await _drop();
    _setStatus(SignalingStatus.offline);
  }

  Future<void> dispose() async {
    await stop();
    await Future.wait([
      _statuses.close(),
      _messages.close(),
      _pairing.close(),
      _presence.close(),
      _errors.close(),
      _revocations.close(),
    ]);
  }

  /// Signs and sends. Throws `offline` when there is no authenticated connection.
  Future<Envelope> send(String to, SignalPayload payload) async {
    final envelope = await Envelope.signed(
      identity: identity,
      type: payload.type,
      to: to,
      payload: payload.toJson(),
    );
    final channel = _channel;
    if (channel == null || _status != SignalingStatus.online) {
      throw const ProtocolException('offline');
    }
    channel.sink.add(envelope.encode());
    return envelope;
  }

  void _open() {
    _setStatus(SignalingStatus.connecting);
    final uri = server.replace(scheme: server.isScheme('https') ? 'wss' : 'ws', path: '/ws');
    final WebSocketChannel channel;
    try {
      channel = _connect(uri);
    } on Object {
      _onClosed('unreachable');
      return;
    }
    _channel = channel;
    _handshakeTimer = Timer(_handshakeTimeout, () => _onClosed('unreachable'));
    channel.ready.then((_) {}, onError: (Object _) => _closedBy(channel, 'unreachable'));
    // asyncMap handles one frame at a time, which keeps the order of the messages.
    _subscription = channel.stream
        .asyncMap((frame) => _onFrame(channel, frame))
        .listen(
          (_) {},
          onError: (Object _) => _closedBy(channel, 'unreachable'),
          onDone: () => _closedBy(channel, 'disconnected'),
        );
  }

  Future<void> _onFrame(WebSocketChannel channel, Object? frame) async {
    if (!identical(channel, _channel) || frame is! String) return;
    try {
      final envelope = Envelope.decode(frame);
      if (envelope.from == kServerAddress) {
        await _onServerMessage(channel, envelope);
      } else if (envelope.type.startsWith('pair.')) {
        _pairing.add(envelope);
      } else {
        await _verifier.verify(envelope);
        _messages.add(envelope);
      }
    } on ProtocolException catch (error) {
      if (error.code == 'stale_message') _lastError = 'clock_skew';
      debugPrint('signaling: message refused (${error.code})');
    }
  }

  Future<void> _onServerMessage(WebSocketChannel channel, Envelope envelope) async {
    switch (envelope.type) {
      case SignalType.authChallenge:
        final hello = AuthHello(
          nonce: envelope.reader.string('nonce', max: 64),
          name: deviceName,
          kind: kind,
          publicKey: identity.publicKey,
          appVersion: appVersion,
          macAddresses: macAddresses,
        );
        final signed = await Envelope.signed(
          identity: identity,
          type: hello.type,
          to: kServerAddress,
          payload: hello.toJson(),
        );
        channel.sink.add(signed.encode());
      case SignalType.authOk:
        _handshakeTimer?.cancel();
        _attempt = 0;
        _lastError = null;
        _setStatus(SignalingStatus.online);
      case SignalType.authError:
        final code = envelope.reader.string('code', max: 64);
        _onClosed(code == 'stale_message' ? 'clock_skew' : code);
      case SignalType.presence:
        _presence.add(PresenceUpdate.fromJson(envelope.reader));
      case SignalType.relayError:
        _errors.add(RelayError.fromJson(envelope.reader));
      case SignalType.pairRevoked:
        _revocations.add(PairRevoke.fromJson(envelope.reader).peerId);
      default:
        debugPrint('signaling: unknown type ignored');
    }
  }

  void _closedBy(WebSocketChannel channel, String code) {
    if (identical(channel, _channel)) _onClosed(code);
  }

  void _onClosed(String code) {
    _lastError = code;
    unawaited(_drop());
    _setStatus(SignalingStatus.offline);
    if (!_running) return;
    final seconds = min(_maxBackoff.inSeconds, 1 << min(_attempt, 4));
    _attempt++;
    // Jitter keeps the devices from reconnecting in step after a server restart.
    final delay = Duration(milliseconds: seconds * 1000 - Random().nextInt(500));
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (_running) _open();
    });
  }

  Future<void> _drop() async {
    _handshakeTimer?.cancel();
    final channel = _channel;
    final subscription = _subscription;
    _channel = null;
    _subscription = null;
    // Not awaited: closing a dead socket can take until its timeout.
    unawaited(subscription?.cancel());
    unawaited(channel?.sink.close().catchError((Object _) => null));
  }

  void _setStatus(SignalingStatus status) {
    if (_status == status) return;
    _status = status;
    if (!_statuses.isClosed) _statuses.add(status);
  }
}
