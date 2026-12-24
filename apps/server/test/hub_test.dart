import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

Matcher throwsCode(String code) =>
    throwsA(isA<ProtocolException>().having((error) => error.code, 'code', code));

void main() {
  late FakeClock clock;
  late FakeDeviceRepository repository;
  late Hub hub;
  late DeviceIdentity hostKey;
  late DeviceIdentity phoneKey;
  late PairingCode code;

  setUpAll(() async {
    hostKey = await DeviceIdentity.generate();
    phoneKey = await DeviceIdentity.generate();
  });

  setUp(() {
    clock = FakeClock();
    repository = FakeDeviceRepository();
    code = PairingCode.generate();
    hub = Hub(
      repository: repository,
      logger: Logger(write: (_) {}),
      wakeEnabled: true,
      clock: clock.call,
    );
  });

  Future<(DeviceSession, FakeLink)> connect(
    DeviceIdentity identity,
    DeviceKind kind, {
    String address = '100.64.0.1',
  }) async {
    final link = FakeLink();
    final record = DeviceRecord(
      publicKey: identity.publicKey,
      kind: kind,
      name: kind.name,
      appVersion: '1',
      macAddresses: kind == DeviceKind.host ? const ['02:00:00:00:00:01'] : const [],
    );
    return (await hub.connect(record, link, address: address), link);
  }

  Future<Envelope> send(DeviceSession from, String to, SignalPayload payload) async {
    final envelope = await Envelope.signed(
      identity: from.isHost ? hostKey : phoneKey,
      type: payload.type,
      to: to,
      payload: payload.toJson(),
      now: clock.now,
    );
    await hub.handle(from, envelope, envelope.encode());
    return envelope;
  }

  Future<void> open(DeviceSession host, {Duration validFor = kPairingLifetime}) => send(
    host,
    kServerAddress,
    PairOpen(lookup: code.lookup, expiresAt: clock.now.add(validFor).millisecondsSinceEpoch),
  );

  PairRequest request() => PairRequest(publicKey: phoneKey.publicKey, name: 'phone', proof: 'p');
  PairAccept accept() => PairAccept(publicKey: hostKey.publicKey, name: 'host', proof: 'p');

  test('pairing relays both messages unchanged and updates both devices', () async {
    final (host, hostLink) = await connect(hostKey, DeviceKind.host);
    final (phone, phoneLink) = await connect(phoneKey, DeviceKind.client);
    await open(host);

    final asked = await send(phone, code.address, request());
    expect(hostLink.frames.last, asked.encode());

    final accepted = await send(host, phone.deviceId, accept());
    expect(phoneLink.frames, contains(accepted.encode()));
    expect(repository.pairings, {(host.deviceId, phone.deviceId)});
    expect(phoneLink.lastPresence.full, isTrue);
    expect(phoneLink.lastPresence.peers.single.deviceId, host.deviceId);
    expect(phoneLink.lastPresence.peers.single.canWake, isTrue);
    expect(hostLink.lastPresence.peers.single.online, isTrue);

    final offer = await send(
      host,
      phone.deviceId,
      const SessionDescription.offer(sessionId: 's', sdp: 'sdp'),
    );
    expect(phoneLink.frames.last, offer.encode());
  });

  test('a code works once', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await open(host);
    await send(phone, code.address, request());
    await expectLater(send(phone, code.address, request()), throwsCode('pair_not_found'));
  });

  test('a code lives 120 seconds even if the host asks for more', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await open(host, validFor: const Duration(hours: 1));
    clock.advance(const Duration(seconds: 120));
    await expectLater(send(phone, code.address, request()), throwsCode('pair_not_found'));
  });

  test('a new code replaces the old one, and a closed code is gone', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await open(host);
    final old = code;
    code = PairingCode.generate();
    await open(host);
    await expectLater(send(phone, old.address, request()), throwsCode('pair_not_found'));
    await send(host, kServerAddress, PairClose(code.lookup));
    await expectLater(send(phone, code.address, request()), throwsCode('pair_not_found'));
  });

  test('a code survives a short disconnect of the host', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await open(host);
    await hub.disconnect(host);
    await expectLater(send(phone, code.address, request()), throwsCode('offline'));
    final (_, link) = await connect(hostKey, DeviceKind.host);
    await send(phone, code.address, request());
    expect(link.ofType(SignalType.pairRequest), hasLength(1));
  });

  test('only hosts open codes, and a host cannot take over a code', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await expectLater(open(phone), throwsCode('bad_message'));
    await open(host);
    final desk = PairingDesk(
      lifetime: kPairingLifetime,
      answerWindow: const Duration(minutes: 3),
      clock: clock.call,
    );
    expect(desk.open(hostId: 'a', lookup: 'x', validFor: kPairingLifetime), isTrue);
    expect(desk.open(hostId: 'b', lookup: 'x', validFor: kPairingLifetime), isFalse);
    expect(desk.hostFor('x'), 'a');
  });

  test('a host can only answer a phone that asked, for three minutes', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await expectLater(send(host, phone.deviceId, accept()), throwsCode('not_paired'));
    await open(host);
    await send(phone, code.address, request());
    clock.advance(const Duration(minutes: 3));
    await expectLater(send(host, phone.deviceId, accept()), throwsCode('not_paired'));
    expect(repository.pairings, isEmpty);
  });

  test('a rejection is relayed and ends the request', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, phoneLink) = await connect(phoneKey, DeviceKind.client);
    await open(host);
    await send(phone, code.address, request());
    await send(host, phone.deviceId, const PairReject('declined'));
    expect(phoneLink.ofType(SignalType.pairReject), hasLength(1));
    await expectLater(send(host, phone.deviceId, accept()), throwsCode('not_paired'));
  });

  test('accepting a phone that left records nothing', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await open(host);
    await send(phone, code.address, request());
    await hub.disconnect(phone);
    await expectLater(send(host, phone.deviceId, accept()), throwsCode('offline'));
    expect(repository.pairings, isEmpty);
  });

  test('a request with somebody else\'s key is refused and keeps the code', () async {
    final (host, _) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await open(host);
    final stolen = PairRequest(publicKey: hostKey.publicKey, name: 'x', proof: 'p');
    await expectLater(send(phone, code.address, stolen), throwsCode('bad_message'));
    await send(phone, code.address, request());
  });

  test('guessing codes is limited per address, also with fresh identities', () async {
    for (var i = 0; i < 10; i++) {
      phoneKey = await DeviceIdentity.generate();
      final (phone, _) = await connect(phoneKey, DeviceKind.client);
      await expectLater(send(phone, 'pair:guess$i', request()), throwsCode('pair_not_found'));
    }
    phoneKey = await DeviceIdentity.generate();
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    await expectLater(send(phone, 'pair:guess', request()), throwsCode('rate_limited'));
    clock.advance(const Duration(seconds: 6));
    await expectLater(send(phone, 'pair:guess', request()), throwsCode('pair_not_found'));
  });

  test('strangers cannot reach each other', () async {
    final (host, hostLink) = await connect(hostKey, DeviceKind.host);
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    final before = hostLink.frames.length;
    await expectLater(
      send(phone, host.deviceId, const SessionRestart('s')),
      throwsCode('not_paired'),
    );
    expect(hostLink.frames, hasLength(before));
  });

  group('with a pairing', () {
    late DeviceSession host;
    late FakeLink hostLink;
    late DeviceSession phone;
    late FakeLink phoneLink;

    setUp(() async {
      // Both have been here before, as a pairing implies.
      for (final (key, kind) in [(hostKey, DeviceKind.host), (phoneKey, DeviceKind.client)]) {
        final (session, _) = await connect(key, kind);
        await hub.disconnect(session);
      }
      repository.pairings.add((hostKey.deviceId, phoneKey.deviceId));
      (host, hostLink) = await connect(hostKey, DeviceKind.host);
      (phone, phoneLink) = await connect(phoneKey, DeviceKind.client);
    });

    test('an offline recipient is reported', () async {
      await hub.disconnect(host);
      expect(phoneLink.lastPresence.full, isFalse);
      expect(phoneLink.lastPresence.peers.single.online, isFalse);
      expect(phoneLink.lastPresence.peers.single.lastSeen, clock.now);
      expect(repository.online, {phone.deviceId});
      await expectLater(
        send(phone, host.deviceId, const SessionRestart('s')),
        throwsCode('offline'),
      );
    });

    test('peers hear about a disconnect even when the database is down', () async {
      repository.isDown = true;
      await expectLater(hub.disconnect(host), throwsFormatException);
      expect(phoneLink.lastPresence.peers.single.online, isFalse);
    });

    test('a new connection replaces the old one without going offline', () async {
      final (_, newLink) = await connect(hostKey, DeviceKind.host);
      expect(hostLink.closeCode, isNotNull);
      final notices = phoneLink.ofType(SignalType.presence).length;
      await hub.disconnect(host);
      expect(phoneLink.ofType(SignalType.presence), hasLength(notices));
      expect(phoneLink.lastPresence.peers.single.online, isTrue);
      await send(phone, hostKey.deviceId, const SessionRestart('s'));
      expect(newLink.ofType(SignalType.sessionRestart), hasLength(1));
    });

    test('revoking stops relaying at once and tells the other device', () async {
      await send(host, kServerAddress, PairRevoke(phone.deviceId));
      final notice = phoneLink.ofType(SignalType.pairRevoked).single;
      expect(PairRevoke.fromJson(notice.reader).peerId, host.deviceId);
      expect(hostLink.ofType(SignalType.pairRevoked), isEmpty);
      expect(phoneLink.lastPresence.full, isTrue);
      expect(phoneLink.lastPresence.peers, isEmpty);
      expect(hostLink.lastPresence.peers, isEmpty);
      for (final (from, to) in [(phone, host), (host, phone)]) {
        await expectLater(
          send(from, to.deviceId, const SessionRestart('s')),
          throwsCode('not_paired'),
        );
      }
    });

    test('revoking a stranger does nothing', () async {
      expect(await hub.revoke(by: phone.deviceId, peerId: 'nobody'), isFalse);
      expect(phoneLink.ofType(SignalType.pairRevoked), isEmpty);
    });

    test('a device cannot come back as the other kind', () async {
      await expectLater(connect(phoneKey, DeviceKind.host), throwsCode('kind_changed'));
    });

    test('closing says goodbye and saves the state', () async {
      await hub.close();
      expect(hostLink.closeCode, 1001);
      expect(phoneLink.closeCode, 1001);
      expect(repository.online, isEmpty);
    });
  });

  test('unknown types for the server are ignored', () async {
    final (phone, _) = await connect(phoneKey, DeviceKind.client);
    final envelope = await Envelope.signed(
      identity: phoneKey,
      type: 'future.thing',
      to: kServerAddress,
      payload: const {},
    );
    await hub.handle(phone, envelope, envelope.encode());
  });
}
