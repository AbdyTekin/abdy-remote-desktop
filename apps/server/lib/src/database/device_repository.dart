import 'package:ard_protocol/ard_protocol.dart';

/// A device as it introduced itself in `auth.hello`.
class DeviceRecord {
  const DeviceRecord({
    required this.publicKey,
    required this.kind,
    required this.name,
    required this.appVersion,
    this.macAddresses = const [],
  });

  final DevicePublicKey publicKey;
  final DeviceKind kind;
  final String name;
  final String appVersion;
  final List<String> macAddresses;

  String get deviceId => publicKey.deviceId;
}

/// The other end of a pairing.
class PeerRecord {
  const PeerRecord({
    required this.deviceId,
    required this.kind,
    required this.name,
    required this.hasMacAddress,
    this.lastSeen,
  });

  final String deviceId;
  final DeviceKind kind;
  final String name;
  final bool hasMacAddress;
  final DateTime? lastSeen;
}

/// Devices, pairings and presence.
abstract interface class DeviceRepository {
  /// Creates or updates a device and marks it online. Returns false, and changes nothing,
  /// when the ID is already registered as the other [DeviceKind].
  Future<bool> register(DeviceRecord device, DateTime now);

  Future<DevicePublicKey?> publicKeyOf(String deviceId);
  Future<List<PeerRecord>> peersOf(String deviceId);
  Future<bool> arePaired(String a, String b);

  /// Returns false when the two were already paired.
  Future<bool> addPairing({required String hostId, required String clientId});

  /// The order of the devices doesn't matter. Returns false when there was no pairing.
  Future<bool> removePairing(String a, String b);

  Future<List<String>> macAddressesOf(String hostId);

  Future<void> touch(Iterable<String> onlineDeviceIds, DateTime now);
  Future<void> markOffline(Iterable<String> deviceIds, DateTime now);

  /// Called at startup: nobody is connected yet, whatever a crashed server left behind.
  Future<void> markAllOffline();
}
