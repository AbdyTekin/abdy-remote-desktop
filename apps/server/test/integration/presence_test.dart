import 'dart:async';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';

import '../support/harness.dart';

/// A cable that can be cut: afterwards the sockets stay open but nothing gets through,
/// like a laptop that loses its Wi-Fi.
class CuttableProxy {
  CuttableProxy._(this._listener, int target) {
    _listener.listen((near) async {
      final far = await Socket.connect(InternetAddress.loopbackIPv4, target);
      _sockets.addAll([near, far]);
      _pipe(near, far);
      _pipe(far, near);
    });
  }

  static Future<CuttableProxy> start(int target) async =>
      CuttableProxy._(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), target);

  final ServerSocket _listener;
  final List<Socket> _sockets = [];
  bool _cut = false;

  Uri get url => Uri.parse('http://127.0.0.1:${_listener.port}');

  void cut() => _cut = true;

  void _pipe(Socket from, Socket to) => from.listen(
    (data) {
      if (!_cut) to.add(data);
    },
    onError: (Object _) {},
    onDone: () {
      if (!_cut) to.destroy();
    },
  );

  Future<void> close() async {
    for (final socket in _sockets) {
      socket.destroy();
    }
    await _listener.close();
  }
}

void main() {
  group('presence', () {
    late TestServer server;

    setUp(() async => server = await TestServer.start());
    tearDown(() => server.dispose());

    test('a disconnect shows at once, with the time it happened', () async {
      final host = await server.host();
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      await host.close();
      final update = await phone.nextPresence(timeout: const Duration(seconds: 1));
      expect(update.full, isFalse);
      expect(update.peers.single.online, isFalse);
      final age = DateTime.now().difference(update.peers.single.lastSeen!);
      expect(age.inSeconds, lessThan(5));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final rows = await server.query('SELECT device_id FROM presence WHERE online');
      expect(rows.map((row) => row[0]), [phone.id]);
    });

    test('a host that vanishes shows offline within 10 seconds (FR-03)', () async {
      final proxy = await CuttableProxy.start(server.url.port);
      addTearDown(proxy.close);
      final host = await DeviceClient.login(
        proxy.url,
        await DeviceIdentity.generate(),
        kind: DeviceKind.host,
      );
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      // Longer than two ping intervals: a living connection stays up.
      await Future<void>.delayed(const Duration(seconds: 9));
      expect(phone.pendingTypes, isEmpty);

      proxy.cut();
      final watch = Stopwatch()..start();
      final update = await phone.nextPresence(timeout: const Duration(seconds: 10));
      expect(update.peers.single.online, isFalse);
      printOnFailure('noticed after ${watch.elapsed}');
    }, timeout: const Timeout(Duration(seconds: 40)));

    test('a second connection replaces the first without an offline notice', () async {
      final host = await server.host();
      final phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      final again = await server.host(identity: host.identity);
      await host.waitClosed();
      final update = await phone.nextPresence();
      expect(update.peers.single.online, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(phone.pendingTypes, isEmpty);
      await phone.send(host.id, const SessionRestart('s'));
      await again.next(SignalType.sessionRestart);
    });

    test('stale online flags are cleared when the server starts', () async {
      final host = await server.host();
      await server.query('SELECT 1');
      expect(await server.query('SELECT 1 FROM presence WHERE online'), hasLength(1));
      // Simulates a crash: the flag is set although nobody is connected afterwards.
      await host.close();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await server.query('UPDATE presence SET online = true');
      await server.restart();
      expect(await server.query('SELECT 1 FROM presence WHERE online'), isEmpty);
    });
  }, skip: needsDatabase);
}
