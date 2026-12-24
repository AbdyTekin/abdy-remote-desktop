import 'dart:convert';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';

void main() {
  late DeviceIdentity phone;
  late DeviceIdentity other;
  late SyncItem content;
  late SyncItem signed;

  setUp(() async {
    phone = await DeviceIdentity.generate();
    other = await DeviceIdentity.generate();
    content = SyncItem(
      hostId: other.deviceId,
      kind: SyncKind.macro,
      id: 'm1',
      updatedAt: 1000,
      data: const {
        'name': 'Sunum',
        'steps': [
          {'t': 'text', 's': 'ğüşıİöç'},
        ],
      },
    );
    signed = await signSyncItem(content, phone);
  });

  SyncItem changed({
    String? hostId,
    SyncKind? kind,
    String? id,
    int? updatedAt,
    bool? deleted,
    Map<String, Object?>? data,
  }) => SyncItem(
    hostId: hostId ?? signed.hostId,
    kind: kind ?? signed.kind,
    id: id ?? signed.id,
    updatedAt: updatedAt ?? signed.updatedAt,
    deleted: deleted ?? signed.deleted,
    data: data ?? signed.data,
  );

  Future<bool> isOwn(SyncItem item) async => (await openSyncItem(item, phone.publicKey)).isOwn;

  test('our own record survives the way over the server', () async {
    final wire = SyncItem.fromJson(JsonReader.parse(jsonEncode(signed.toJson())));
    final opened = await openSyncItem(wire, phone.publicKey);
    expect(opened.isOwn, isTrue);
    expect(opened.author, phone.deviceId);
    expect(opened.content.toJson(), content.toJson());
  });

  test('a record of another device is not our own', () async {
    final opened = await openSyncItem(await signSyncItem(content, other), phone.publicKey);
    expect(opened.isOwn, isFalse);
    expect(opened.author, other.deviceId);
    expect(opened.content.data, content.data);
  });

  test('nothing that the signature covers can be changed', () async {
    final body = signed.data['body']! as Map<String, Object?>;
    expect(
      await isOwn(
        changed(
          data: {
            ...signed.data,
            'body': {...body, 'steps': <Object?>[]},
          },
        ),
      ),
      isFalse,
    );
    expect(await isOwn(changed(data: {...signed.data, 'at': 9999})), isFalse);
    expect(await isOwn(changed(hostId: phone.deviceId)), isFalse);
    expect(await isOwn(changed(kind: SyncKind.shortcutLayout)), isFalse);
    expect(await isOwn(changed(id: 'm2')), isFalse);
    expect(await isOwn(changed(deleted: true)), isFalse);
    expect(await isOwn(signed), isTrue);
  });

  test('claiming to be us without our key does not help', () async {
    final forged = await signSyncItem(content, other);
    expect(await isOwn(changed(data: {...forged.data, 'by': phone.deviceId})), isFalse);
  });

  test('the signed time counts, not the one the server shows', () async {
    final opened = await openSyncItem(changed(updatedAt: 5000), phone.publicKey);
    expect(opened.isOwn, isTrue);
    expect(opened.content.updatedAt, 1000);
  });

  test('unsigned and malformed records are readable as far as possible, never trusted', () async {
    final plain = await openSyncItem(content, phone.publicKey);
    expect(plain.isOwn, isFalse);
    expect(plain.content.data, content.data);
    for (final data in <Map<String, Object?>>[
      {'v': 1},
      {...signed.data, 'body': 'text'},
      {...signed.data, 'sig': 'not base64 !'},
      {...signed.data, 'sig': ''},
      {...signed.data, 'at': 'soon'},
      {...signed.data, 'by': 7},
    ]) {
      expect(await isOwn(changed(data: data)), isFalse, reason: '$data');
    }
  });

  test('absurdly nested contents do not crash the reader', () async {
    Object? nested = 1;
    for (var i = 0; i < 200000; i++) {
      nested = [nested];
    }
    final data = {
      ...signed.data,
      'body': {'x': nested},
    };
    expect(await isOwn(changed(data: data)), isFalse);
  });

  test('the limit leaves room for the signature', () async {
    final body = {'x': 'a' * (kMaxSyncBodyLength - 8)};
    expect(fitsIntoSyncItem(body), isTrue);
    expect(fitsIntoSyncItem({'x': 'a' * kMaxSyncBodyLength}), isFalse);
    final item = await signSyncItem(
      SyncItem(hostId: 'h', kind: SyncKind.macro, id: 'i', updatedAt: 1, data: body),
      phone,
    );
    expect(jsonEncode(item.data).length, lessThanOrEqualTo(SyncItem.maxDataLength));
  });
}
