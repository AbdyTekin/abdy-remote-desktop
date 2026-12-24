import 'dart:async';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';
import 'package:test/test.dart';

import '../tool/src/device_client.dart';
import 'support/fakes.dart';

/// A database that accepts every query and answers none until it is released.
class _HangingRepository extends FakeDeviceRepository {
  Completer<void>? _hang;

  void hang() => _hang = Completer();
  void release() {
    _hang?.complete();
    _hang = null;
  }

  @override
  Future<bool> register(DeviceRecord device, DateTime now) async {
    await _hang?.future;
    return super.register(device, now);
  }

  @override
  Future<bool> removePairing(String a, String b) async {
    await _hang?.future;
    return super.removePairing(a, b);
  }
}

void main() {
  late _HangingRepository repository;
  late HttpServer server;
  late Uri url;

  Future<void> start(ServerLimits limits) async {
    repository = _HangingRepository();
    final logger = Logger(write: (_) {});
    final hub = Hub(repository: repository, logger: logger, limits: limits);
    final sockets = SocketHandler(hub: hub, logger: logger, trustProxy: false, limits: limits);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(sockets.handle);
    url = Uri.parse('http://127.0.0.1:${server.port}');
    addTearDown(() async {
      repository.release();
      await hub.close();
      await server.close(force: true);
    });
  }

  Future<DeviceClient> login({DeviceKind kind = DeviceKind.client}) async {
    final client = await DeviceClient.login(url, await DeviceIdentity.generate(), kind: kind);
    addTearDown(client.close);
    return client;
  }

  test('does not cut a healthy connection', () async {
    await start(const ServerLimits(pingInterval: Duration(milliseconds: 200)));
    final host = await login(kind: DeviceKind.host);
    final phone = await login();
    await pairDevices(host: host, phone: phone);

    repository.hang();
    await host.send(kServerAddress, PairRevoke(phone.id));
    // Many missed pings later both connections are still there.
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(host.isClosed, isFalse);
    expect(phone.isClosed, isFalse);

    repository.release();
    await phone.next(SignalType.pairRevoked);
    await host.send(phone.id, const SessionRestart('x'));
    expect((await host.next(SignalType.relayError)).payload['code'], 'not_paired');
  });

  test('answers logins in time, however many wait', () async {
    await start(
      const ServerLimits(
        loginTimeout: Duration(milliseconds: 600),
        databasePatience: Duration(milliseconds: 200),
      ),
    );
    repository.hang();
    final watch = Stopwatch()..start();
    final codes = await Future.wait([
      for (var i = 0; i < 10; i++)
        () async {
          final client = await DeviceClient.open(url, await DeviceIdentity.generate());
          final challenge = await client.next(SignalType.authChallenge);
          await client.sendHello(challenge.reader.string('nonce'));
          return (await client.next(SignalType.authError)).payload['code'];
        }(),
    ]);
    expect(codes, everyElement('unavailable'));
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));

    repository.release();
    await login();
    // The refused logins must not come true afterwards.
    expect(repository.online, hasLength(1));
  });

  test('cuts a sender that fills the queue meanwhile', () async {
    await start(const ServerLimits(maxQueuedFrames: 20));
    final host = await login(kind: DeviceKind.host);
    repository.hang();
    await host.send(kServerAddress, const PairRevoke('nobody'));
    for (var i = 0; i < 30; i++) {
      await host.send('nobody', const SessionRestart('x'));
    }
    final watch = Stopwatch()..start();
    while (!host.isClosed && watch.elapsed < const Duration(seconds: 5)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(host.closeCode, WebSocketStatus.policyViolation);
  });

  test('a section that could not start in time never runs', () async {
    final lock = SerialLock();
    final blocker = Completer<void>();
    unawaited(lock.run(() => blocker.future));
    var ran = false;
    await expectLater(
      lock.run(() async => ran = true, patience: const Duration(milliseconds: 20)),
      throwsA(isA<TimeoutException>()),
    );
    blocker.complete();
    expect(await lock.run(() async => 'next'), 'next');
    expect(ran, isFalse);
  });
}
