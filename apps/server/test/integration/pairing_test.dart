import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';
import 'package:test/test.dart';

import '../support/harness.dart';

void main() {
  group('pairing over a real server', () {
    late TestServer server;

    setUp(() async => server = await TestServer.start());
    tearDown(() => server.dispose());

    test('two devices pair and exchange offer, answer and candidates', () async {
      final host = await server.host();
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);

      final offer = await host.send(
        phone.id,
        const SessionDescription.offer(sessionId: 's1', sdp: 'v=0 a=fingerprint:sha-256 AA'),
      );
      expect(await phone.nextFrame(SignalType.sessionOffer), offer.encode());

      final answer = await phone.send(
        host.id,
        const SessionDescription.answer(sessionId: 's1', sdp: 'v=0 a=fingerprint:sha-256 BB'),
      );
      expect(await host.nextFrame(SignalType.sessionAnswer), answer.encode());

      for (var i = 0; i < 20; i++) {
        await phone.send(host.id, SessionCandidate(sessionId: 's1', candidate: 'c$i'));
      }
      for (var i = 0; i < 20; i++) {
        final candidate = await host.next(SignalType.sessionCandidate);
        expect(SessionCandidate.fromJson(candidate.reader).candidate, 'c$i');
      }
    });

    test('an expired code is refused', () async {
      final host = await server.host();
      final phone = await server.phone();
      final code = PairingCode.generate();
      await openCode(host, code, validFor: const Duration(milliseconds: 300));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final sent = await phone.send(code.address, pairRequestFor(phone, code));
      final error = await phone.nextError();
      expect((error.ref, error.code), (sent.id, 'pair_not_found'));
    });

    test('a used code is refused for the next phone', () async {
      final host = await server.host();
      final phone = await server.phone();
      final thief = await server.phone(name: 'Thief');
      final code = await pairDevices(host: host, phone: phone);
      await thief.send(code.address, pairRequestFor(thief, code));
      expect((await thief.nextError()).code, 'pair_not_found');
      await settle(host);
      expect(host.pendingTypes, isNot(contains(SignalType.pairRequest)));
    });

    test('unpaired devices cannot reach each other', () async {
      final host = await server.host();
      final stranger = await server.phone();
      await stranger.send(host.id, const SessionRequest(sessionId: 's', mode: SessionMode.screen));
      expect((await stranger.nextError()).code, 'not_paired');
      await host.send(
        stranger.id,
        PairAccept(publicKey: host.identity.publicKey, name: 'x', proof: 'x'),
      );
      expect((await host.nextError()).code, 'not_paired');
      await settle(host);
      expect(host.pendingTypes, isNot(contains(SignalType.sessionRequest)));
      expect((await server.query('SELECT * FROM pairings')), isEmpty);
    });

    test('revoking tells the other device and survives a restart', () async {
      final host = await server.host();
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      await host.send(kServerAddress, PairRevoke(phone.id));
      final notice = await phone.next(SignalType.pairRevoked);
      expect(notice.from, kServerAddress);
      expect(PairRevoke.fromJson(notice.reader).peerId, host.id);
      expect((await phone.nextPresence()).peers, isEmpty);
      await phone.send(host.id, const SessionRestart('s'));
      expect((await phone.nextError()).code, 'not_paired');

      await server.restart();
      final again = await server.phone(identity: phone.identity);
      final presence = await again.nextPresence();
      expect(presence.full, isTrue);
      expect(presence.peers, isEmpty);
    });

    test('a phone that was offline learns about the revocation from its next list', () async {
      final host = await server.host();
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      await phone.close();
      await host.send(kServerAddress, PairRevoke(phone.id));
      expect((await host.nextPresence()).peers, anyOf(isEmpty, hasLength(1)));
      await settle(host);
      final again = await server.phone(identity: phone.identity);
      expect((await again.nextPresence()).peers, isEmpty);
    });

    test('pairings and relaying survive a server restart', () async {
      final host = await server.host(name: 'Çalışma dizüstü');
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      await server.restart();
      final phoneAgain = await server.phone(identity: phone.identity);
      final before = (await phoneAgain.nextPresence()).peers.single;
      expect((before.name, before.online), ('Çalışma dizüstü', false));
      expect(before.lastSeen, isNotNull);
      final hostAgain = await server.host(identity: host.identity);
      expect((await phoneAgain.nextPresence()).peers.single.online, isTrue);
      await hostAgain.send(phone.id, const SessionRestart('s'));
      await phoneAgain.next(SignalType.sessionRestart);
    });

    test('no secret, name or full ID reaches the log', () async {
      final host = await server.host(name: 'GizliDizüstü', mac: ['02:00:00:00:00:01']);
      final phone = await server.phone(name: 'GizliTelefon');
      final code = await pairDevices(host: host, phone: phone);
      await host.send(phone.id, const SessionDescription.offer(sessionId: 's', sdp: 'GizliSdp'));
      await phone.next(SignalType.sessionOffer);
      phone.sendFrame('{"gizli": true}');
      await phone.nextError();
      await server.rest(phone).call('GET', '/v1/devices');
      await host.send(kServerAddress, PairRevoke(phone.id));
      await phone.next(SignalType.pairRevoked);

      final log = server.logs.join('\n');
      expect(log, contains('"event":"paired"'));
      expect(log, contains(shortId(host.id)));
      for (final secret in [
        host.id,
        phone.id,
        code.value,
        code.lookup,
        host.identity.publicKey.base64,
        '02:00:00:00:00:01',
      ]) {
        expect(log, isNot(contains(secret)));
      }
      expect(log.toLowerCase(), isNot(contains('gizli')));
    });
  }, skip: needsDatabase);
}
