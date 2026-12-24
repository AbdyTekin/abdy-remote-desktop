import 'dart:convert';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';

Matcher throwsCode(String code) =>
    throwsA(isA<ProtocolException>().having((e) => e.code, 'code', code));

void main() {
  late DeviceIdentity phone;
  late DeviceIdentity host;
  final now = DateTime.utc(2026, 12, 24, 12);

  setUpAll(() async {
    phone = await DeviceIdentity.generate();
    host = await DeviceIdentity.generate();
  });

  Future<Envelope> offer({Map<String, Object?>? payload, DateTime? at}) => Envelope.signed(
    identity: host,
    type: SignalType.sessionOffer,
    to: phone.deviceId,
    payload: payload ?? {'sessionId': 's1', 'sdp': 'a=fingerprint:sha-256 AA'},
    now: at ?? now,
  );

  EnvelopeVerifier verifier({DateTime? notBefore, DateTime Function()? clock}) => EnvelopeVerifier(
    selfAddress: phone.deviceId,
    keyFor: (id) => id == host.deviceId ? host.publicKey : null,
    replayGuard: ReplayGuard(notBefore: notBefore, clock: clock ?? () => now),
  );

  test('round trip keeps every field and verifies', () async {
    final sent = await offer(
      payload: {
        'b': 1,
        'a': 'ğüşıİöç',
        'c': 1.5,
        'd': [true, null],
      },
    );
    final received = Envelope.decode(sent.encode());
    expect(received.encode(), sent.encode());
    await verifier().verify(received);
  });

  test('key order in transit does not break the signature', () async {
    final sent = await offer(payload: {'z': 1, 'a': 2});
    final json = jsonDecode(sent.encode()) as Map<String, Object?>;
    final reordered = {for (final key in json.keys.toList().reversed) key: json[key]};
    await verifier().verify(Envelope.decode(jsonEncode(reordered)));
  });

  test('a relay that swaps the DTLS fingerprint is detected', () async {
    final tampered = (await offer()).encode().replaceFirst('AA', 'BB');
    await expectLater(verifier().verify(Envelope.decode(tampered)), throwsCode('bad_signature'));
  });

  test('changing any header field breaks the signature', () async {
    final json = jsonDecode((await offer()).encode()) as Map<String, Object?>;
    for (final change in <String, Object?>{
      'type': 'session.answer',
      'id': 'other',
      'ts': now.millisecondsSinceEpoch + 1,
    }.entries) {
      final envelope = Envelope.decode(jsonEncode({...json, change.key: change.value}));
      await expectLater(verifier().verify(envelope), throwsCode('bad_signature'));
    }
  });

  test('a key that does not match the sender ID is refused', () async {
    final envelope = await offer();
    await expectLater(envelope.verifySignature(phone.publicKey), throwsCode('wrong_key'));
  });

  test('unknown senders and other recipients are refused', () async {
    final stranger = await DeviceIdentity.generate();
    final fromStranger = await Envelope.signed(
      identity: stranger,
      type: SignalType.sessionRequest,
      to: phone.deviceId,
      payload: {},
      now: now,
    );
    await expectLater(verifier().verify(fromStranger), throwsCode('unknown_sender'));

    final toOther = await Envelope.signed(
      identity: host,
      type: SignalType.sessionOffer,
      to: host.deviceId,
      payload: {},
      now: now,
    );
    await expectLater(verifier().verify(toOther), throwsCode('wrong_recipient'));
  });

  test('an unsigned server notice never passes as a device message', () async {
    final notice = Envelope.fromServer(
      type: SignalType.sessionRequest,
      to: phone.deviceId,
      payload: {},
    );
    await expectLater(verifier().verify(notice), throwsCode('unknown_sender'));
  });

  test('a replayed message is refused', () async {
    final envelope = await offer();
    final check = verifier();
    await check.verify(envelope);
    await expectLater(check.verify(envelope), throwsCode('replayed_message'));
  });

  test('old and future messages are refused', () async {
    for (final shift in [const Duration(seconds: 121), const Duration(seconds: -121)]) {
      final envelope = await offer(at: now.add(shift));
      await expectLater(verifier().verify(envelope), throwsCode('stale_message'));
    }
  });

  test('a message from the future stays blocked until it expires by itself', () async {
    var time = now;
    final guard = ReplayGuard(clock: () => time);
    final ts = now.add(const Duration(seconds: 100)).millisecondsSinceEpoch;
    guard.check('a', ts);
    time = now.add(const Duration(seconds: 200));
    expect(() => guard.check('a', ts), throwsCode('replayed_message'));
  });

  group('when the clock is set back', () {
    late DateTime time;
    late ReplayGuard guard;
    int at(int seconds) => now.add(Duration(seconds: seconds)).millisecondsSinceEpoch;

    setUp(() {
      time = now;
      guard = ReplayGuard(notBefore: now, clock: () => time);
    });

    test('to before the start, new messages are accepted', () {
      time = now.subtract(const Duration(hours: 3));
      guard.check('a', time.millisecondsSinceEpoch);
      expect(guard.notBefore!.isAfter(time), isFalse);
    });

    test('to before the start, earlier messages are still refused', () {
      time = now.subtract(const Duration(hours: 3));
      expect(
        () => guard.check('old', time.millisecondsSinceEpoch - 60000),
        throwsCode('stale_message'),
      );
    });

    test('a message that had expired can not be delivered again', () {
      guard.check('a', at(0));
      time = now.add(const Duration(seconds: 200));
      guard.check('b', at(200));
      time = now.add(const Duration(seconds: 100));
      expect(() => guard.check('a', at(0)), throwsCode('replayed_message'));
      time = now.subtract(const Duration(seconds: 60));
      expect(() => guard.check('a', at(0)), throwsCode('replayed_message'));
    });

    test('forgets old messages in the end', () {
      for (var i = 0; i < 10000; i++) {
        time = now.add(Duration(seconds: i));
        guard.check('$i', at(i));
      }
      expect(guard.rememberedCount, lessThan(5000));
    });
  });

  test('messages from before a restart are refused', () async {
    final envelope = await offer(at: now.subtract(const Duration(seconds: 5)));
    await expectLater(verifier(notBefore: now).verify(envelope), throwsCode('stale_message'));
  });

  test('other protocol versions and malformed text are refused', () async {
    final json = jsonDecode((await offer()).encode()) as Map<String, Object?>;
    expect(() => Envelope.decode(jsonEncode({...json, 'v': 2})), throwsCode('unsupported_version'));
    expect(() => Envelope.decode('nope'), throwsCode('bad_json'));
    expect(() => Envelope.decode('[]'), throwsCode('bad_json'));
    expect(() => Envelope.decode(jsonEncode({...json, 'to': 5})), throwsCode('bad_field'));
    expect(() => Envelope.decode('x' * 300000), throwsCode('too_large'));
  });

  test('identity survives storage and IDs are bound to keys', () async {
    final restored = await DeviceIdentity.fromSeed(phone.seed);
    expect(restored.deviceId, phone.deviceId);
    expect(isDeviceId(phone.deviceId), isTrue);
    expect(isDeviceId('server'), isFalse);
    expect(DevicePublicKey.fromBase64(phone.publicKey.base64), phone.publicKey);
    expect(() => DevicePublicKey.fromBase64('AAAA'), throwsCode('bad_key'));
  });
}
