import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_log.dart';

/// Place for the private key. On Windows the value is encrypted with a key that lives in
/// the Credential Manager of the signed-in user.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecureSecretStore implements SecretStore {
  const SecureSecretStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
}

/// Loads this PC's identity, or creates it on the first start.
///
/// [isNew] tells the caller that phones paired with an earlier identity can't verify this
/// PC any more.
Future<({DeviceIdentity identity, bool isNew})> loadIdentity(
  SecretStore store, {
  required String profile,
  required AppLog log,
}) async {
  final key = profile.isEmpty ? 'ard_host_seed' : 'ard_host_seed_$profile';
  try {
    final seed = await store.read(key);
    if (seed != null) {
      return (identity: await DeviceIdentity.fromSeed(decodeBase64Url(seed)), isNew: false);
    }
  } on ProtocolException {
    log.add('identity', 'damaged');
  } on PlatformException {
    log.add('identity', 'unreadable');
  }
  final identity = await DeviceIdentity.generate();
  try {
    await store.write(key, encodeBase64Url(identity.seed));
  } on PlatformException {
    log.add('identity', 'write_failed');
  }
  return (identity: identity, isNew: true);
}
