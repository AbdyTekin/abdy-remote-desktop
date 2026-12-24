import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';

import 'server_directory.dart';
import 'signaling_port.dart';

enum PairingProblem {
  badLink,
  badCode,
  badServer,

  /// Plain http to a public address (PRD section 8).
  insecureServer,
  unreachable,
  clockSkew,
  notFound,
  expired,
  declined,

  /// Somebody answered who doesn't know the code or isn't the PC in the QR code.
  notTrusted,
  rateLimited,
  serverError,
}

class PairingException implements Exception {
  const PairingException(this.problem);

  final PairingProblem problem;

  @override
  String toString() => 'PairingException(${problem.name})';
}

/// What is needed to ask a PC for a pairing, from the QR code or typed in.
class PairingTicket {
  const PairingTicket({required this.server, required this.code, this.hostKey});

  factory PairingTicket.fromQr(String text) {
    final PairingLink link;
    try {
      link = PairingLink.parse(text);
    } on ProtocolException {
      throw const PairingException(PairingProblem.badLink);
    }
    return PairingTicket(server: _checked(link.server), code: link.code, hostKey: link.hostKey);
  }

  factory PairingTicket.typed({required String server, required String code}) {
    final Uri url;
    try {
      url = parseServerUrl(server);
    } on ProtocolException {
      throw const PairingException(PairingProblem.badServer);
    }
    final PairingCode parsed;
    try {
      parsed = PairingCode.parse(code);
    } on ProtocolException {
      throw const PairingException(PairingProblem.badCode);
    }
    return PairingTicket(server: _checked(url), code: parsed);
  }

  static Uri _checked(Uri server) => isServerUrlAllowed(server)
      ? server
      : throw const PairingException(PairingProblem.insecureServer);

  final Uri server;
  final PairingCode code;

  /// Known only from the QR code; then nobody else can answer in the PC's name.
  final DevicePublicKey? hostKey;
}

/// Short form of a device's ID that the PC shows when it asks its owner. Comparing it by eye
/// proves that the request on the PC comes from this phone.
String deviceFingerprint(String deviceId) =>
    [for (var i = 0; i < 12; i += 4) deviceId.substring(i, i + 4)].join('-').toUpperCase();

enum PairingStep { reachingServer, waitingForApproval }

class PairedHost {
  const PairedHost({required this.id, required this.name});

  final String id;
  final String name;
}

/// Phone side of pairing (FR-01).
class PairingService {
  const PairingService({
    required ServerDirectory directory,
    this.serverTimeout = const Duration(seconds: 12),
    this.approvalTimeout = const Duration(seconds: 100),
  }) : _directory = directory;

  final ServerDirectory _directory;
  final Duration serverTimeout;

  /// The PC gives its owner 90 seconds to answer.
  final Duration approvalTimeout;

  Future<PairedHost> pair(
    PairingTicket ticket, {
    required void Function(PairingStep step) onStep,
    Future<void>? cancelled,
  }) async {
    final signaling = _directory.beginPairing(ticket.server);
    try {
      onStep(PairingStep.reachingServer);
      await _waitForServer(signaling);
      final accept = await _request(ticket, signaling, onStep, cancelled);
      await _directory.addPaired(key: accept.publicKey, server: ticket.server, name: accept.name);
      return PairedHost(id: accept.publicKey.deviceId, name: accept.name);
    } finally {
      _directory.endPairing(ticket.server);
    }
  }

  Future<void> _waitForServer(SignalingPort signaling) async {
    if (signaling.status == SignalingStatus.online) return;
    signaling.retryNow();
    try {
      await signaling.statuses
          .firstWhere((status) => status == SignalingStatus.online)
          .timeout(serverTimeout);
    } on Object {
      throw PairingException(
        signaling.lastError == 'clock_skew' ? PairingProblem.clockSkew : PairingProblem.unreachable,
      );
    }
  }

  Future<PairAccept> _request(
    PairingTicket ticket,
    SignalingPort signaling,
    void Function(PairingStep step) onStep,
    Future<void>? cancelled,
  ) async {
    final identity = _directory.identity;
    final answer = Completer<PairAccept>();
    void fail(PairingProblem problem) {
      if (!answer.isCompleted) answer.completeError(PairingException(problem));
    }

    String? requestId;
    final early = <RelayError>[];
    void onRelayError(RelayError error) {
      if (requestId == null) {
        early.add(error);
      } else if (error.ref == requestId) {
        fail(_problemForRelay(error.code));
      }
    }

    final subscriptions = <StreamSubscription<Object?>>[
      // Before sending: the answer may be faster than the next line.
      signaling.relayErrors.listen(onRelayError),
      signaling.pairing.listen((envelope) => unawaited(_onAnswer(envelope, ticket, answer))),
      signaling.statuses.listen((status) {
        if (status == SignalingStatus.offline) fail(PairingProblem.unreachable);
      }),
    ];
    unawaited(cancelled?.then((_) => fail(PairingProblem.declined)));
    try {
      final request = await signaling.send(
        ticket.code.address,
        PairRequest(
          publicKey: identity.publicKey,
          name: _directory.deviceName,
          proof: ticket.code.requestProof(
            client: identity.publicKey,
            clientName: _directory.deviceName,
          ),
        ),
      );
      requestId = request.id;
      early.forEach(onRelayError);
      onStep(PairingStep.waitingForApproval);
      return await answer.future.timeout(approvalTimeout);
    } on TimeoutException {
      throw const PairingException(PairingProblem.expired);
    } on ProtocolException {
      throw const PairingException(PairingProblem.unreachable);
    } finally {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    }
  }

  Future<void> _onAnswer(
    Envelope envelope,
    PairingTicket ticket,
    Completer<PairAccept> answer,
  ) async {
    if (envelope.to != _directory.identity.deviceId || answer.isCompleted) return;
    try {
      switch (envelope.type) {
        case SignalType.pairAccept:
          final accept = await verifyPairAccept(
            envelope,
            code: ticket.code,
            client: _directory.identity.publicKey,
            hostKey: ticket.hostKey,
          );
          if (!answer.isCompleted) answer.complete(accept);
        case SignalType.pairReject:
          // A refusal can't be verified. The worst a forged one can do is a second try.
          final code = PairReject.fromJson(envelope.reader).code;
          if (answer.isCompleted) return;
          answer.completeError(PairingException(_problemForReject(code)));
      }
    } on ProtocolException {
      if (!answer.isCompleted) {
        answer.completeError(const PairingException(PairingProblem.notTrusted));
      }
    }
  }

  static PairingProblem _problemForReject(String code) => switch (code) {
    'declined' => PairingProblem.declined,
    'expired' => PairingProblem.expired,
    'bad_proof' => PairingProblem.badCode,
    _ => PairingProblem.serverError,
  };

  static PairingProblem _problemForRelay(String code) => switch (code) {
    'pair_not_found' => PairingProblem.notFound,
    'offline' => PairingProblem.notFound,
    'rate_limited' => PairingProblem.rateLimited,
    _ => PairingProblem.serverError,
  };
}
