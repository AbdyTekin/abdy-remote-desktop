import 'dart:convert';
import 'dart:math';

import 'identity.dart';
import 'json.dart';
import 'version.dart';

/// How far a sender's clock may be from ours before a message is refused.
const Duration kMaxClockSkew = Duration(seconds: 120);

final Random _random = Random.secure();

/// Random 128-bit identifier, used for envelopes, sessions, macros and logs.
String newId() => encodeBase64Url(List<int>.generate(16, (_) => _random.nextInt(256)));

/// The signaling message of PRD 7.3.
///
/// The signature covers every other field, so the relay can't change the sender, the
/// recipient, the time or the payload (which includes the DTLS fingerprint in the SDP).
class Envelope {
  const Envelope({
    required this.type,
    required this.id,
    required this.from,
    required this.to,
    required this.ts,
    required this.payload,
    this.sig = '',
    this.version = kProtocolVersion,
  });

  static Future<Envelope> signed({
    required DeviceIdentity identity,
    required String type,
    required String to,
    required Map<String, Object?> payload,
    DateTime? now,
  }) async {
    final unsigned = Envelope(
      type: type,
      id: newId(),
      from: identity.deviceId,
      to: to,
      ts: (now ?? DateTime.now()).millisecondsSinceEpoch,
      payload: payload,
    );
    final signature = await identity.sign(unsigned.signingInput());
    return unsigned._withSignature(encodeBase64Url(signature));
  }

  /// Server notices carry no signature: they are trusted as far as the TLS connection
  /// and can never authorize control of a device.
  factory Envelope.fromServer({
    required String type,
    required String to,
    required Map<String, Object?> payload,
  }) => Envelope(
    type: type,
    id: newId(),
    from: kServerAddress,
    to: to,
    ts: DateTime.now().millisecondsSinceEpoch,
    payload: payload,
  );

  factory Envelope.decode(String text, {int maxLength = 256 * 1024}) {
    final json = JsonReader.parse(text, maxLength: maxLength);
    if (json.raw['v'] != kProtocolVersion) throw const ProtocolException('unsupported_version');
    return Envelope(
      type: json.string('type', max: 64),
      id: json.string('id', max: 64),
      from: json.string('from', max: 64),
      to: json.string('to', max: 64),
      ts: json.integer('ts', min: 0),
      payload: json.object('payload').raw,
      sig: json.string('sig', max: 128, allowEmpty: true),
    );
  }

  final int version;
  final String type;
  final String id;
  final String from;
  final String to;

  /// Milliseconds since the epoch, UTC.
  final int ts;
  final Map<String, Object?> payload;
  final String sig;

  JsonReader get reader => JsonReader(payload);

  Map<String, Object?> _unsignedJson() => {
    'v': version,
    'type': type,
    'id': id,
    'from': from,
    'to': to,
    'ts': ts,
    'payload': payload,
  };

  List<int> signingInput() => utf8.encode('ard-envelope-v1\n${canonicalJson(_unsignedJson())}');

  String encode() => jsonEncode({..._unsignedJson(), 'sig': sig});

  Envelope _withSignature(String signature) => Envelope(
    version: version,
    type: type,
    id: id,
    from: from,
    to: to,
    ts: ts,
    payload: payload,
    sig: signature,
  );

  /// Checks the signature against [key] and that [key] really belongs to [from].
  Future<void> verifySignature(DevicePublicKey key) async {
    if (key.deviceId != from) throw const ProtocolException('wrong_key');
    if (!await key.verify(signingInput(), decodeBase64Url(sig))) {
      throw const ProtocolException('bad_signature');
    }
  }
}

/// Remembers recent message IDs so a captured message can't be delivered twice.
class ReplayGuard {
  ReplayGuard({this.window = kMaxClockSkew, this.notBefore, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Duration window;

  /// Messages older than this are refused. A host sets it to its start time, because
  /// the list of seen IDs doesn't survive a restart.
  final DateTime? notBefore;
  final DateTime Function() _clock;
  final Map<String, int> _seen = {};

  void check(String id, int ts) {
    final now = _clock().millisecondsSinceEpoch;
    if ((now - ts).abs() > window.inMilliseconds) throw const ProtocolException('stale_message');
    final earliest = notBefore;
    if (earliest != null && ts < earliest.millisecondsSinceEpoch) {
      throw const ProtocolException('stale_message');
    }
    _seen.removeWhere((_, expiry) => expiry < now);
    if (_seen.containsKey(id)) throw const ProtocolException('replayed_message');
    // The ID must outlive the message's own validity, which may lie in the future.
    _seen[id] = ts + window.inMilliseconds;
  }
}

/// Full receive check: known sender, addressed to us, valid signature, fresh, not replayed.
class EnvelopeVerifier {
  EnvelopeVerifier({required this.selfAddress, required this.keyFor, ReplayGuard? replayGuard})
    : _replay = replayGuard ?? ReplayGuard();

  final String selfAddress;

  /// Returns the pinned key for a device ID, or null when the device isn't trusted.
  final DevicePublicKey? Function(String deviceId) keyFor;
  final ReplayGuard _replay;

  Future<void> verify(Envelope envelope) async {
    if (envelope.to != selfAddress) throw const ProtocolException('wrong_recipient');
    final key = keyFor(envelope.from);
    if (key == null) throw const ProtocolException('unknown_sender');
    await envelope.verifySignature(key);
    _replay.check(envelope.id, envelope.ts);
  }
}
