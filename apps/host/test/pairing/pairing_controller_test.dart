import 'dart:async';

import 'package:ard_host/src/core/app_log.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/pairing/pairing_controller.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DeviceIdentity host;
  late DeviceIdentity phone;
  late DateTime now;
  late bool online;
  late List<(String to, SignalPayload payload)> sent;
  late List<PairedDevice> stored;
  late List<String> undone;
  late AppLog log;
  late PairingController pairing;
  late String lastMessageId;
  late bool sessionRunning;
  Completer<void>? serverDelay;

  setUp(() async {
    host = await DeviceIdentity.generate();
    phone = await DeviceIdentity.generate();
    now = DateTime(2026, 12, 24, 12);
    online = true;
    sessionRunning = false;
    serverDelay = null;
    sent = [];
    stored = [];
    undone = [];
    log = AppLog();
    pairing = PairingController(
      identity: host,
      log: log,
      clock: () => now,
      config: () => HostConfig(
        deviceName: 'Dizüstü',
        server: Uri.parse('https://ard.example.ts.net'),
        devices: stored,
      ),
      onPaired: stored.add,
      onPairingUndone: undone.add,
      isSessionRunning: () => sessionRunning,
      unnamed: () => 'Adsız telefon',
      send: (to, payload) async {
        if (payload is PairOpen) await serverDelay?.future;
        if (!online) throw const ProtocolException('offline');
        sent.add((to, payload));
        final envelope = await Envelope.signed(
          identity: host,
          type: payload.type,
          to: to,
          payload: payload.toJson(),
        );
        lastMessageId = envelope.id;
        return envelope;
      },
    );
  });

  tearDown(() => pairing.dispose());

  Future<PairingCode> open() async {
    await pairing.start();
    return (pairing.value as PairingWaiting).code;
  }

  Future<Envelope> request(PairingCode code, {PairingCode? proofCode}) => Envelope.signed(
    identity: phone,
    type: SignalType.pairRequest,
    to: code.address,
    payload: PairRequest(
      publicKey: phone.publicKey,
      name: 'Telefon',
      proof: (proofCode ?? code).requestProof(client: phone.publicKey, clientName: 'Telefon'),
    ).toJson(),
  );

  List<String> rejections() => [
    for (final (_, payload) in sent)
      if (payload is PairReject) payload.code,
  ];

  test('stores the phone only after the owner approved it', () async {
    final code = await open();
    expect((sent.single.$2 as PairOpen).lookup, code.lookup);
    await pairing.handle(await request(code));
    final approval = pairing.value as PairingApproval;
    expect(approval.name, 'Telefon');
    expect(approval.fingerprint, deviceFingerprint(phone.publicKey));
    expect(stored, isEmpty);

    await pairing.approve();
    expect(stored.single.publicKey, phone.publicKey);
    expect(stored.single.server, 'https://ard.example.ts.net');
    expect(pairing.value, isA<PairingDone>());

    // The phone can verify the answer with the key from the QR code.
    final accept = sent.last.$2 as PairAccept;
    final envelope = await Envelope.signed(
      identity: host,
      type: accept.type,
      to: phone.deviceId,
      payload: accept.toJson(),
    );
    final verified = await verifyPairAccept(
      envelope,
      code: code,
      client: phone.publicKey,
      hostKey: host.publicKey,
    );
    expect(verified.name, 'Dizüstü');
  });

  test('a declined phone is not stored', () async {
    final code = await open();
    await pairing.handle(await request(code));
    await pairing.decline();
    expect(stored, isEmpty);
    expect(rejections(), ['declined']);
    expect(pairing.value, isA<PairingIdle>());
    await pairing.approve();
    expect(stored, isEmpty);
  });

  test('approving without a request does nothing', () async {
    await pairing.approve();
    await open();
    await pairing.approve();
    expect(stored, isEmpty);
  });

  test('refuses an expired code', () async {
    final code = await open();
    now = now.add(kPairingLifetime);
    await pairing.handle(await request(code));
    expect(rejections(), ['expired']);
    expect(pairing.value, isNot(isA<PairingApproval>()));
  });

  test('refuses an approval that comes too late', () async {
    final code = await open();
    await pairing.handle(await request(code));
    now = now.add(PairingController.approvalTime);
    await pairing.approve();
    expect(stored, isEmpty);
    expect(rejections(), ['expired']);
  });

  test('a code works once', () async {
    final code = await open();
    await pairing.handle(await request(code));
    await pairing.handle(await request(code));
    expect(rejections(), ['expired']);
    await pairing.approve();
    await pairing.handle(await request(code));
    expect(rejections(), ['expired', 'expired']);
    expect(stored, hasLength(1));
  });

  test('two requests at the same moment give one approval', () async {
    final code = await open();
    final first = await request(code);
    final second = await request(code);
    await Future.wait([pairing.handle(first), pairing.handle(second)]);
    expect(pairing.value, isA<PairingApproval>());
    expect(rejections(), ['expired']);
  });

  test('a wrong proof burns the code', () async {
    final code = await open();
    await pairing.handle(await request(code, proofCode: PairingCode.generate()));
    expect(rejections(), ['bad_proof']);
    expect((pairing.value as PairingFailed).failure, PairingFailure.badProof);
    await pairing.handle(await request(code));
    expect(rejections(), ['bad_proof', 'expired']);
    expect(stored, isEmpty);
  });

  test('closing the dialog refuses a waiting phone and frees the code', () async {
    final code = await open();
    await pairing.cancel();
    expect((sent.last.$2 as PairClose).lookup, code.lookup);
    final next = await open();
    await pairing.handle(await request(next));
    await pairing.cancel();
    expect(rejections(), ['declined']);
    expect(stored, isEmpty);
  });

  test('closing the window while the server opens the code leaves none behind', () async {
    serverDelay = Completer();
    final opening = pairing.start();
    await pairing.cancel();
    serverDelay!.complete();
    await opening;
    expect(pairing.value, isA<PairingIdle>());
    expect(sent.map((message) => message.$2), [isA<PairOpen>(), isA<PairClose>()]);
  });

  test('a connected phone can not start pairing', () async {
    sessionRunning = true;
    await pairing.start();
    expect((pairing.value as PairingFailed).failure, PairingFailure.sessionRunning);
    expect(sent, isEmpty);
    sessionRunning = false;
    await open();
  });

  test('a connected phone can not approve another one', () async {
    final code = await open();
    sessionRunning = true;
    await pairing.handle(await request(code));
    await pairing.approve();
    expect(stored, isEmpty);
    expect(pairing.value, isA<PairingApproval>());
    sessionRunning = false;
    await pairing.approve();
    expect(stored, hasLength(1));
  });

  test('a finished pairing leaves no timer behind', () {
    fakeAsync((async) {
      // Answers as soon as the state changes, like a listener without a person.
      void answer() {
        if (pairing.value is PairingApproval) unawaited(pairing.approve());
      }

      pairing.addListener(answer);
      late PairingCode code;
      unawaited(open().then((value) => code = value));
      async.flushMicrotasks();
      final pending = request(code);
      late Envelope envelope;
      unawaited(pending.then((value) => envelope = value));
      async.flushMicrotasks();
      unawaited(pairing.handle(envelope));
      async.flushMicrotasks();
      expect(pairing.value, isA<PairingDone>());
      expect(async.pendingTimers, isEmpty);
      async.elapse(const Duration(minutes: 5));
      expect(pairing.value, isA<PairingDone>());
      expect(log.entries.map((entry) => entry.code), ['paired']);
      pairing.removeListener(answer);
    });
  });

  test('needs the server', () async {
    online = false;
    await pairing.start();
    expect((pairing.value as PairingFailed).failure, PairingFailure.offline);
  });

  test('starting twice keeps the code that is on the screen', () async {
    final code = await open();
    await pairing.start();
    expect((pairing.value as PairingWaiting).code, same(code));
  });

  test('forgets the phone again when the approval was not delivered', () async {
    final code = await open();
    await pairing.handle(await request(code));
    await pairing.approve();
    pairing.handleRelayError(const RelayError(ref: 'something else', code: 'offline'));
    expect(undone, isEmpty);
    pairing.handleRelayError(RelayError(ref: lastMessageId, code: 'offline'));
    expect(undone, [phone.deviceId]);
    expect((pairing.value as PairingFailed).failure, PairingFailure.phoneLeft);
  });

  test('a phone can not disguise the question with its name', () {
    String clean(String name) => readableDeviceName(name, unnamed: 'Adsız telefon');
    expect(clean('Galaxy S26'), 'Galaxy S26');
    expect(clean(' Tele\u202Efon\n\n\nx '), 'Tele fon x');
    // Nothing to see: controls, direction marks, fillers, a braille blank and tags.
    for (final blank in [
      '',
      ' \u00a0\u3000',
      '\u200b\u2066',
      '\u061c\u061c',
      '\u3164\uffa0',
      '\u2800\u2800',
      '\u00ad\u034f',
      '\ufeff\ufe0f',
      '\u{e0041}\u{e0042}',
      '\ud800',
    ]) {
      expect(clean(blank), 'Adsız telefon', reason: '${blank.runes}');
    }
    expect(clean('Ali\u3164\u3164\u3164nin'), 'Ali nin');
    expect(clean('Телефон 电话 🙂'), 'Телефон 电话 🙂');
  });

  test('never logs the code or the name', () async {
    final code = await open();
    await pairing.handle(await request(code));
    await pairing.approve();
    final text = log.entries.map((e) => '${e.area} ${e.code}').join('\n');
    expect(text, isNot(contains(code.value)));
    expect(text, isNot(contains('Telefon')));
  });
}
