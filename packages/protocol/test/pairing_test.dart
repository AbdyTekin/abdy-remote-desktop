import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';

import 'envelope_test.dart' show throwsCode;

void main() {
  late DeviceIdentity host;
  late DeviceIdentity phone;

  setUpAll(() async {
    host = await DeviceIdentity.generate();
    phone = await DeviceIdentity.generate();
  });

  test('QR link round trip', () {
    final link = PairingLink(
      server: parseServerUrl('https://ard.example.ts.net'),
      code: PairingCode.generate(),
      hostKey: host.publicKey,
    );
    final parsed = PairingLink.parse(link.encode());
    expect(parsed.server, link.server);
    expect(parsed.code.value, link.code.value);
    expect(parsed.hostKey, host.publicKey);
  });

  test('foreign and broken QR codes are refused', () {
    expect(() => PairingLink.parse('https://example.com'), throwsCode('bad_link'));
    expect(() => PairingLink.parse('ard://pair?v=9'), throwsCode('unsupported_version'));
    expect(() => PairingLink.parse('ard://pair?v=1&s=x&c=1&k='), throwsCode('bad_code'));
  });

  test('typed codes tolerate case, separators, look-alikes and Turkish I', () {
    final code = PairingCode.parse('10AB-CDEF-GHJK');
    for (final typed in ['10abcdefghjk', 'lO ab cd ef gh jk', 'ıoab-cdef-ghjk', 'İ0ABCDEFGHJK']) {
      expect(PairingCode.parse(typed).value, code.value);
    }
    expect(PairingCode.parse(code.display).value, code.value);
    expect(() => PairingCode.parse('ABC'), throwsCode('bad_code'));
    expect(() => PairingCode.parse('10AB-CDEF-GHJ!'), throwsCode('bad_code'));
  });

  test('codes are random and the lookup does not contain the code', () {
    final codes = {for (var i = 0; i < 200; i++) PairingCode.generate().value};
    expect(codes, hasLength(200));
    final code = PairingCode.generate();
    expect(code.lookup, isNot(contains(code.value)));
    expect(code.toString(), isNot(contains(code.value)));
  });

  test('a proof only fits its own code, key and name', () {
    final code = PairingCode.generate();
    final proof = code.requestProof(client: phone.publicKey, clientName: 'Telefon');
    expect(proof, code.requestProof(client: phone.publicKey, clientName: 'Telefon'));
    // A relay that swaps in its own key can't produce the matching proof.
    expect(proof, isNot(code.requestProof(client: host.publicKey, clientName: 'Telefon')));
    expect(proof, isNot(code.requestProof(client: phone.publicKey, clientName: 'Laptop')));
    expect(
      proof,
      isNot(PairingCode.generate().requestProof(client: phone.publicKey, clientName: 'Telefon')),
    );
    final accept = code.acceptProof(host: host.publicKey, client: phone.publicKey, hostName: 'PC');
    expect(
      accept,
      isNot(code.acceptProof(host: phone.publicKey, client: phone.publicKey, hostName: 'PC')),
    );
  });

  group('pairing handshake', () {
    late PairingCode code;
    setUp(() => code = PairingCode.generate());

    Future<Envelope> request({DeviceIdentity? signer, String? proof}) => Envelope.signed(
      identity: signer ?? phone,
      type: SignalType.pairRequest,
      to: code.address,
      payload: PairRequest(
        publicKey: phone.publicKey,
        name: 'Telefon',
        proof: proof ?? code.requestProof(client: phone.publicKey, clientName: 'Telefon'),
      ).toJson(),
    );

    Future<Envelope> accept(DeviceIdentity by, {String? proof}) => Envelope.signed(
      identity: by,
      type: SignalType.pairAccept,
      to: phone.deviceId,
      payload: PairAccept(
        publicKey: by.publicKey,
        name: 'PC',
        proof:
            proof ?? code.acceptProof(host: by.publicKey, client: phone.publicKey, hostName: 'PC'),
      ).toJson(),
    );

    test('both sides accept a genuine exchange', () async {
      expect((await verifyPairRequest(await request(), code)).name, 'Telefon');
      final answer = await accept(host);
      for (final key in [host.publicKey, null]) {
        final result = await verifyPairAccept(
          answer,
          code: code,
          client: phone.publicKey,
          hostKey: key,
        );
        expect(result.publicKey, host.publicKey);
      }
    });

    test('a request without the code or signed by another key is refused', () async {
      await expectLater(
        verifyPairRequest(await request(proof: 'x' * 43), code),
        throwsCode('bad_proof'),
      );
      await expectLater(
        verifyPairRequest(await request(signer: host), code),
        throwsCode('wrong_key'),
      );
      await expectLater(
        verifyPairRequest(await request(), PairingCode.generate()),
        throwsCode('wrong_recipient'),
      );
    });

    test('a relay can not answer in place of the host', () async {
      final relay = await DeviceIdentity.generate();
      // With a QR code the pinned key exposes it, even if it somehow knew the code.
      await expectLater(
        verifyPairAccept(
          await accept(relay),
          code: code,
          client: phone.publicKey,
          hostKey: host.publicKey,
        ),
        throwsCode('wrong_key'),
      );
      // With a typed code the missing proof exposes it.
      await expectLater(
        verifyPairAccept(
          await accept(relay, proof: 'x' * 43),
          code: code,
          client: phone.publicKey,
        ),
        throwsCode('bad_proof'),
      );
    });
  });

  test('constant time comparison', () {
    expect(constantTimeEquals('abc', 'abc'), isTrue);
    expect(constantTimeEquals('abc', 'abd'), isFalse);
    expect(constantTimeEquals('abc', 'ab'), isFalse);
  });

  test('server addresses', () {
    expect(parseServerUrl('ard.example.ts.net').toString(), 'https://ard.example.ts.net');
    expect(parseServerUrl(' http://10.0.2.2:8080/x?y ').toString(), 'http://10.0.2.2:8080');
    for (final bad in ['', 'ftp://a', 'https://', 'https://user:pw@host']) {
      expect(() => parseServerUrl(bad), throwsCode('bad_server'), reason: bad);
    }
  });
}
