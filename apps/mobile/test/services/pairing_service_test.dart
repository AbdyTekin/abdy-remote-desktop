import 'dart:async';

import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/features/pairing/manual_page.dart';
import 'package:ard_mobile/src/services/pairing_service.dart';
import 'package:ard_mobile/src/services/server_directory.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  late AppDatabase db;
  late FakeHost host;
  late ServerDirectory directory;
  late FakeSignaling signaling;
  late PairingService service;
  var isReachable = true;

  setUp(() async {
    isReachable = true;
    db = testDatabase();
    host = await testHost();
    directory = ServerDirectory(
      identity: await DeviceIdentity.generate(),
      deviceName: 'Telefon',
      hosts: HostRepository(db),
      connect: ({required identity, required server, required deviceName, required keyFor}) =>
          signaling = FakeSignaling(
            identity: identity,
            hosts: [host],
            isReachable: isReachable,
            isEmpty: true,
          ),
    )..start();
    addTearDown(directory.dispose);
    service = PairingService(
      directory: directory,
      serverTimeout: const Duration(milliseconds: 200),
      approvalTimeout: const Duration(milliseconds: 500),
    );
  });

  PairingLink link({DevicePublicKey? key, PairingCode? code}) => PairingLink(
    server: testServer,
    code: code ?? FakeHost.pairingCode,
    hostKey: key ?? host.identity.publicKey,
  );

  Future<void> expectProblem(PairingTicket ticket, PairingProblem problem) async {
    await expectLater(
      service.pair(ticket, onStep: (_) {}),
      throwsA(isA<PairingException>().having((e) => e.problem, 'problem', problem)),
    );
    expect(await HostRepository(db).all(), isEmpty);
  }

  Matcher throwsProblem(PairingProblem problem) =>
      throwsA(isA<PairingException>().having((e) => e.problem, 'problem', problem));

  test('the QR code adds the PC and pins its key', () async {
    final steps = <PairingStep>[];
    final paired = await service.pair(PairingTicket.fromQr(link().encode()), onStep: steps.add);
    expect(paired.name, 'Dizüstü');
    expect(steps, [PairingStep.reachingServer, PairingStep.waitingForApproval]);
    final row = (await HostRepository(db).all()).single;
    expect(row.key, host.identity.publicKey);
    expect(row.server, testServer.toString());
    await settle();
    expect(directory.state.isHostOnline(row), isTrue);
  });

  test('typing the code works without the key', () async {
    final ticket = PairingTicket.typed(server: 'ard.example.ts.net', code: 'abcd efgh jkmn');
    expect(ticket.hostKey, isNull);
    expect((await service.pair(ticket, onStep: (_) {})).id, host.id);
  });

  test('a PC with another key than in the QR code is refused', () async {
    final other = await DeviceIdentity.generate();
    await expectProblem(
      PairingTicket.fromQr(link(key: other.publicKey).encode()),
      PairingProblem.notTrusted,
    );
  });

  test('an answer without knowledge of the code is refused', () async {
    // The relay swaps in its own key and invents a proof.
    final attacker = await DeviceIdentity.generate();
    directory.beginPairing(testServer);
    await settle();
    host.delay = const Duration(seconds: 5);
    final ticket = PairingTicket.typed(server: '$testServer', code: 'ABCDEFGHJKMN');
    final result = service.pair(ticket, onStep: (_) {});
    unawaited(result.then((_) {}, onError: (Object _) {}));
    await waitFor(() => signaling.sent.isNotEmpty);
    signaling.deliverPairing(
      await Envelope.signed(
        identity: attacker,
        type: SignalType.pairAccept,
        to: directory.identity.deviceId,
        payload: PairAccept(
          publicKey: attacker.publicKey,
          name: 'Dizüstü',
          proof: 'invented',
        ).toJson(),
      ),
    );
    await expectLater(result, throwsProblem(PairingProblem.notTrusted));
    expect(await HostRepository(db).all(), isEmpty);
  });

  test('each refusal has its own explanation', () async {
    final ticket = PairingTicket.fromQr(link().encode());
    for (final (code, problem) in [
      ('declined', PairingProblem.declined),
      ('expired', PairingProblem.expired),
      ('bad_proof', PairingProblem.badCode),
    ]) {
      host.pairingRejection = code;
      await expectProblem(ticket, problem);
    }
    await expectProblem(
      PairingTicket.typed(server: '$testServer', code: '000000000000'),
      PairingProblem.notFound,
    );
  });

  test('no server, and nobody who answers', () async {
    isReachable = false;
    await expectProblem(PairingTicket.fromQr(link().encode()), PairingProblem.unreachable);
    isReachable = true;
    host.delay = const Duration(seconds: 2);
    await expectProblem(PairingTicket.fromQr(link().encode()), PairingProblem.expired);
  });

  test('the connection is closed again when pairing fails', () async {
    host.pairingRejection = 'declined';
    await expectProblem(PairingTicket.fromQr(link().encode()), PairingProblem.declined);
    await settle();
    expect(directory.state.servers, isEmpty);
  });

  test('bad links, codes and addresses are refused before anything is sent', () {
    expect(
      () => PairingTicket.fromQr('https://example.com'),
      throwsProblem(PairingProblem.badLink),
    );
    expect(() => PairingTicket.fromQr('WIFI:S:ev;;'), throwsProblem(PairingProblem.badLink));
    expect(
      () => PairingTicket.typed(server: 'https://a.b', code: 'ABC'),
      throwsProblem(PairingProblem.badCode),
    );
    expect(
      () => PairingTicket.typed(server: '  ', code: 'ABCDEFGHJKMN'),
      throwsProblem(PairingProblem.badServer),
    );
    // Plain http is for the home network only.
    expect(
      () => PairingTicket.typed(server: 'http://example.com', code: 'ABCDEFGHJKMN'),
      throwsProblem(PairingProblem.insecureServer),
    );
    expect(
      PairingTicket.typed(server: 'http://192.168.1.20:8080', code: 'ABCDEFGHJKMN').server.port,
      8080,
    );
  });

  test('the fingerprint has the form the PC shows', () {
    expect(deviceFingerprint('3k7f9x2mp4qd0000aaaabbbb'), '3K7F-9X2M-P4QD');
  });

  group('typing the code', () {
    TextEditingValue type(String text) => const PairingCodeFormatter().formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );

    test('is forgiving and grouped', () {
      expect(type('abcdefgh').text, 'ABCD-EFGH');
      expect(type('o1ıİl').text, '0111-1');
      expect(type(' ab-cd ef.gh jk mn 99 ').text, 'ABCD-EFGH-JKMN');
      expect(type('abcde').selection.extentOffset, 6);
    });

    test('backspace also gets past a separator', () {
      const before = TextEditingValue(
        text: 'ABCD-EFGH',
        selection: TextSelection.collapsed(offset: 5),
      );
      const after = TextEditingValue(
        text: 'ABCDEFGH',
        selection: TextSelection.collapsed(offset: 4),
      );
      expect(const PairingCodeFormatter().formatEditUpdate(before, after).text, 'ABCE-FGH');
    });
  });
}
