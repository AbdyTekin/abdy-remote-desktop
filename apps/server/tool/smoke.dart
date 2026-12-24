// Checks a running server from the outside: health, login, pairing, relaying and REST.
//
//   dart run apps/server/tool/smoke.dart https://ard.<tailnet>.ts.net
import 'dart:convert';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:crypto/crypto.dart';

import 'src/device_client.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('usage: dart run apps/server/tool/smoke.dart <server url>');
    exit(64);
  }
  final server = parseServerUrl(arguments.single);
  try {
    await _check(server);
    stdout.writeln('OK');
  } on Object catch (error) {
    stderr.writeln('FAILED: $error');
    exit(1);
  }
}

Future<void> _check(Uri server) async {
  final watch = Stopwatch()..start();
  void step(String text) =>
      stdout.writeln('${'${watch.elapsedMilliseconds}'.padLeft(5)} ms  $text');

  // Fixed test identities, so repeated runs don't fill the database with devices. They are
  // only ever paired with each other, and only while this runs.
  final phoneKey = await _identity('phone');
  final hostKey = await _identity('host');
  final rest = RestClient(server, phoneKey);

  final (status, health) = await rest.call('GET', '/health', headers: const {});
  _expect(status == 200, 'health answered $status');
  step('health: ${health.string('status')}, version ${health.string('version')}');

  final host = await DeviceClient.login(server, hostKey, kind: DeviceKind.host, name: 'Smoke host');
  final phone = await DeviceClient.login(server, phoneKey, name: 'Smoke phone');
  step('two devices logged in');

  await pairDevices(host: host, phone: phone);
  step('paired');

  await host.send(phone.id, const SessionDescription.offer(sessionId: 's', sdp: 'offer'));
  await (await phone.next(SignalType.sessionOffer)).verifySignature(hostKey.publicKey);
  await phone.send(host.id, const SessionDescription.answer(sessionId: 's', sdp: 'answer'));
  await (await host.next(SignalType.sessionAnswer)).verifySignature(phoneKey.publicKey);
  step('offer and answer relayed with intact signatures');

  final (listed, devices) = await rest.call('GET', '/v1/devices');
  _expect(listed == 200, 'device list answered $listed');
  final peers = devices.list('peers', (item) => PeerPresence.fromJson(JsonReader.of(item)));
  _expect(peers.any((peer) => peer.deviceId == host.id && peer.online), 'host is not listed');
  step('REST device list shows the host online');

  final (removed, _) = await rest.call('DELETE', '/v1/pairings/${host.id}');
  _expect(removed == 200, 'removing the pairing answered $removed');
  await host.next(SignalType.pairRevoked);
  step('pairing removed again');

  await phone.close();
  await host.close();
}

Future<DeviceIdentity> _identity(String role) =>
    DeviceIdentity.fromSeed(sha256.convert(utf8.encode('ard-smoke-$role')).bytes);

void _expect(bool condition, String problem) {
  if (!condition) throw StateError(problem);
}
