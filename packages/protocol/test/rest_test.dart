import 'dart:convert';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';

import 'envelope_test.dart' show throwsCode;
import 'messages_test.dart' show roundTrip;

void main() {
  late DeviceIdentity phone;
  final url = Uri.parse('https://ard.example.ts.net/v1/sync?since=5');
  final body = utf8.encode('{"items":[]}');

  setUpAll(() async => phone = await DeviceIdentity.generate());

  Future<String> verify(
    Map<String, String> headers, {
    String method = 'PUT',
    Uri? to,
    List<int>? content,
    ReplayGuard? guard,
    bool known = true,
  }) => RestAuth.verify(
    method: method,
    // The server only sees path and query, not the public host name.
    url: to ?? Uri.parse('http://internal:8080/v1/sync?since=5'),
    headers: headers,
    body: content ?? body,
    keyFor: (id) => known && id == phone.deviceId ? phone.publicKey : null,
    replayGuard: guard ?? ReplayGuard(),
  );

  test('a signed request is accepted once', () async {
    final headers = await RestAuth.sign(identity: phone, method: 'put', url: url, body: body);
    final guard = ReplayGuard();
    expect(await verify(headers, guard: guard), phone.deviceId);
    await expectLater(verify(headers, guard: guard), throwsCode('replayed_message'));
  });

  test('changed method, path, query or body is refused', () async {
    final headers = await RestAuth.sign(identity: phone, method: 'PUT', url: url, body: body);
    await expectLater(verify(headers, method: 'DELETE'), throwsCode('bad_signature'));
    await expectLater(
      verify(headers, to: Uri.parse('/v1/devices?since=5')),
      throwsCode('bad_signature'),
    );
    await expectLater(
      verify(headers, to: Uri.parse('/v1/sync?since=6')),
      throwsCode('bad_signature'),
    );
    await expectLater(verify(headers, content: [1]), throwsCode('bad_signature'));
  });

  test('missing headers, unknown devices and old requests are refused', () async {
    await expectLater(verify({}), throwsCode('unauthenticated'));
    final headers = await RestAuth.sign(identity: phone, method: 'PUT', url: url, body: body);
    await expectLater(verify(headers, known: false), throwsCode('unknown_sender'));
    final old = await RestAuth.sign(
      identity: phone,
      method: 'PUT',
      url: url,
      body: body,
      now: DateTime.now().subtract(const Duration(minutes: 5)),
    );
    await expectLater(verify(old), throwsCode('stale_message'));
  });

  test('records round trip', () {
    roundTrip(
      const SyncItem(
        hostId: 'h',
        kind: SyncKind.macro,
        id: 'm',
        updatedAt: 5,
        data: {'name': 'Slayt'},
      ).toJson(),
      (json) => SyncItem.fromJson(JsonReader(json)).toJson(),
      freeForm: {'data'},
    );
    roundTrip(
      const SessionLogEntry(
        id: 'l',
        hostId: 'h',
        startedAt: 1,
        durationSeconds: 2,
        mode: SessionMode.screen,
        connection: ConnectionKind.tailscale,
        endReason: 'clientLeft',
        averageRttMs: 20,
        firstFrameMs: 900,
      ).toJson(),
      (json) => SessionLogEntry.fromJson(JsonReader(json)).toJson(),
      optional: {'rtt', 'firstFrame'},
    );
  });
}
