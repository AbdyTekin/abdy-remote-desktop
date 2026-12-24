import 'dart:async';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';

import '../database/device_repository.dart';
import '../hub/device_session.dart';
import '../hub/hub.dart';
import '../input_rules.dart';
import '../limits.dart';
import '../logger.dart';
import '../rate_limit.dart';
import 'client_address.dart';
import 'socket_link.dart';

/// Serves `/ws`: authenticates a device, then checks each frame before the [Hub] sees it.
class SocketHandler {
  SocketHandler({
    required this.hub,
    required this.logger,
    required this.trustProxy,
    this.limits = const ServerLimits(),
  });

  /// Codes a client knows from [RelayError]. Anything else is reported as `bad_message`.
  static const _relayCodes = {
    'offline',
    'not_paired',
    'pair_not_found',
    'rate_limited',
    'unavailable',
  };

  /// Before the login the device has no ID yet, and clients refuse an empty recipient.
  static const _unknownRecipient = 'device';

  final Hub hub;
  final Logger logger;
  final bool trustProxy;
  final ServerLimits limits;

  /// Shared by all connections, so reconnecting doesn't make an old message new again.
  final ReplayGuard _replayGuard = ReplayGuard();
  final Map<String, int> _unauthenticated = {};
  int _connections = 0;

  Future<void> handle(HttpRequest request) async {
    final address = clientAddress(
      remote: request.connectionInfo?.remoteAddress,
      forwardedFor: request.headers.value('x-forwarded-for'),
      trustProxy: trustProxy,
    );
    final refusal = _refusalStatus(request, address);
    if (refusal != null) {
      request.response.statusCode = refusal;
      await request.response.close();
      return;
    }
    // Counted before the first await, so parallel upgrades can't slip past the caps.
    _connections++;
    _countUnauthenticated(address, 1);
    var waiting = true;
    void settle() {
      if (waiting) _countUnauthenticated(address, -1);
      waiting = false;
    }

    try {
      final socket = await WebSocketTransformer.upgrade(
        request,
        // A small compressed frame could expand to any size.
        compression: CompressionOptions.compressionOff,
        maxPayloadLength: limits.maxFrameBytes,
      );
      socket.pingInterval = limits.pingInterval;
      await _serve(socket, address, onAuthenticated: settle);
    } on Object catch (error, stackTrace) {
      logger.failure('socket_failed', error, stackTrace);
    } finally {
      settle();
      _connections--;
    }
  }

  int? _refusalStatus(HttpRequest request, String address) {
    if (!WebSocketTransformer.isUpgradeRequest(request)) return HttpStatus.upgradeRequired;
    final waiting = _unauthenticated.values.fold(0, (sum, count) => sum + count);
    if (_connections >= limits.maxConnections ||
        waiting >= limits.maxUnauthenticated ||
        (_unauthenticated[address] ?? 0) >= limits.maxUnauthenticatedPerAddress) {
      logger.warning('connection_refused', {'waiting': waiting, 'open': _connections});
      return HttpStatus.serviceUnavailable;
    }
    return null;
  }

  void _countUnauthenticated(String address, int change) {
    final count = (_unauthenticated[address] ?? 0) + change;
    if (count > 0) {
      _unauthenticated[address] = count;
    } else {
      _unauthenticated.remove(address);
    }
  }

  Future<void> _serve(
    WebSocket socket,
    String address, {
    required void Function() onAuthenticated,
  }) async {
    final link = SocketLink(socket);
    final nonce = newId();
    link.send(
      Envelope.fromServer(
        type: SignalType.authChallenge,
        to: _unknownRecipient,
        payload: {'nonce': nonce},
      ).encode(),
    );
    final helloTimer = Timer(limits.helloTimeout, () => _refuseLogin(link, 'auth_timeout'));
    _FrameGate? gate;
    DeviceSession? session;
    final inbox = _Inbox(
      socket,
      maxFrames: limits.maxQueuedFrames,
      maxBytes: limits.maxQueuedBytes,
      onOverflow: () {
        logger.warning('connection_flooded');
        link.close(WebSocketStatus.policyViolation, 'rate_limited');
      },
    );
    try {
      // One frame at a time, to keep the order.
      await for (final frame in inbox.frames) {
        if (!link.isOpen) break;
        if (session == null) {
          helloTimer.cancel();
          session = await _login(frame, nonce, link, address);
          if (session == null) break;
          onAuthenticated();
          gate = _FrameGate(limits);
        } else if (!await _receive(session, frame, gate!)) {
          break;
        }
      }
    } on WebSocketException {
      // Broken framing or an oversized frame. dart:io has already closed the socket.
    } finally {
      helloTimer.cancel();
      inbox.close();
      link.close(WebSocketStatus.normalClosure, '');
      if (session != null) await _disconnect(session);
    }
  }

  Future<void> _disconnect(DeviceSession session) async {
    try {
      await hub.disconnect(session);
    } on Exception catch (error) {
      logger.failure('offline_not_saved', error);
    }
  }

  Future<DeviceSession?> _login(
    Object? frame,
    String nonce,
    DeviceLink link,
    String address,
  ) async {
    try {
      final hello = await _verifyHello(frame, nonce);
      final login = hub.connect(
        DeviceRecord(
          publicKey: hello.publicKey,
          kind: hello.kind,
          name: hello.name,
          appVersion: hello.appVersion,
          macAddresses: hello.kind == DeviceKind.host ? hello.macAddresses : const [],
        ),
        link,
        address: address,
      );
      // After a timeout the link is closed, and the hub drops a login without a link.
      return await login.timeout(limits.loginTimeout);
    } on ProtocolException catch (error) {
      _refuseLogin(link, error.code);
    } on StackOverflowError {
      _refuseLogin(link, 'bad_json');
    } on Exception catch (error, stackTrace) {
      logger.failure('login_failed', error, stackTrace);
      _refuseLogin(link, 'unavailable');
    }
    return null;
  }

  Future<AuthHello> _verifyHello(Object? frame, String nonce) async {
    if (frame is! String) throw const ProtocolException('bad_message');
    final envelope = Envelope.decode(frame, maxLength: limits.maxFrameBytes);
    if (envelope.type != SignalType.authHello) throw const ProtocolException('unauthenticated');
    if (envelope.to != kServerAddress) throw const ProtocolException('wrong_recipient');
    final hello = AuthHello.fromJson(envelope.reader);
    // The ID is derived from the key, so a valid signature with that key proves the ID.
    await envelope.verifySignature(hello.publicKey);
    if (!constantTimeEquals(hello.nonce, nonce)) throw const ProtocolException('bad_nonce');
    _checkFresh(envelope);
    requireNoControlCharacters(hello.name, 'name');
    requireNoControlCharacters(hello.appVersion, 'appVersion');
    return hello;
  }

  /// Returns false when the connection has to end.
  Future<bool> _receive(DeviceSession session, Object? frame, _FrameGate gate) async {
    Envelope? envelope;
    String refusal;
    try {
      if (frame is! String) throw const ProtocolException('bad_message');
      final withinRate = gate.messages.tryTake();
      envelope = Envelope.decode(frame, maxLength: limits.maxFrameBytes);
      // Before the signature check, which is the expensive part.
      if (!withinRate) throw const ProtocolException('rate_limited');
      if (envelope.from != session.deviceId) throw const ProtocolException('wrong_sender');
      await envelope.verifySignature(session.device.publicKey);
      _checkFresh(envelope);
      await hub.handle(session, envelope, frame);
      return true;
    } on ProtocolException catch (error) {
      refusal = error.code;
    } on StackOverflowError {
      // Extremely deep nesting, which only a hostile sender produces.
      refusal = 'bad_json';
    } on Exception catch (error, stackTrace) {
      logger.failure('message_failed', error, stackTrace);
      refusal = 'unavailable';
    }
    logger.debug('message_refused', {'device': shortId(session.deviceId), 'code': refusal});
    session.sendNotice(
      RelayError(
        ref: envelope?.id ?? 'unknown',
        code: _relayCodes.contains(refusal) ? refusal : 'bad_message',
      ),
    );
    // Talking to an offline peer is normal use and doesn't count against the sender.
    if (refusal == 'offline' || refusal == 'unavailable' || gate.violations.tryTake()) return true;
    logger.warning('connection_abused', {'device': shortId(session.deviceId)});
    session.link.close(WebSocketStatus.policyViolation, 'rate_limited');
    return false;
  }

  void _checkFresh(Envelope envelope) =>
      _replayGuard.check('${envelope.from}/${envelope.id}', envelope.ts);

  void _refuseLogin(DeviceLink link, String code) {
    if (!link.isOpen) return;
    logger.info('login_refused', {'code': code});
    link
      ..send(
        Envelope.fromServer(
          type: SignalType.authError,
          to: _unknownRecipient,
          payload: {'code': code},
        ).encode(),
      )
      ..close(WebSocketStatus.policyViolation, 'auth_failed');
  }
}

/// Reads a socket without ever pausing it.
///
/// A paused socket doesn't see the answers to its own pings either. While the database is
/// slow, waiting with the reading would therefore cut healthy connections.
class _Inbox {
  _Inbox(
    WebSocket socket, {
    required this.maxFrames,
    required this.maxBytes,
    required void Function() onOverflow,
  }) {
    _subscription = socket.listen(
      (Object? frame) {
        final size = _sizeOf(frame);
        if (_overflowed) return;
        if (_count >= maxFrames || (_count > 0 && _bytes + size > maxBytes)) {
          _overflowed = true;
          onOverflow();
          return;
        }
        _count++;
        _bytes += size;
        _controller.add(frame);
      },
      onError: _controller.addError,
      onDone: _controller.close,
    );
  }

  final int maxFrames;
  final int maxBytes;
  final StreamController<Object?> _controller = StreamController();
  late final StreamSubscription<Object?> _subscription;
  int _count = 0;
  int _bytes = 0;
  bool _overflowed = false;

  Stream<Object?> get frames => _controller.stream.map((frame) {
    _count--;
    _bytes -= _sizeOf(frame);
    return frame;
  });

  void close() {
    unawaited(_subscription.cancel());
    unawaited(_controller.close());
  }

  static int _sizeOf(Object? frame) => switch (frame) {
    final String text => text.length,
    final List<int> bytes => bytes.length,
    _ => 0,
  };
}

/// Limits of one connection.
class _FrameGate {
  _FrameGate(ServerLimits limits)
    : messages = TokenBucket(
        capacity: limits.messageBurst,
        refillPerSecond: limits.messagesPerSecond,
      ),
      violations = TokenBucket(
        capacity: limits.violationBurst,
        refillPerSecond: limits.violationsPerSecond,
      );

  final TokenBucket messages;
  final TokenBucket violations;
}
