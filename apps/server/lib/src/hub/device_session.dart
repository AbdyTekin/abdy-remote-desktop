import 'package:ard_protocol/ard_protocol.dart';

import '../database/device_repository.dart';

/// Outgoing half of a connection. The hub only knows this, so it can be tested without
/// sockets.
abstract interface class DeviceLink {
  bool get isOpen;

  /// Sends a frame. Does nothing once the link is closed.
  void send(String frame);
  void close(int code, String reason);
}

/// An authenticated connection.
class DeviceSession {
  DeviceSession({
    required this.device,
    required this.link,
    required this.address,
    required Iterable<String> pairedIds,
  }) : pairedIds = pairedIds.toSet();

  final DeviceRecord device;
  final DeviceLink link;

  /// Source address, used for limits only.
  final String address;

  /// Copy of the pairings in the database. Relaying uses it, so signaling between known
  /// devices needs no query and keeps working while the database restarts.
  final Set<String> pairedIds;

  String get deviceId => device.deviceId;
  bool get isHost => device.kind == DeviceKind.host;

  void sendNotice(SignalPayload payload) => link.send(
    Envelope.fromServer(type: payload.type, to: deviceId, payload: payload.toJson()).encode(),
  );
}
