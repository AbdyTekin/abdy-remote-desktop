import 'dart:io';
import 'dart:typed_data';

/// Broadcast address, with an optional port, that receives wake packets.
class WakeTarget {
  const WakeTarget(this.address, [this.port = defaultPort]);

  static WakeTarget? tryParse(String text) {
    final parts = text.split(':');
    final address = InternetAddress.tryParse(parts.first);
    final port = parts.length == 2 ? int.tryParse(parts[1]) : defaultPort;
    if (parts.length > 2 || address == null || address.type != InternetAddressType.IPv4) {
      return null;
    }
    if (port == null || port < 1 || port > 65535) return null;
    return WakeTarget(address, port);
  }

  /// The discard port, the usual choice for Wake-on-LAN.
  static const int defaultPort = 9;

  final InternetAddress address;
  final int port;
}

abstract interface class WakeSender {
  bool get isEnabled;
  Future<void> wake(List<String> macAddresses);
}

/// Six 0xFF bytes followed by the MAC address sixteen times.
Uint8List magicPacket(String macAddress) {
  final mac = [for (final part in macAddress.split(':')) int.parse(part, radix: 16)];
  if (mac.length != 6) throw ArgumentError('not a MAC address');
  return Uint8List.fromList([...List.filled(6, 0xFF), for (var i = 0; i < 16; i++) ...mac]);
}

class UdpWakeSender implements WakeSender {
  const UdpWakeSender(this.targets);

  /// UDP gets lost, and a sleeping network card may miss the first packet.
  static const int _repeats = 3;

  final List<WakeTarget> targets;

  @override
  bool get isEnabled => targets.isNotEmpty;

  @override
  Future<void> wake(List<String> macAddresses) async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    try {
      socket.broadcastEnabled = true;
      for (var i = 0; i < _repeats; i++) {
        if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 100));
        for (final mac in macAddresses) {
          final packet = magicPacket(mac);
          for (final target in targets) {
            socket.send(packet, target.address, target.port);
          }
        }
      }
    } finally {
      socket.close();
    }
  }
}
