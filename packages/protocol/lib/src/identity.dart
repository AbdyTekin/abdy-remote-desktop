import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';

import 'base32.dart';
import 'json.dart';

final Ed25519 _ed25519 = Ed25519();

/// Derives the device ID from its public key. A device therefore can't claim an ID
/// without holding the matching private key.
String deviceIdFromPublicKey(List<int> publicKey) =>
    base32Encode(hash.sha256.convert(publicKey).bytes.sublist(0, 15)).toLowerCase();

final RegExp _deviceIdPattern = RegExp(r'^[0-9a-hjkmnp-tv-z]{24}$');

bool isDeviceId(String value) => _deviceIdPattern.hasMatch(value);

/// Public half of a device identity, as exchanged during pairing.
class DevicePublicKey {
  DevicePublicKey(List<int> bytes) : bytes = Uint8List.fromList(bytes) {
    if (bytes.length != 32) throw const ProtocolException('bad_key');
  }

  factory DevicePublicKey.fromBase64(String text) => DevicePublicKey(decodeBase64Url(text));

  final Uint8List bytes;

  late final String deviceId = deviceIdFromPublicKey(bytes);
  late final String base64 = encodeBase64Url(bytes);

  Future<bool> verify(List<int> message, List<int> signature) async {
    if (signature.length != 64) return false;
    return _ed25519.verify(
      message,
      signature: Signature(signature, publicKey: SimplePublicKey(bytes, type: KeyPairType.ed25519)),
    );
  }

  @override
  bool operator ==(Object other) => other is DevicePublicKey && other.base64 == base64;

  @override
  int get hashCode => base64.hashCode;
}

/// A device's own Ed25519 key pair. The [seed] must only be kept in secure storage.
class DeviceIdentity {
  DeviceIdentity._(this._keyPair, this.publicKey, this.seed);

  static Future<DeviceIdentity> generate() async {
    final pair = await _ed25519.newKeyPair();
    return fromSeed(await pair.extractPrivateKeyBytes());
  }

  static Future<DeviceIdentity> fromSeed(List<int> seed) async {
    if (seed.length != 32) throw const ProtocolException('bad_key');
    final pair = await _ed25519.newKeyPairFromSeed(seed);
    final public = await pair.extractPublicKey();
    return DeviceIdentity._(pair, DevicePublicKey(public.bytes), Uint8List.fromList(seed));
  }

  final SimpleKeyPair _keyPair;
  final DevicePublicKey publicKey;
  final Uint8List seed;

  String get deviceId => publicKey.deviceId;

  Future<Uint8List> sign(List<int> message) async =>
      Uint8List.fromList((await _ed25519.sign(message, keyPair: _keyPair)).bytes);
}

String encodeBase64Url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

Uint8List decodeBase64Url(String text) {
  try {
    return base64Url.decode(base64Url.normalize(text));
  } on FormatException {
    throw const ProtocolException('bad_base64');
  }
}
