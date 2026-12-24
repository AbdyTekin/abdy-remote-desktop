import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';
import 'package:test/test.dart';

import '../support/harness.dart';

void main() {
  group('login', () {
    late TestServer server;

    setUpAll(() async {
      server = await TestServer.start(
        limits: const ServerLimits(
          helloTimeout: Duration(milliseconds: 500),
          maxUnauthenticatedPerAddress: 4,
        ),
      );
    });
    tearDownAll(() => server.dispose());

    Future<(DeviceClient, String)> connect({DeviceKind kind = DeviceKind.client}) async {
      final client = await DeviceClient.open(
        server.url,
        await DeviceIdentity.generate(),
        kind: kind,
      );
      addTearDown(client.close);
      final challenge = await client.next(SignalType.authChallenge);
      return (client, challenge.reader.string('nonce'));
    }

    Future<void> expectRefused(DeviceClient client, String code) async {
      final error = await client.next(SignalType.authError);
      expect(error.reader.string('code'), code);
      await client.waitClosed();
      expect(client.pendingTypes, isNot(contains(SignalType.authOk)));
    }

    Future<Envelope> hello(DeviceClient client, String nonce, {DateTime? at, String? to}) =>
        Envelope.signed(
          identity: client.identity,
          type: SignalType.authHello,
          to: to ?? kServerAddress,
          payload: AuthHello(
            nonce: nonce,
            name: 'x',
            kind: client.kind,
            publicKey: client.identity.publicKey,
            appVersion: '1',
          ).toJson(),
          now: at,
        );

    test('a changed hello fails the signature check', () async {
      final (client, nonce) = await connect();
      client.sendFrame(tamper(await hello(client, nonce), 'id', 'other'));
      await expectRefused(client, 'bad_signature');
    });

    test('an ID that does not belong to the key is refused', () async {
      final (client, nonce) = await connect();
      final victim = await DeviceIdentity.generate();
      client.sendFrame(tamper(await hello(client, nonce), 'from', victim.deviceId));
      await expectRefused(client, 'wrong_key');
    });

    test('the nonce of another connection is refused', () async {
      final (first, nonce) = await connect();
      final (second, _) = await connect();
      second.sendFrame((await hello(second, nonce)).encode());
      await expectRefused(second, 'bad_nonce');
      // The first connection is unaffected.
      first.sendFrame((await hello(first, nonce)).encode());
      await first.next(SignalType.authOk);
    });

    test('a wrong clock is reported as such', () async {
      for (final skew in const [Duration(minutes: -5), Duration(minutes: 5)]) {
        final (client, nonce) = await connect();
        client.sendFrame((await hello(client, nonce, at: DateTime.now().add(skew))).encode());
        await expectRefused(client, 'stale_message');
      }
    });

    test('another recipient, version, type or format is refused', () async {
      final (wrongTo, a) = await connect();
      wrongTo.sendFrame((await hello(wrongTo, a, to: 'pair:x')).encode());
      await expectRefused(wrongTo, 'wrong_recipient');

      final (version, b) = await connect();
      version.sendFrame(tamper(await hello(version, b), 'v', 2));
      await expectRefused(version, 'unsupported_version');

      final (type, _) = await connect();
      await type.send(kServerAddress, const PairRevoke('x'));
      await expectRefused(type, 'unauthenticated');

      final (binary, _) = await connect();
      binary.sendFrame(<int>[1, 2, 3]);
      await expectRefused(binary, 'bad_message');
    });

    test('a device cannot change its kind', () async {
      final (client, nonce) = await connect();
      await client.sendHello(nonce);
      await client.next(SignalType.authOk);
      final asHost = await DeviceClient.open(server.url, client.identity, kind: DeviceKind.host);
      addTearDown(asHost.close);
      final challenge = await asHost.next(SignalType.authChallenge);
      await asHost.sendHello(challenge.reader.string('nonce'));
      await expectRefused(asHost, 'kind_changed');
    });

    test('a silent connection is closed', () async {
      final (client, _) = await connect();
      await expectRefused(client, 'auth_timeout');
    });

    test('waiting connections per address are capped', () async {
      // Earlier tests may still be closing their sockets.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await expectLater(
        Future.wait([for (var i = 0; i < 5; i++) connect()]),
        throwsA(isA<WebSocketException>()),
      );
    });
  }, skip: needsDatabase);

  group('messages after login', () {
    late TestServer server;
    late DeviceClient host;
    late DeviceClient phone;

    setUp(() async {
      server = await TestServer.start(
        limits: const ServerLimits(messageBurst: 60, messagesPerSecond: 20, violationBurst: 20),
      );
      host = await server.host();
      phone = await server.phone();
      await pairDevices(host: host, phone: phone);
    });
    tearDown(() => server.dispose());

    Future<Envelope> signed(DeviceIdentity identity, {DateTime? at}) => Envelope.signed(
      identity: identity,
      type: SignalType.sessionRestart,
      to: host.id,
      payload: const SessionRestart('s').toJson(),
      now: at,
    );

    Future<void> expectNotDelivered() async {
      await settle(host);
      expect(host.pendingTypes, isNot(contains(SignalType.sessionRestart)));
    }

    test('a tampered payload is not relayed', () async {
      final message = await signed(phone.identity);
      phone.sendFrame(tamper(message, 'payload', {'sessionId': 'evil'}));
      final error = await phone.nextError();
      expect((error.ref, error.code), (message.id, 'bad_message'));
      await expectNotDelivered();
    });

    test('a message is relayed once', () async {
      final message = await signed(phone.identity);
      phone
        ..sendFrame(message.encode())
        ..sendFrame(message.encode());
      expect((await phone.nextError()).code, 'bad_message');
      await host.next(SignalType.sessionRestart);
      await expectNotDelivered();

      // Reconnecting doesn't make it new.
      final again = await server.phone(identity: phone.identity);
      again.sendFrame(message.encode());
      expect((await again.nextError()).code, 'bad_message');
      await expectNotDelivered();
    });

    test('an old message is refused', () async {
      final old = await signed(
        phone.identity,
        at: DateTime.now().subtract(const Duration(minutes: 3)),
      );
      phone.sendFrame(old.encode());
      expect((await phone.nextError()).code, 'bad_message');
      await expectNotDelivered();
    });

    test('nobody can speak for another device', () async {
      final attacker = await server.phone();
      // A valid message of the phone, for example captured somewhere, and a forged one.
      attacker.sendFrame((await signed(phone.identity)).encode());
      expect((await attacker.nextError()).code, 'bad_message');
      attacker.sendFrame(tamper(await signed(attacker.identity), 'from', phone.id));
      expect((await attacker.nextError()).code, 'bad_message');
      attacker.sendFrame(tamper(await signed(attacker.identity), 'from', kServerAddress));
      expect((await attacker.nextError()).code, 'bad_message');
      await expectNotDelivered();
    });

    test('garbage and extreme nesting do not end the connection', () async {
      final nested = '${'[' * 100000}${']' * 100000}';
      for (final frame in [
        'x',
        '[]',
        '{}',
        '{"v":1,"type":"session.end","id":"n","from":"${phone.id}","to":"${host.id}","ts":1,'
            '"payload":{"a":$nested},"sig":"AA"}',
      ]) {
        phone.sendFrame(frame);
        expect((await phone.nextError()).code, 'bad_message');
      }
      phone.sendFrame((await signed(phone.identity)).encode());
      await host.next(SignalType.sessionRestart);
    });

    test('an oversized frame ends the connection', () async {
      phone.sendFrame('x' * (256 * 1024 + 1));
      await phone.waitClosed();
      final update = await host.nextPresence();
      expect(update.peers.single.online, isFalse);
      expect((await DeviceClient.open(server.url, phone.identity)).isClosed, isFalse);
    });

    test('a flood is throttled first and cut off when it goes on', () async {
      final frames = [for (var i = 0; i < 200; i++) (await signed(phone.identity)).encode()];
      frames.forEach(phone.sendFrame);
      expect((await phone.nextError()).code, 'rate_limited');
      await phone.waitClosed();
      final delivered = host.pendingTypes.where((type) => type == SignalType.sessionRestart).length;
      expect(delivered, inInclusiveRange(40, 90));
    });
  }, skip: needsDatabase);
}
