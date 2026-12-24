import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';

/// A minimal device for tests and for the smoke check. It keeps every frame it receives
/// until somebody asks for it.
class DeviceClient {
  DeviceClient._(this.identity, this.kind, this.name, this._socket) {
    _socket.listen(
      (Object? frame) {
        if (frame is String) _inbox.add(frame);
        _wake();
      },
      onDone: () {
        _closed = true;
        _wake();
      },
    );
  }

  /// Connects without logging in.
  static Future<DeviceClient> open(
    Uri server,
    DeviceIdentity identity, {
    DeviceKind kind = DeviceKind.client,
    String name = 'Test',
  }) async {
    final uri = server.replace(scheme: server.isScheme('https') ? 'wss' : 'ws', path: '/ws');
    // Closed by close() or by the server.
    // ignore: close_sinks
    final socket = await WebSocket.connect('$uri').timeout(const Duration(seconds: 10));
    return DeviceClient._(identity, kind, name, socket);
  }

  /// Connects, logs in and returns once the server has accepted the device.
  static Future<DeviceClient> login(
    Uri server,
    DeviceIdentity identity, {
    DeviceKind kind = DeviceKind.client,
    String name = 'Test',
    List<String> mac = const [],
  }) async {
    final client = await open(server, identity, kind: kind, name: name);
    final challenge = await client.next(SignalType.authChallenge);
    await client.sendHello(challenge.reader.string('nonce'), mac: mac);
    await client.next(SignalType.authOk);
    return client;
  }

  final DeviceIdentity identity;
  final DeviceKind kind;
  final String name;
  final WebSocket _socket;
  final List<String> _inbox = [];
  Completer<void> _changed = Completer();
  bool _closed = false;

  String get id => identity.deviceId;
  bool get isClosed => _closed;
  int? get closeCode => _socket.closeCode;

  /// Types received and not yet taken.
  List<String> get pendingTypes => [for (final frame in _inbox) Envelope.decode(frame).type];

  Future<Envelope> sendHello(String nonce, {List<String> mac = const []}) => send(
    kServerAddress,
    AuthHello(
      nonce: nonce,
      name: name,
      kind: kind,
      publicKey: identity.publicKey,
      appVersion: 'test',
      macAddresses: mac,
    ),
  );

  Future<Envelope> send(String to, SignalPayload payload) async {
    final envelope = await Envelope.signed(
      identity: identity,
      type: payload.type,
      to: to,
      payload: payload.toJson(),
    );
    sendFrame(envelope.encode());
    return envelope;
  }

  void sendFrame(Object frame) => _socket.add(frame);

  /// Removes and returns the first frame of [type], waiting for it if needed.
  Future<String> nextFrame(String type, {Duration timeout = const Duration(seconds: 5)}) async {
    final deadline = DateTime.now().add(timeout);
    while (true) {
      final index = _inbox.indexWhere((frame) => Envelope.decode(frame).type == type);
      if (index >= 0) return _inbox.removeAt(index);
      if (_closed) throw StateError('closed while waiting for $type');
      final left = deadline.difference(DateTime.now());
      if (left <= Duration.zero) throw TimeoutException('no $type, got $pendingTypes');
      await _changed.future.timeout(left, onTimeout: () {});
    }
  }

  Future<Envelope> next(String type, {Duration timeout = const Duration(seconds: 5)}) async =>
      Envelope.decode(await nextFrame(type, timeout: timeout));

  Future<PresenceUpdate> nextPresence({Duration timeout = const Duration(seconds: 5)}) async =>
      PresenceUpdate.fromJson((await next(SignalType.presence, timeout: timeout)).reader);

  Future<RelayError> nextError() async =>
      RelayError.fromJson((await next(SignalType.relayError)).reader);

  Future<void> waitClosed({Duration timeout = const Duration(seconds: 8)}) async {
    final deadline = DateTime.now().add(timeout);
    while (!_closed) {
      final left = deadline.difference(DateTime.now());
      if (left <= Duration.zero) throw TimeoutException('still open');
      await _changed.future.timeout(left, onTimeout: () {});
    }
  }

  Future<void> close() => _socket.close();

  void _wake() {
    final changed = _changed;
    _changed = Completer();
    changed.complete();
  }
}

/// Pairs two connected devices the way the apps do and returns the code that was used.
Future<PairingCode> pairDevices({required DeviceClient host, required DeviceClient phone}) async {
  final code = PairingCode.generate();
  await openCode(host, code);
  await phone.send(code.address, pairRequestFor(phone, code));
  final request = await verifyPairRequest(await host.next(SignalType.pairRequest), code);
  await host.send(phone.id, pairAcceptFor(host, code, request.publicKey));
  await verifyPairAccept(
    await phone.next(SignalType.pairAccept),
    code: code,
    client: phone.identity.publicKey,
    hostKey: host.identity.publicKey,
  );
  // Both ends get the new list of peers.
  await _presenceWith(host, phone.id);
  await _presenceWith(phone, host.id);
  return code;
}

/// Opens [code] and waits until the server has processed it.
Future<void> openCode(DeviceClient host, PairingCode code, {Duration? validFor}) async {
  final expiresAt = DateTime.now().add(validFor ?? kPairingLifetime).millisecondsSinceEpoch;
  await host.send(kServerAddress, PairOpen(lookup: code.lookup, expiresAt: expiresAt));
  await settle(host);
}

/// Frames of one connection are handled in order, so the answer to a message that is
/// certain to fail proves that everything before it has been processed.
Future<void> settle(DeviceClient device) async {
  final probe = await device.send(device.id, const SessionRestart('probe'));
  final error = await device.nextError();
  if (error.ref != probe.id) throw StateError('unexpected relay error ${error.code}');
}

PairRequest pairRequestFor(DeviceClient phone, PairingCode code) => PairRequest(
  publicKey: phone.identity.publicKey,
  name: phone.name,
  proof: code.requestProof(client: phone.identity.publicKey, clientName: phone.name),
);

PairAccept pairAcceptFor(DeviceClient host, PairingCode code, DevicePublicKey client) => PairAccept(
  publicKey: host.identity.publicKey,
  name: host.name,
  proof: code.acceptProof(host: host.identity.publicKey, client: client, hostName: host.name),
);

Future<void> _presenceWith(DeviceClient device, String peerId) async {
  while (true) {
    final update = await device.nextPresence();
    if (update.full && update.peers.any((peer) => peer.deviceId == peerId)) return;
  }
}

/// Signed REST calls.
class RestClient {
  RestClient(this.server, this.identity);

  final Uri server;
  final DeviceIdentity identity;

  Future<(int, JsonReader)> call(
    String method,
    String target, {
    Map<String, Object?>? json,
    Map<String, String>? headers,
  }) async {
    final url = server.resolve(target);
    final body = json == null ? const <int>[] : utf8.encode(jsonEncode(json));
    final signed =
        headers ?? await RestAuth.sign(identity: identity, method: method, url: url, body: body);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.openUrl(method, url);
      signed.forEach(request.headers.set);
      if (body.isNotEmpty) request.contentLength = body.length;
      request.add(body);
      final response = await request.close();
      final text = await utf8.decodeStream(response);
      return (response.statusCode, JsonReader.parse(text));
    } finally {
      client.close(force: true);
    }
  }
}
