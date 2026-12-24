import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../support/harness.dart';

/// Repeats the receive path of `SignalingClient` in packages/rtc, which can't be imported
/// here because it needs Flutter: same transport package, same order of checks and the same
/// decoding of every server message. Keep the two in step.
class MirrorClient {
  MirrorClient(this.identity, this.kind, Uri server)
    : _channel = WebSocketChannel.connect(server.replace(scheme: 'ws', path: '/ws')) {
    _verifier = EnvelopeVerifier(selfAddress: identity.deviceId, keyFor: (id) => pinned[id]);
    _channel.stream.asyncMap(_onFrame).listen((_) {}, onError: failures.add);
  }

  final DeviceIdentity identity;
  final DeviceKind kind;
  final WebSocketChannel _channel;
  late final EnvelopeVerifier _verifier;
  final Map<String, DevicePublicKey> pinned = {};
  final List<Object> failures = [];

  final Completer<void> online = Completer();
  final StreamController<Envelope> _messages = StreamController();
  final StreamController<Envelope> _pairing = StreamController();
  late final StreamIterator<Envelope> messages = StreamIterator(_messages.stream);
  late final StreamIterator<Envelope> pairing = StreamIterator(_pairing.stream);
  final List<PresenceUpdate> presence = [];
  final List<RelayError> errors = [];
  final List<String> revocations = [];

  Future<void> send(String to, SignalPayload payload) async {
    final envelope = await Envelope.signed(
      identity: identity,
      type: payload.type,
      to: to,
      payload: payload.toJson(),
    );
    _channel.sink.add(envelope.encode());
  }

  Future<void> close() async {
    await _channel.sink.close();
    // Their own close() would wait for a listener that has stopped reading.
    await messages.cancel();
    await pairing.cancel();
  }

  Future<void> _onFrame(Object? frame) async {
    final envelope = Envelope.decode(frame! as String);
    if (envelope.from == kServerAddress) {
      await _onServerMessage(envelope);
    } else if (envelope.type.startsWith('pair.')) {
      _pairing.add(envelope);
    } else {
      await _verifier.verify(envelope);
      _messages.add(envelope);
    }
  }

  Future<void> _onServerMessage(Envelope envelope) async {
    switch (envelope.type) {
      case SignalType.authChallenge:
        await send(
          kServerAddress,
          AuthHello(
            nonce: envelope.reader.string('nonce', max: 64),
            name: kind.name,
            kind: kind,
            publicKey: identity.publicKey,
            appVersion: '1.0.0',
          ),
        );
      case SignalType.authOk:
        online.complete();
      case SignalType.presence:
        presence.add(PresenceUpdate.fromJson(envelope.reader));
      case SignalType.relayError:
        errors.add(RelayError.fromJson(envelope.reader));
      case SignalType.pairRevoked:
        revocations.add(PairRevoke.fromJson(envelope.reader).peerId);
      default:
        failures.add('unexpected ${envelope.type}');
    }
  }
}

Future<void> until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('condition not met in time');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  test('the client of packages/rtc understands everything the server sends', () async {
    final server = await TestServer.start();
    addTearDown(server.dispose);
    final host = MirrorClient(await DeviceIdentity.generate(), DeviceKind.host, server.url);
    final phone = MirrorClient(await DeviceIdentity.generate(), DeviceKind.client, server.url);
    addTearDown(host.close);
    addTearDown(phone.close);
    final hostId = host.identity.deviceId;
    final phoneId = phone.identity.deviceId;
    await Future.wait([host.online.future, phone.online.future]);

    // The phone knows the code and the host's key from the QR code.
    final code = PairingCode.generate();
    final link = PairingLink.parse(
      PairingLink(server: server.url, code: code, hostKey: host.identity.publicKey).encode(),
    );
    await host.send(
      kServerAddress,
      PairOpen(
        lookup: code.lookup,
        expiresAt: DateTime.now().add(kPairingLifetime).millisecondsSinceEpoch,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await phone.send(
      link.code.address,
      PairRequest(
        publicKey: phone.identity.publicKey,
        name: 'Telefon',
        proof: link.code.requestProof(client: phone.identity.publicKey, clientName: 'Telefon'),
      ),
    );
    expect(await host.pairing.moveNext(), isTrue);
    final request = await verifyPairRequest(host.pairing.current, code);
    host.pinned[phoneId] = request.publicKey;
    await host.send(
      phoneId,
      PairAccept(
        publicKey: host.identity.publicKey,
        name: 'Dizüstü',
        proof: code.acceptProof(
          host: host.identity.publicKey,
          client: request.publicKey,
          hostName: 'Dizüstü',
        ),
      ),
    );
    expect(await phone.pairing.moveNext(), isTrue);
    final accept = await verifyPairAccept(
      phone.pairing.current,
      code: link.code,
      client: phone.identity.publicKey,
      hostKey: link.hostKey,
    );
    phone.pinned[hostId] = accept.publicKey;

    await phone.send(hostId, const SessionRequest(sessionId: 's', mode: SessionMode.data));
    expect(await host.messages.moveNext(), isTrue);
    expect(SessionRequest.fromJson(host.messages.current.reader).mode, SessionMode.data);
    await host.send(phoneId, const SessionDescription.offer(sessionId: 's', sdp: 'offer'));
    expect(await phone.messages.moveNext(), isTrue);
    await phone.send(hostId, const SessionDescription.answer(sessionId: 's', sdp: 'answer'));
    expect(await host.messages.moveNext(), isTrue);
    expect(host.messages.current.type, SignalType.sessionAnswer);

    await until(() => phone.presence.last.peers.any((peer) => peer.deviceId == hostId));
    await host.send(kServerAddress, PairRevoke(phoneId));
    await until(() => phone.revocations.contains(hostId));
    await phone.send(hostId, const SessionRestart('s'));
    await until(() => phone.errors.any((error) => error.code == 'not_paired'));
    expect(phone.failures, isEmpty);
    expect(host.failures, isEmpty);
  }, skip: needsDatabase);
}
