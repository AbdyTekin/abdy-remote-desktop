import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'base32.dart';
import 'envelope.dart';
import 'identity.dart';
import 'json.dart';
import 'signaling.dart';
import 'version.dart';

const Duration kPairingLifetime = Duration(seconds: 120);

/// One-time pairing secret, shown as QR and as text on the host.
///
/// 12 base32 characters are 60 random bits. The relay only sees [lookup] and HMACs made
/// with the code, which can't be brute-forced within [kPairingLifetime], so it can't
/// swap in its own keys even when the code is typed by hand.
class PairingCode {
  PairingCode._(this.value);

  factory PairingCode.generate([Random? random]) {
    final source = random ?? Random.secure();
    return PairingCode._(List.generate(length, (_) => kBase32Alphabet[source.nextInt(32)]).join());
  }

  factory PairingCode.parse(String input) {
    final value = normalizeBase32(input);
    if (value.length != length) throw const ProtocolException('bad_code');
    return PairingCode._(value);
  }

  static const int length = 12;

  final String value;

  late final List<int> _key = sha256.convert(utf8.encode('ard-pair-v1:$value')).bytes;

  /// Name under which the host waits on the relay.
  late final String lookup = _mac('lookup').substring(0, 22);

  String get address => '$kPairAddressPrefix$lookup';

  /// Grouped for reading aloud: `ABCD-EFGH-JKMN`.
  String get display => '${value.substring(0, 4)}-${value.substring(4, 8)}-${value.substring(8)}';

  String requestProof({required DevicePublicKey client, required String clientName}) =>
      _mac('request\n${client.base64}\n$clientName');

  String acceptProof({
    required DevicePublicKey host,
    required DevicePublicKey client,
    required String hostName,
  }) => _mac('accept\n${host.base64}\n${client.base64}\n$hostName');

  String _mac(String message) =>
      encodeBase64Url(Hmac(sha256, _key).convert(utf8.encode(message)).bytes);

  @override
  String toString() => 'PairingCode(hidden)';
}

/// Host side: checks a pairing request that arrived for [code].
///
/// The proof ties the phone's key to the code on the host's screen, and the envelope
/// signature shows that the sender holds that key. Expiry and single use are up to the
/// caller, which owns the code.
Future<PairRequest> verifyPairRequest(Envelope envelope, PairingCode code) async {
  if (envelope.type != SignalType.pairRequest) throw const ProtocolException('unknown_type');
  if (envelope.to != code.address) throw const ProtocolException('wrong_recipient');
  final request = PairRequest.fromJson(envelope.reader);
  await envelope.verifySignature(request.publicKey);
  final expected = code.requestProof(client: request.publicKey, clientName: request.name);
  if (!constantTimeEquals(expected, request.proof)) throw const ProtocolException('bad_proof');
  return request;
}

/// Client side: checks the host's answer. [hostKey] is the key from the QR code, or null
/// when the code was typed and the proof alone has to vouch for the host.
Future<PairAccept> verifyPairAccept(
  Envelope envelope, {
  required PairingCode code,
  required DevicePublicKey client,
  DevicePublicKey? hostKey,
}) async {
  if (envelope.type != SignalType.pairAccept) throw const ProtocolException('unknown_type');
  if (envelope.to != client.deviceId) throw const ProtocolException('wrong_recipient');
  final accept = PairAccept.fromJson(envelope.reader);
  if (hostKey != null && hostKey != accept.publicKey) throw const ProtocolException('wrong_key');
  await envelope.verifySignature(accept.publicKey);
  final expected = code.acceptProof(host: accept.publicKey, client: client, hostName: accept.name);
  if (!constantTimeEquals(expected, accept.proof)) throw const ProtocolException('bad_proof');
  return accept;
}

/// Compares two proofs without leaking the position of the first difference.
bool constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return difference == 0;
}

/// Content of the QR code: `ard://pair?v=1&s=<server>&c=<code>&k=<host key>`.
class PairingLink {
  const PairingLink({required this.server, required this.code, required this.hostKey});

  factory PairingLink.parse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null || uri.scheme != 'ard' || uri.host != 'pair') {
      throw const ProtocolException('bad_link');
    }
    final query = uri.queryParameters;
    if (query['v'] != '$kProtocolVersion') throw const ProtocolException('unsupported_version');
    return PairingLink(
      server: parseServerUrl(query['s'] ?? ''),
      code: PairingCode.parse(query['c'] ?? ''),
      hostKey: DevicePublicKey.fromBase64(query['k'] ?? ''),
    );
  }

  final Uri server;
  final PairingCode code;
  final DevicePublicKey hostKey;

  String encode() => Uri(
    scheme: 'ard',
    host: 'pair',
    queryParameters: {
      'v': '$kProtocolVersion',
      's': server.toString(),
      'c': code.value,
      'k': hostKey.base64,
    },
  ).toString();
}

/// Accepts `https://host`, `http://host:port` or a bare host name (treated as https).
Uri parseServerUrl(String input) {
  var text = input.trim();
  if (text.isEmpty) throw const ProtocolException('bad_server');
  if (!text.contains('://')) text = 'https://$text';
  final uri = Uri.tryParse(text);
  if (uri == null ||
      !(uri.isScheme('https') || uri.isScheme('http')) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw const ProtocolException('bad_server');
  }
  return Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null);
}
