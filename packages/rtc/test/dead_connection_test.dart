// The fake server lives as long as its test.
// ignore_for_file: close_sinks

import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

/// A server that logs every device in, behind a proxy that can swallow all traffic without
/// closing anything, like a network that is gone.
class _Network {
  _Network._(this._server, this._proxy);

  static Future<_Network> start(String deviceId) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final network = _Network._(server, await ServerSocket.bind(InternetAddress.loopbackIPv4, 0));
    server.listen((request) async {
      network.logins++;
      final socket = network.latest = await WebSocketTransformer.upgrade(request);
      void say(String type, Map<String, Object?> payload) =>
          socket.add(Envelope.fromServer(type: type, to: deviceId, payload: payload).encode());
      say(SignalType.authChallenge, {'nonce': 'n'});
      socket.listen((_) => say(SignalType.authOk, {}), onError: (_) {});
    });
    network._proxy.listen((client) async {
      final target = await Socket.connect(InternetAddress.loopbackIPv4, server.port);
      network._sockets.addAll([client, target]);
      // Dead connections stay dead, also when new ones work again.
      final generation = network._generation;
      void pipe(Socket from, Socket to) => from.listen(
        (data) {
          if (!network.isDown && generation == network._generation) to.add(data);
        },
        onError: (_) {},
        onDone: () {},
      );
      pipe(client, target);
      pipe(target, client);
    });
    return network;
  }

  final HttpServer _server;
  final ServerSocket _proxy;
  final List<Socket> _sockets = [];
  int _generation = 0;
  int logins = 0;
  late WebSocket latest;
  bool isDown = false;

  Uri get url => Uri.parse('http://127.0.0.1:${_proxy.port}');

  void goDown() {
    isDown = true;
    _generation++;
  }

  Future<void> close() async {
    for (final socket in _sockets) {
      socket.destroy();
    }
    await _proxy.close();
    await _server.close(force: true);
  }
}

void main() {
  late _Network network;
  late SignalingClient client;

  Future<void> login({required Duration pingInterval}) async {
    final identity = await DeviceIdentity.generate();
    network = await _Network.start(identity.deviceId);
    client = SignalingClient(
      identity: identity,
      server: network.url,
      deviceName: 'Test',
      kind: DeviceKind.host,
      appVersion: '1.0.0',
      keyFor: (_) => null,
      pingInterval: pingInterval,
    );
    addTearDown(() async {
      await client.dispose();
      await network.close();
    });
    final online = client.statuses.firstWhere((s) => s == SignalingStatus.online);
    client.start();
    await online;
  }

  Future<void> reaches(SignalingStatus status, Duration limit) async {
    if (client.status == status) return;
    await client.statuses.firstWhere((s) => s == status).timeout(limit);
  }

  test('a silently dead connection is noticed and replaced', () async {
    await login(pingInterval: const Duration(milliseconds: 500));
    network.goDown();
    // Two pings and the five seconds dart:io waits for the goodbye of the other side.
    await reaches(SignalingStatus.offline, const Duration(seconds: 10));
    network.isDown = false;
    await reaches(SignalingStatus.online, const Duration(seconds: 25));
    expect(network.logins, greaterThan(1));
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('reconnect replaces a dead connection that still looks alive', () async {
    await login(pingInterval: const Duration(minutes: 1));
    network
      ..goDown()
      ..isDown = false;
    client.retryNow();
    expect(client.status, SignalingStatus.online, reason: 'retryNow only shortens a wait');

    client.reconnect();
    expect(client.status, SignalingStatus.connecting);
    await reaches(SignalingStatus.online, const Duration(seconds: 5));
    expect(network.logins, 2);
  });

  test('the default finds a dead connection within 15 seconds', () {
    const closing = Duration(seconds: 5);
    expect(
      SignalingClient.defaultPingInterval * 2 + closing,
      lessThanOrEqualTo(const Duration(seconds: 15)),
    );
  });

  test('a frame that no message needs ends the connection', () async {
    await login(pingInterval: const Duration(minutes: 1));
    network.latest.add('x' * (700 * 1024));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(client.status, SignalingStatus.online, reason: 'refused, but not worth a reconnect');
    network.latest.add('x' * (800 * 1024));
    await reaches(SignalingStatus.offline, const Duration(seconds: 5));
  });

  test('reconnect does nothing before start and after stop', () async {
    await login(pingInterval: const Duration(minutes: 1));
    await client.stop();
    client.reconnect();
    expect(client.status, SignalingStatus.offline);
  });
}
