import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';

/// What the app needs from the connection to a server. [SignalingClient] is the real one;
/// tests and the developer preview use a scripted one.
abstract interface class SignalingPort {
  SignalingStatus get status;
  String? get lastError;
  Stream<SignalingStatus> get statuses;
  Stream<Envelope> get messages;
  Stream<Envelope> get pairing;
  Stream<PresenceUpdate> get presence;
  Stream<RelayError> get relayErrors;
  Stream<String> get revocations;

  void start();
  void retryNow();

  /// Drops the connection and opens a new one. After a change of network the old socket
  /// looks healthy for minutes although nothing arrives any more (FR-07).
  Future<void> reconnect();
  Future<Envelope> send(String to, SignalPayload payload);
  Future<void> dispose();
}

typedef SignalingFactory = SignalingPort Function({
  required DeviceIdentity identity,
  required Uri server,
  required String deviceName,
  required DevicePublicKey? Function(String deviceId) keyFor,
});

class ServerSignaling implements SignalingPort {
  ServerSignaling({
    required DeviceIdentity identity,
    required Uri server,
    required String deviceName,
    required DevicePublicKey? Function(String deviceId) keyFor,
  }) : _client = SignalingClient(
         identity: identity,
         server: server,
         deviceName: deviceName,
         kind: DeviceKind.client,
         appVersion: kAppVersion,
         keyFor: keyFor,
       );

  final SignalingClient _client;

  @override
  SignalingStatus get status => _client.status;

  @override
  String? get lastError => _client.lastError;

  @override
  Stream<SignalingStatus> get statuses => _client.statuses;

  @override
  Stream<Envelope> get messages => _client.messages;

  @override
  Stream<Envelope> get pairing => _client.pairing;

  @override
  Stream<PresenceUpdate> get presence => _client.presence;

  @override
  Stream<RelayError> get relayErrors => _client.relayErrors;

  @override
  Stream<String> get revocations => _client.revocations;

  @override
  void start() => _client.start();

  @override
  void retryNow() => _client.retryNow();

  @override
  Future<void> reconnect() async => _client.reconnect();

  @override
  Future<Envelope> send(String to, SignalPayload payload) => _client.send(to, payload);

  @override
  Future<void> dispose() => _client.dispose();
}

/// Reported to the server and shown on the About page. Same as in pubspec.yaml.
const String kAppVersion = '1.0.0';
