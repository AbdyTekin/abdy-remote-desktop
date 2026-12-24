import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';

class FakeClock {
  DateTime now = DateTime.utc(2026, 12, 1, 12);

  DateTime call() => now;
  void advance(Duration by) => now = now.add(by);
}

class FakeLink implements DeviceLink {
  final List<String> frames = [];
  int? closeCode;

  @override
  bool get isOpen => closeCode == null;

  @override
  void send(String frame) {
    if (isOpen) frames.add(frame);
  }

  @override
  void close(int code, String reason) => closeCode ??= code;

  List<Envelope> ofType(String type) => [
    for (final frame in frames)
      if (Envelope.decode(frame) case final envelope when envelope.type == type) envelope,
  ];

  PresenceUpdate get lastPresence =>
      PresenceUpdate.fromJson(ofType(SignalType.presence).last.reader);
}

class FakeDeviceRepository implements DeviceRepository {
  final Map<String, DeviceRecord> devices = {};
  final Map<String, DateTime> lastSeen = {};
  final Set<String> online = {};
  final Set<(String, String)> pairings = {};

  /// Makes every call fail like an unreachable database.
  bool isDown = false;

  @override
  Future<bool> register(DeviceRecord device, DateTime now) async {
    _checkUp();
    final known = devices[device.deviceId];
    if (known != null && known.kind != device.kind) return false;
    devices[device.deviceId] = device;
    lastSeen[device.deviceId] = now;
    online.add(device.deviceId);
    return true;
  }

  @override
  Future<DevicePublicKey?> publicKeyOf(String deviceId) async => devices[deviceId]?.publicKey;

  @override
  Future<List<PeerRecord>> peersOf(String deviceId) async {
    _checkUp();
    return [
      for (final (host, client) in pairings)
        if (host == deviceId || client == deviceId)
          if (devices[host == deviceId ? client : host] case final peer?)
            PeerRecord(
              deviceId: peer.deviceId,
              kind: peer.kind,
              name: peer.name,
              hasMacAddress: peer.macAddresses.isNotEmpty,
              lastSeen: lastSeen[peer.deviceId],
            ),
    ];
  }

  @override
  Future<bool> arePaired(String a, String b) async =>
      pairings.contains((a, b)) || pairings.contains((b, a));

  @override
  Future<bool> addPairing({required String hostId, required String clientId}) async {
    _checkUp();
    return pairings.add((hostId, clientId));
  }

  @override
  Future<bool> removePairing(String a, String b) async {
    _checkUp();
    final first = pairings.remove((a, b));
    return pairings.remove((b, a)) || first;
  }

  @override
  Future<List<String>> macAddressesOf(String hostId) async =>
      devices[hostId]?.macAddresses ?? const [];

  @override
  Future<void> touch(Iterable<String> onlineDeviceIds, DateTime now) async {
    _checkUp();
    for (final id in onlineDeviceIds) {
      lastSeen[id] = now;
    }
  }

  @override
  Future<void> markOffline(Iterable<String> deviceIds, DateTime now) async {
    _checkUp();
    for (final id in deviceIds) {
      online.remove(id);
      lastSeen[id] = now;
    }
  }

  @override
  Future<void> markAllOffline() async => online.clear();

  void _checkUp() {
    if (isDown) throw const FormatException('database is down');
  }
}
