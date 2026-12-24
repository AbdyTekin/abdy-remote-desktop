import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the phone's private key (PRD 7.4). Nothing else is stored here, and the key is
/// stored nowhere else.
abstract interface class SecretStore {
  Future<String?> readSeed();
  Future<void> writeSeed(String seed);
}

/// Encrypted with a key that never leaves the Android Keystore.
class KeystoreSecretStore implements SecretStore {
  const KeystoreSecretStore();

  static const String _seedKey = 'device_seed';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String?> readSeed() => _storage.read(key: _seedKey);

  @override
  Future<void> writeSeed(String seed) => _storage.write(key: _seedKey, value: seed);
}

/// Loads the phone's identity, or creates it on the first start.
Future<DeviceIdentity> loadIdentity(SecretStore store) async {
  final saved = await store.readSeed();
  if (saved != null) {
    try {
      return await DeviceIdentity.fromSeed(decodeBase64Url(saved));
    } on ProtocolException {
      // Unusable, for example after a restore without the Keystore. A new identity means
      // pairing again, which is what K-05 accepts for a lost phone.
    }
  }
  final identity = await DeviceIdentity.generate();
  await store.writeSeed(encodeBase64Url(identity.seed));
  return identity;
}
