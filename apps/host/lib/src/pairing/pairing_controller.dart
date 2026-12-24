import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

import '../core/app_log.dart';
import '../core/host_config.dart';
import '../core/server_link.dart';

enum PairingFailure { offline, expired, badProof, phoneLeft }

@immutable
sealed class PairingState {
  const PairingState();
}

class PairingIdle extends PairingState {
  const PairingIdle();
}

/// The code is on the screen and can still be used once.
class PairingWaiting extends PairingState {
  const PairingWaiting({required this.code, required this.link, required this.expiresAt});

  final PairingCode code;
  final PairingLink link;
  final DateTime expiresAt;
}

/// A phone proved that it knows the code. Nothing is stored until the owner agrees.
class PairingApproval extends PairingState {
  const PairingApproval({
    required this.name,
    required this.fingerprint,
    required this.expiresAt,
    required this.alreadyPaired,
  });

  final String name;
  final String fingerprint;
  final DateTime expiresAt;
  final bool alreadyPaired;
}

class PairingDone extends PairingState {
  const PairingDone(this.name);

  final String name;
}

class PairingFailed extends PairingState {
  const PairingFailed(this.failure);

  final PairingFailure failure;
}

/// Short form of a device ID that two people can compare by eye: `3k7f-9x2m-p4qd`.
String deviceFingerprint(DevicePublicKey key) {
  final id = key.deviceId;
  return '${id.substring(0, 4)}-${id.substring(4, 8)}-${id.substring(8, 12)}'.toUpperCase();
}

final RegExp _invisible = RegExp(r'[\x00-\x1f\x7f-\x9f\u200b-\u200f\u2028-\u202e\u2060-\u2069]');

/// The name a phone gives itself, made safe for the approval question: without characters
/// that could hide or reorder the text around it.
String readableDeviceName(String name, DevicePublicKey key) {
  final cleaned = name.replaceAll(_invisible, ' ').replaceAll(RegExp(' +'), ' ').trim();
  return cleaned.isEmpty ? deviceFingerprint(key) : cleaned;
}

/// Host side of pairing (FR-01): one code at a time, valid for 120 seconds, usable once,
/// and always confirmed by the person at the PC.
class PairingController extends ValueNotifier<PairingState> {
  PairingController({
    required DeviceIdentity identity,
    required SendSignal send,
    required HostConfig Function() config,
    required void Function(PairedDevice device) onPaired,
    required void Function(String deviceId) onPairingUndone,
    required AppLog log,
    DateTime Function()? clock,
  }) : _identity = identity,
       _send = send,
       _config = config,
       _onPaired = onPaired,
       _onPairingUndone = onPairingUndone,
       _log = log,
       _clock = clock ?? DateTime.now,
       super(const PairingIdle());

  /// How long the owner may take to answer. The server forgets the request after that.
  static const Duration approvalTime = Duration(seconds: 90);

  final DeviceIdentity _identity;
  final SendSignal _send;
  final HostConfig Function() _config;
  final void Function(PairedDevice device) _onPaired;
  final void Function(String deviceId) _onPairingUndone;
  final AppLog _log;
  final DateTime Function() _clock;

  Timer? _timer;
  bool _opening = false;
  PairingCode? _code;

  /// The request the owner is looking at, with the code that vouches for it.
  ({PairRequest request, PairingCode code})? _pending;
  ({String messageId, String deviceId, bool renewed})? _sentAccept;

  /// Shows a new code. There is never more than one.
  Future<void> start() async {
    // Pressing the button twice, here and in the tray, must not end an open request.
    if (_opening || value is PairingWaiting || value is PairingApproval) return;
    _reset();
    final server = _config().server;
    if (server == null) return;
    final code = PairingCode.generate();
    final expiresAt = _clock().add(kPairingLifetime);
    _opening = true;
    try {
      await _send(
        kServerAddress,
        PairOpen(lookup: code.lookup, expiresAt: expiresAt.millisecondsSinceEpoch),
      );
    } on ProtocolException {
      value = const PairingFailed(PairingFailure.offline);
      return;
    } finally {
      _opening = false;
    }
    _code = code;
    value = PairingWaiting(
      code: code,
      link: PairingLink(server: server, code: code, hostKey: _identity.publicKey),
      expiresAt: expiresAt,
    );
    _timer = Timer(kPairingLifetime, () => unawaited(_expire()));
  }

  /// Closes the pairing view. A phone that is waiting for an answer gets a refusal.
  Future<void> cancel() async {
    final request = _pending?.request;
    final code = _code;
    _reset();
    value = const PairingIdle();
    if (request != null) await _reply(request.publicKey.deviceId, const PairReject('declined'));
    if (code != null) await _reply(kServerAddress, PairClose(code.lookup));
  }

  /// Handles an unverified `pair.*` message from the relay.
  Future<void> handle(Envelope envelope) async {
    if (envelope.type != SignalType.pairRequest || !isDeviceId(envelope.from)) return;
    final code = _code;
    final state = value;
    if (code == null || state is! PairingWaiting || !_clock().isBefore(state.expiresAt)) {
      // Covers a used code, an expired one and one from an earlier attempt.
      await _reply(envelope.from, const PairReject('expired'));
      return;
    }
    // Single use: the code is taken away before anything is checked, so that a second
    // request can't slip in while the signature of the first one is verified.
    _code = null;
    final PairRequest request;
    try {
      request = await verifyPairRequest(envelope, code);
    } on ProtocolException catch (error) {
      _log.add('pairing', 'refused_${error.code}');
      _reset();
      value = const PairingFailed(PairingFailure.badProof);
      await _reply(envelope.from, const PairReject('bad_proof'));
      await _reply(kServerAddress, PairClose(code.lookup));
      return;
    }
    if (!identical(value, state)) {
      // Closed while the signature was being checked.
      await _reply(envelope.from, const PairReject('declined'));
      return;
    }
    _timer?.cancel();
    _pending = (request: request, code: code);
    value = PairingApproval(
      name: readableDeviceName(request.name, request.publicKey),
      fingerprint: deviceFingerprint(request.publicKey),
      expiresAt: _clock().add(approvalTime),
      alreadyPaired: _config().device(request.publicKey.deviceId) != null,
    );
    _timer = Timer(approvalTime, () => unawaited(_expire()));
  }

  /// The owner agreed. The only path that stores a new device.
  Future<void> approve() async {
    final state = value;
    final pending = _pending;
    if (state is! PairingApproval || pending == null) return;
    if (!_clock().isBefore(state.expiresAt)) return _expire();
    _reset();
    final (:request, :code) = pending;
    final HostConfig(deviceName: hostName, :server) = _config();
    final deviceId = request.publicKey.deviceId;
    try {
      final sent = await _send(
        deviceId,
        PairAccept(
          publicKey: _identity.publicKey,
          name: hostName,
          proof: code.acceptProof(
            host: _identity.publicKey,
            client: request.publicKey,
            hostName: hostName,
          ),
        ),
      );
      _sentAccept = (messageId: sent.id, deviceId: deviceId, renewed: state.alreadyPaired);
    } on ProtocolException {
      value = const PairingFailed(PairingFailure.offline);
      return;
    }
    _onPaired(
      PairedDevice(
        publicKey: request.publicKey,
        name: state.name,
        pairedAt: _clock(),
        server: server?.toString(),
      ),
    );
    _log.add('pairing', 'paired');
    value = PairingDone(state.name);
  }

  Future<void> decline() async {
    final request = _pending?.request;
    if (value is! PairingApproval || request == null) return;
    _reset();
    value = const PairingIdle();
    _log.add('pairing', 'declined');
    await _reply(request.publicKey.deviceId, const PairReject('declined'));
  }

  /// The relay couldn't deliver a message. When it was the acceptance, the phone doesn't
  /// know this PC, so the stored device would be useless.
  void handleRelayError(RelayError error) {
    final sent = _sentAccept;
    if (sent == null || error.ref != sent.messageId) return;
    _sentAccept = null;
    // A renewal that failed leaves the earlier pairing as it was.
    if (!sent.renewed) _onPairingUndone(sent.deviceId);
    _log.add('pairing', 'undone_${error.code}');
    value = const PairingFailed(PairingFailure.phoneLeft);
  }

  Future<void> _expire() async {
    final request = _pending?.request;
    final code = _code;
    _reset();
    _log.add('pairing', 'expired');
    value = const PairingFailed(PairingFailure.expired);
    if (request != null) await _reply(request.publicKey.deviceId, const PairReject('expired'));
    if (code != null) await _reply(kServerAddress, PairClose(code.lookup));
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    _code = null;
    _pending = null;
  }

  /// Answers are a courtesy to the phone; pairing is refused with or without them.
  Future<void> _reply(String to, SignalPayload payload) async {
    try {
      await _send(to, payload);
    } on ProtocolException {
      _log.add('pairing', 'reply_not_sent');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
