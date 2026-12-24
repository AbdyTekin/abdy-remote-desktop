import 'envelope.dart' show Envelope;
import 'identity.dart';
import 'json.dart';

/// Envelope types. Unknown types are ignored and logged by name only.
abstract final class SignalType {
  // Server to device, unsigned.
  static const authChallenge = 'auth.challenge';
  static const authOk = 'auth.ok';
  static const authError = 'auth.error';
  static const presence = 'presence';
  static const relayError = 'relay.error';
  static const pairRevoked = 'pair.revoked';

  // Device to server.
  static const authHello = 'auth.hello';
  static const pairOpen = 'pair.open';
  static const pairClose = 'pair.close';
  static const pairRevoke = 'pair.revoke';

  // Device to device, relayed unchanged.
  static const pairRequest = 'pair.request';
  static const pairAccept = 'pair.accept';
  static const pairReject = 'pair.reject';
  static const sessionRequest = 'session.request';
  static const sessionOffer = 'session.offer';
  static const sessionAnswer = 'session.answer';
  static const sessionCandidate = 'session.candidate';
  static const sessionRestart = 'session.restart';
  static const sessionReject = 'session.reject';
  static const sessionEnd = 'session.end';
}

/// Anything that can be the payload of an [Envelope].
abstract interface class SignalPayload {
  String get type;
  Map<String, Object?> toJson();
}

enum DeviceKind { host, client }

class AuthHello implements SignalPayload {
  const AuthHello({
    required this.nonce,
    required this.name,
    required this.kind,
    required this.publicKey,
    required this.appVersion,
    this.macAddresses = const [],
  });

  factory AuthHello.fromJson(JsonReader json) => AuthHello(
    nonce: json.string('nonce', max: 64),
    name: json.string('name', max: 64),
    kind: json.enumValue('kind', DeviceKind.values),
    publicKey: DevicePublicKey.fromBase64(json.string('publicKey', max: 64)),
    appVersion: json.string('appVersion', max: 32),
    macAddresses: json.has('mac') ? json.list('mac', _decodeMac, max: 8) : const [],
  );

  final String nonce;
  final String name;
  final DeviceKind kind;
  final DevicePublicKey publicKey;
  final String appVersion;

  /// Wired adapters that can be woken by the server (FR-08). Hosts only.
  final List<String> macAddresses;

  @override
  String get type => SignalType.authHello;

  @override
  Map<String, Object?> toJson() => {
    'nonce': nonce,
    'name': name,
    'kind': kind.name,
    'publicKey': publicKey.base64,
    'appVersion': appVersion,
    if (macAddresses.isNotEmpty) 'mac': macAddresses,
  };
}

final RegExp _macPattern = RegExp(r'^[0-9A-F]{2}(:[0-9A-F]{2}){5}$');

String _decodeMac(Object? value) {
  if (value is! String || !_macPattern.hasMatch(value)) {
    throw const ProtocolException('bad_field', 'mac');
  }
  return value;
}

/// One paired device as the server sees it.
class PeerPresence {
  const PeerPresence({
    required this.deviceId,
    required this.name,
    required this.kind,
    required this.online,
    this.lastSeen,
    this.canWake = false,
  });

  factory PeerPresence.fromJson(JsonReader json) => PeerPresence(
    deviceId: json.string('id', max: 64),
    name: json.string('name', max: 64),
    kind: json.enumValue('kind', DeviceKind.values),
    online: json.boolean('online'),
    lastSeen: json.has('lastSeen')
        ? DateTime.fromMillisecondsSinceEpoch(
            json.integer('lastSeen', min: 0, max: 8640000000000000),
            isUtc: true,
          )
        : null,
    canWake: json.has('canWake') && json.boolean('canWake'),
  );

  final String deviceId;
  final String name;
  final DeviceKind kind;
  final bool online;
  final DateTime? lastSeen;
  final bool canWake;

  Map<String, Object?> toJson() => {
    'id': deviceId,
    'name': name,
    'kind': kind.name,
    'online': online,
    if (lastSeen != null) 'lastSeen': lastSeen!.millisecondsSinceEpoch,
    if (canWake) 'canWake': true,
  };
}

/// State of the paired devices: all of them after login, one of them on a change.
class PresenceUpdate implements SignalPayload {
  const PresenceUpdate(this.peers, {this.full = false});

  factory PresenceUpdate.fromJson(JsonReader json) => PresenceUpdate(
    json.list('peers', (item) => PeerPresence.fromJson(JsonReader.of(item))),
    full: json.boolean('full'),
  );

  final List<PeerPresence> peers;

  /// True when [peers] is the complete list, so missing devices are no longer paired.
  final bool full;

  @override
  String get type => SignalType.presence;

  @override
  Map<String, Object?> toJson() => {
    'peers': [for (final peer in peers) peer.toJson()],
    'full': full,
  };
}

/// Tells the sender that message [ref] could not be delivered.
class RelayError implements SignalPayload {
  const RelayError({required this.ref, required this.code});

  factory RelayError.fromJson(JsonReader json) =>
      RelayError(ref: json.string('ref', max: 64), code: json.string('code', max: 64));

  /// `offline`, `not_paired`, `pair_not_found`, `rate_limited` or `bad_message`.
  final String code;
  final String ref;

  @override
  String get type => SignalType.relayError;

  @override
  Map<String, Object?> toJson() => {'ref': ref, 'code': code};
}

class PairOpen implements SignalPayload {
  const PairOpen({required this.lookup, required this.expiresAt});

  factory PairOpen.fromJson(JsonReader json) => PairOpen(
    lookup: json.string('lookup', max: 32),
    expiresAt: json.integer('expiresAt', min: 0),
  );

  final String lookup;
  final int expiresAt;

  @override
  String get type => SignalType.pairOpen;

  @override
  Map<String, Object?> toJson() => {'lookup': lookup, 'expiresAt': expiresAt};
}

class PairClose implements SignalPayload {
  const PairClose(this.lookup);

  factory PairClose.fromJson(JsonReader json) => PairClose(json.string('lookup', max: 32));

  final String lookup;

  @override
  String get type => SignalType.pairClose;

  @override
  Map<String, Object?> toJson() => {'lookup': lookup};
}

class PairRequest implements SignalPayload {
  const PairRequest({required this.publicKey, required this.name, required this.proof});

  factory PairRequest.fromJson(JsonReader json) => PairRequest(
    publicKey: DevicePublicKey.fromBase64(json.string('publicKey', max: 64)),
    name: json.string('name', max: 64),
    proof: json.string('proof', max: 64),
  );

  final DevicePublicKey publicKey;
  final String name;

  /// HMAC over the key and name, made with the pairing code.
  final String proof;

  @override
  String get type => SignalType.pairRequest;

  @override
  Map<String, Object?> toJson() => {'publicKey': publicKey.base64, 'name': name, 'proof': proof};
}

class PairAccept implements SignalPayload {
  const PairAccept({required this.publicKey, required this.name, required this.proof});

  factory PairAccept.fromJson(JsonReader json) => PairAccept(
    publicKey: DevicePublicKey.fromBase64(json.string('publicKey', max: 64)),
    name: json.string('name', max: 64),
    proof: json.string('proof', max: 64),
  );

  final DevicePublicKey publicKey;
  final String name;
  final String proof;

  @override
  String get type => SignalType.pairAccept;

  @override
  Map<String, Object?> toJson() => {'publicKey': publicKey.base64, 'name': name, 'proof': proof};
}

class PairReject implements SignalPayload {
  const PairReject(this.code);

  factory PairReject.fromJson(JsonReader json) => PairReject(json.string('code', max: 64));

  /// `declined`, `expired` or `bad_proof`.
  final String code;

  @override
  String get type => SignalType.pairReject;

  @override
  Map<String, Object?> toJson() => {'code': code};
}

class PairRevoke implements SignalPayload {
  const PairRevoke(this.peerId);

  factory PairRevoke.fromJson(JsonReader json) => PairRevoke(json.string('peerId', max: 64));

  final String peerId;

  @override
  String get type => SignalType.pairRevoke;

  @override
  Map<String, Object?> toJson() => {'peerId': peerId};
}

/// `screen` streams the desktop. `data` opens only the data channels, for the PC panel
/// and for file sharing without a screen stream (FR-40, FR-51).
enum SessionMode { screen, data }

enum QualityMode { smooth, balanced, sharp }

class SessionRequest implements SignalPayload {
  const SessionRequest({
    required this.sessionId,
    required this.mode,
    this.quality = QualityMode.balanced,
    this.monitorId,
    this.audio = false,
  });

  factory SessionRequest.fromJson(JsonReader json) => SessionRequest(
    sessionId: json.string('sessionId', max: 64),
    mode: json.enumValue('mode', SessionMode.values),
    quality: json.enumValue('quality', QualityMode.values),
    monitorId: json.stringOrNull('monitorId', max: 128),
    audio: json.boolean('audio'),
  );

  final String sessionId;
  final SessionMode mode;
  final QualityMode quality;
  final String? monitorId;
  final bool audio;

  @override
  String get type => SignalType.sessionRequest;

  @override
  Map<String, Object?> toJson() => {
    'sessionId': sessionId,
    'mode': mode.name,
    'quality': quality.name,
    if (monitorId != null) 'monitorId': monitorId,
    'audio': audio,
  };
}

/// Offer (host to client) or answer (client to host).
class SessionDescription implements SignalPayload {
  const SessionDescription.offer({required this.sessionId, required this.sdp}) : isOffer = true;
  const SessionDescription.answer({required this.sessionId, required this.sdp}) : isOffer = false;

  factory SessionDescription.fromJson(JsonReader json, {required bool isOffer}) {
    final sessionId = json.string('sessionId', max: 64);
    final sdp = json.string('sdp', max: 200000);
    return isOffer
        ? SessionDescription.offer(sessionId: sessionId, sdp: sdp)
        : SessionDescription.answer(sessionId: sessionId, sdp: sdp);
  }

  final bool isOffer;
  final String sessionId;
  final String sdp;

  @override
  String get type => isOffer ? SignalType.sessionOffer : SignalType.sessionAnswer;

  @override
  Map<String, Object?> toJson() => {'sessionId': sessionId, 'sdp': sdp};
}

class SessionCandidate implements SignalPayload {
  const SessionCandidate({
    required this.sessionId,
    required this.candidate,
    this.sdpMid,
    this.sdpMLineIndex,
  });

  factory SessionCandidate.fromJson(JsonReader json) => SessionCandidate(
    sessionId: json.string('sessionId', max: 64),
    candidate: json.string('candidate', max: 2048, allowEmpty: true),
    sdpMid: json.stringOrNull('sdpMid', max: 64),
    sdpMLineIndex: json.integerOrNull('sdpMLineIndex', min: 0, max: 64),
  );

  final String sessionId;
  final String candidate;
  final String? sdpMid;
  final int? sdpMLineIndex;

  @override
  String get type => SignalType.sessionCandidate;

  @override
  Map<String, Object?> toJson() => {
    'sessionId': sessionId,
    'candidate': candidate,
    if (sdpMid != null) 'sdpMid': sdpMid,
    if (sdpMLineIndex != null) 'sdpMLineIndex': sdpMLineIndex,
  };
}

/// Asks the host for a new offer with fresh ICE credentials (FR-07).
class SessionRestart implements SignalPayload {
  const SessionRestart(this.sessionId);

  factory SessionRestart.fromJson(JsonReader json) =>
      SessionRestart(json.string('sessionId', max: 64));

  final String sessionId;

  @override
  String get type => SignalType.sessionRestart;

  @override
  Map<String, Object?> toJson() => {'sessionId': sessionId};
}

enum SessionRejectReason { busy, captureFailed, internalError }

class SessionReject implements SignalPayload {
  const SessionReject({required this.sessionId, required this.reason});

  factory SessionReject.fromJson(JsonReader json) => SessionReject(
    sessionId: json.string('sessionId', max: 64),
    reason: json.enumValue('reason', SessionRejectReason.values),
  );

  final String sessionId;
  final SessionRejectReason reason;

  @override
  String get type => SignalType.sessionReject;

  @override
  Map<String, Object?> toJson() => {'sessionId': sessionId, 'reason': reason.name};
}

enum SessionEndReason { clientLeft, hostEnded, replaced, revoked, connectionLost, shuttingDown }

class SessionEnd implements SignalPayload {
  const SessionEnd({required this.sessionId, required this.reason});

  factory SessionEnd.fromJson(JsonReader json) => SessionEnd(
    sessionId: json.string('sessionId', max: 64),
    reason: json.enumValue('reason', SessionEndReason.values),
  );

  final String sessionId;
  final SessionEndReason reason;

  @override
  String get type => SignalType.sessionEnd;

  @override
  Map<String, Object?> toJson() => {'sessionId': sessionId, 'reason': reason.name};
}
