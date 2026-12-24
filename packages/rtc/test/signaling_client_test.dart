// The fake socket lives as long as its test.
// ignore_for_file: close_sinks

import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// In-memory stand-in for the server's end of the socket.
class FakeSocket extends StreamChannelMixin<Object?> implements WebSocketChannel {
  final StreamController<Object?> incoming = StreamController();
  final StreamController<Object?> outgoing = StreamController();
  late final StreamQueue sent = StreamQueue(outgoing.stream);

  @override
  Stream<Object?> get stream => incoming.stream;

  @override
  late final WebSocketSink sink = _FakeSink(outgoing);

  @override
  Future<void> get ready => Future.value();

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;
}

class StreamQueue {
  StreamQueue(Stream<Object?> stream) : _iterator = StreamIterator(stream);

  final StreamIterator<Object?> _iterator;

  Future<Envelope> next() async {
    await _iterator.moveNext();
    return Envelope.decode(_iterator.current! as String);
  }
}

class _FakeSink implements WebSocketSink {
  _FakeSink(this._controller);

  final StreamController<Object?> _controller;

  @override
  void add(Object? data) => _controller.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<Object?> stream) async {}

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}

  @override
  Future<void> get done => _controller.done;
}

void main() {
  late DeviceIdentity phone;
  late DeviceIdentity host;
  late FakeSocket socket;
  late SignalingClient client;

  setUp(() async {
    phone = await DeviceIdentity.generate();
    host = await DeviceIdentity.generate();
    socket = FakeSocket();
    client = SignalingClient(
      identity: phone,
      server: Uri.parse('https://ard.example.ts.net'),
      deviceName: 'Telefon',
      kind: DeviceKind.client,
      appVersion: '1.0.0',
      keyFor: (id) => id == host.deviceId ? host.publicKey : null,
      connect: (uri) {
        expect(uri.toString(), 'wss://ard.example.ts.net/ws');
        return socket;
      },
    );
  });

  tearDown(() => client.dispose());

  void serverSays(String type, Map<String, Object?> payload) => socket.incoming.add(
    Envelope.fromServer(type: type, to: phone.deviceId, payload: payload).encode(),
  );

  Future<void> login() async {
    client.start();
    serverSays(SignalType.authChallenge, {'nonce': 'n1'});
    final hello = await socket.sent.next();
    await hello.verifySignature(phone.publicKey);
    expect(AuthHello.fromJson(hello.reader).nonce, 'n1');
    final online = client.statuses.firstWhere((s) => s == SignalingStatus.online);
    serverSays(SignalType.authOk, {});
    await online;
  }

  test('answers the challenge and goes online', () async {
    await expectLater(
      client.send(host.deviceId, const SessionRestart('s')),
      throwsA(isA<ProtocolException>().having((e) => e.code, 'code', 'offline')),
    );
    await login();
    await client.send(host.deviceId, const SessionRestart('s'));
    final sent = await socket.sent.next();
    expect(sent.to, host.deviceId);
    await sent.verifySignature(phone.publicKey);
  });

  test('only genuine messages from paired devices get through, in order', () async {
    await login();
    final received = <String>[];
    client.messages.listen((e) => received.add(e.reader.string('sessionId')));
    Future<Envelope> from(DeviceIdentity sender, String session) => Envelope.signed(
      identity: sender,
      type: SignalType.sessionRestart,
      to: phone.deviceId,
      payload: {'sessionId': session},
    );
    final stranger = await DeviceIdentity.generate();
    final first = await from(host, 'one');
    socket.incoming
      ..add(first.encode())
      ..add(first.encode())
      ..add((await from(stranger, 'evil')).encode())
      ..add((await from(host, 'two')).encode().replaceFirst('two', 'bad'))
      ..add('garbage')
      ..add((await from(host, 'three')).encode());
    // The relay itself can't give orders either.
    serverSays(SignalType.sessionRequest, {'sessionId': 'server'});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(received, ['one', 'three']);
  });

  test('presence, errors and revocations are delivered', () async {
    await login();
    final presence = client.presence.first;
    final error = client.relayErrors.first;
    final revoked = client.revocations.first;
    serverSays(SignalType.presence, const PresenceUpdate([], full: true).toJson());
    serverSays(SignalType.relayError, const RelayError(ref: 'r', code: 'offline').toJson());
    serverSays(SignalType.pairRevoked, PairRevoke(host.deviceId).toJson());
    expect((await presence).full, isTrue);
    expect((await error).code, 'offline');
    expect(await revoked, host.deviceId);
  });

  test('a lost connection is reported and retried', () async {
    await login();
    final offline = client.statuses.firstWhere((s) => s == SignalingStatus.offline);
    await socket.incoming.close();
    await offline;
    expect(client.lastError, 'disconnected');
    socket = FakeSocket();
    final connecting = client.statuses.firstWhere((s) => s == SignalingStatus.connecting);
    await connecting.timeout(const Duration(seconds: 3));
  });
}
