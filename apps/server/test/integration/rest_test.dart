import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';
import 'package:test/test.dart';

import '../support/harness.dart';

SyncItem macro(String hostId, String id, int updatedAt, {String name = 'Slayt', bool? deleted}) =>
    SyncItem(
      hostId: hostId,
      kind: SyncKind.macro,
      id: id,
      updatedAt: updatedAt,
      data: {'name': name},
      deleted: deleted ?? false,
    );

void main() {
  group('REST', () {
    late TestServer server;
    late DeviceClient host;
    late DeviceClient phone;
    late RestClient rest;

    setUp(() async {
      server = await TestServer.start();
      host = await server.host(mac: ['02:00:00:00:00:01']);
      phone = await server.phone();
      await pairDevices(host: host, phone: phone);
      rest = server.rest(phone);
    });
    tearDown(() => server.dispose());

    Future<(int, JsonReader)> push(RestClient client, List<SyncItem> items) => client.call(
      'PUT',
      '/v1/sync',
      json: {
        'items': [for (final item in items) item.toJson()],
      },
    );

    Future<(List<SyncItem>, int)> pull(RestClient client, {int since = 0}) async {
      final (status, body) = await client.call('GET', '/v1/sync?since=$since');
      expect(status, 200);
      return (
        body.list('items', (item) => SyncItem.fromJson(JsonReader.of(item))),
        body.integer('cursor'),
      );
    }

    test('health needs no login and names no device', () async {
      final (status, body) = await rest.call('GET', '/health', headers: const {});
      expect(status, 200);
      expect(body.raw, {'status': 'ok', 'version': kServerVersion, 'database': 'up'});
    });

    test('unsigned, unknown, changed and repeated requests are refused', () async {
      Future<void> expectRefused(Map<String, String> headers, String code) async {
        final (status, body) = await rest.call('GET', '/v1/devices', headers: headers);
        expect((status, body.string('error')), (401, code));
      }

      await expectRefused(const {}, 'unknown_sender');
      final stranger = await DeviceIdentity.generate();
      final url = server.url.resolve('/v1/devices');
      await expectRefused(
        await RestAuth.sign(identity: stranger, method: 'GET', url: url),
        'unknown_sender',
      );
      final good = await RestAuth.sign(identity: phone.identity, method: 'GET', url: url);
      await expectRefused({...good, RestAuth.deviceHeader: host.id}, 'bad_signature');
      await expectRefused({...good, RestAuth.signatureHeader: '%%%'}, 'bad_base64');
      expect((await rest.call('GET', '/v1/devices', headers: good)).$1, 200);
      await expectRefused(good, 'replayed_message');
      await expectRefused(
        await RestAuth.sign(
          identity: phone.identity,
          method: 'GET',
          url: url,
          now: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
        'stale_message',
      );
    });

    test('unknown paths and bad input give a code and nothing else', () async {
      expect((await rest.call('GET', '/v1/nope')).$1, 404);
      for (final (method, target, json) in [
        ('GET', '/v1/sync?since=x', null),
        ('GET', '/v1/sync?since=-1', null),
        ('GET', '/v1/sessions?limit=0', null),
        ('PUT', '/v1/sync', <String, Object?>{'items': 5}),
        ('POST', '/v1/sessions', <String, Object?>{'id': 5}),
        ('DELETE', '/v1/pairings/nobody', null),
      ]) {
        final (status, body) = await rest.call(method, target, json: json);
        expect(status, 400, reason: '$method $target');
        expect(body.raw, {'error': 'bad_field'});
      }
    });

    test('a body over 1 MiB is refused', () async {
      final (status, body) = await rest.call('PUT', '/v1/sync', json: {'x': 'x' * (1 << 20)});
      expect((status, body.string('error')), (413, 'too_large'));
    });

    test('the device list matches the presence', () async {
      final (_, body) = await rest.call('GET', '/v1/devices');
      final peer = body.list('peers', (item) => PeerPresence.fromJson(JsonReader.of(item))).single;
      expect((peer.deviceId, peer.name, peer.online), (host.id, 'Dizüstü', true));
      expect(peer.canWake, isFalse, reason: 'waking is turned off on this server');
    });

    test('a pairing can be removed over REST', () async {
      final (status, body) = await rest.call('DELETE', '/v1/pairings/${host.id}');
      expect((status, body.boolean('removed')), (200, true));
      final notice = await host.next(SignalType.pairRevoked);
      expect(PairRevoke.fromJson(notice.reader).peerId, phone.id);
      final (_, again) = await rest.call('DELETE', '/v1/pairings/${host.id}');
      expect(again.boolean('removed'), isFalse);
    });

    test('the newest change wins', () async {
      final (_, first) = await push(rest, [macro(host.id, 'a', 100), macro(host.id, 'b', 100)]);
      expect(first.raw['rejected'], isEmpty);
      final (items, cursor) = await pull(rest);
      expect(items.map((item) => item.id), ['a', 'b']);
      expect((await pull(rest, since: cursor)).$1, isEmpty);

      final (_, second) = await push(rest, [
        macro(host.id, 'a', 99, name: 'old'),
        macro(host.id, 'b', 101, name: 'new'),
      ]);
      expect(second.raw['rejected'], ['a']);
      final (changed, next) = await pull(rest, since: cursor);
      expect(changed.single.data, {'name': 'new'});
      expect(next, greaterThan(cursor));

      // The same content again is a retry and not a conflict; other content is one.
      final (_, retry) = await push(rest, [macro(host.id, 'b', 101, name: 'new')]);
      expect(retry.raw['rejected'], isEmpty);
      final (_, tie) = await push(rest, [macro(host.id, 'b', 101, name: 'other')]);
      expect(tie.raw['rejected'], ['b']);

      await push(rest, [macro(host.id, 'b', 102, deleted: true)]);
      expect((await pull(rest, since: next)).$1.single.deleted, isTrue);
    });

    test('a new phone gets the items back (FR-62)', () async {
      final other = await server.host(name: 'Diğer');
      await push(rest, [macro(host.id, 'a', 100, name: 'ğüşıİöç')]);
      final newPhone = await server.phone();
      final newRest = server.rest(newPhone);
      expect((await pull(newRest)).$1, isEmpty);
      // It has already synced with another host, so its cursor is past item a.
      await pairDevices(host: other, phone: newPhone);
      await push(newRest, [macro(other.id, 'z', 100)]);
      final (_, cursor) = await pull(newRest);

      await rest.call('DELETE', '/v1/pairings/${host.id}');
      await pairDevices(host: host, phone: newPhone);
      final (items, _) = await pull(newRest, since: cursor);
      expect(items.single.data, {'name': 'ğüşıİöç'});
    });

    test('items of other hosts are neither written nor shown', () async {
      final other = await server.host();
      final (status, body) = await push(rest, [
        macro(other.id, 'x', 100),
        macro(host.id, 'y', 100),
      ]);
      expect(status, 200);
      expect(body.raw['rejected'], ['x']);
      expect((await pull(server.rest(other))).$1, isEmpty);
      expect((await pull(server.rest(host))).$1.single.id, 'y');
    });

    test('a clock in the far future cannot block later edits', () async {
      final future = DateTime.utc(2099).millisecondsSinceEpoch;
      await push(rest, [macro(host.id, 'a', future, name: 'future')]);
      final stored = (await pull(rest)).$1.single.updatedAt;
      final limit = DateTime.now().add(kMaxClockSkew).millisecondsSinceEpoch;
      expect(stored, lessThanOrEqualTo(limit));
    });

    test('a cursor from before a restored backup starts over', () async {
      await push(rest, [macro(host.id, 'a', 100)]);
      final (items, cursor) = await pull(rest, since: 1000000);
      expect(items, hasLength(1));
      expect(cursor, lessThan(1000000));
    });

    test('concurrent writers never hide a change from a reader', () async {
      final phones = [for (var i = 0; i < 3; i++) await server.phone(name: 'p$i')];
      for (final other in phones) {
        await pairDevices(host: host, phone: other);
      }
      final seen = <String>{};
      var cursor = 0;
      var writing = true;
      final writers = Future.wait([
        for (final (index, writer) in phones.indexed)
          () async {
            for (var i = 0; i < 10; i++) {
              await push(server.rest(writer), [macro(host.id, 'w$index-$i', 100)]);
            }
          }(),
      ]).whenComplete(() => writing = false);
      while (true) {
        final last = !writing;
        final (items, next) = await pull(rest, since: cursor);
        seen.addAll(items.map((item) => item.id));
        cursor = next;
        if (last) break;
      }
      await writers;
      expect(seen, hasLength(30));
    });

    test('too large or too many items are refused', () async {
      final big = macro(host.id, 'a', 1, name: 'x' * SyncItem.maxDataLength);
      expect((await push(rest, [big])).$1, 413);
      expect((await push(rest, List.filled(201, macro(host.id, 'a', 1)))).$1, 400);
      final nul = macro(host.id, 'a\u0000', 1);
      expect((await push(rest, [nul])).$1, 400);
      // NUL inside the data is legal JSON and has to survive.
      expect((await push(rest, [macro(host.id, 'a', 1, name: 'a\u0000b')])).$1, 200);
      expect((await pull(rest)).$1.single.data, {'name': 'a\u0000b'});
    });

    test('session history is stored once and listed newest first', () async {
      SessionLogEntry entry(String id, int startedAt, {String? hostId}) => SessionLogEntry(
        id: id,
        hostId: hostId ?? host.id,
        startedAt: startedAt,
        durationSeconds: 60,
        mode: SessionMode.screen,
        connection: ConnectionKind.tailscale,
        endReason: 'clientLeft',
        averageRttMs: 20,
      );
      for (final item in [entry('a', 1000), entry('b', 2000), entry('a', 1000)]) {
        expect((await rest.call('POST', '/v1/sessions', json: item.toJson())).$1, 200);
      }
      final (_, body) = await rest.call('GET', '/v1/sessions?limit=10');
      final entries = body.list('items', (item) => SessionLogEntry.fromJson(JsonReader.of(item)));
      expect(entries.map((item) => item.id), ['b', 'a']);
      expect(entries.first.toJson(), entry('b', 2000).toJson());
      final (_, limited) = await rest.call('GET', '/v1/sessions?limit=1');
      expect(limited.raw['items'], hasLength(1));

      final other = await server.host();
      final (status, error) = await rest.call(
        'POST',
        '/v1/sessions',
        json: entry('c', 1, hostId: other.id).toJson(),
      );
      expect((status, error.string('error')), (403, 'not_paired'));
    });

    test('waking is refused with a reason', () async {
      final other = await server.host();
      for (final (id, status, code) in [
        (host.id, 409, 'wake_disabled'),
        (other.id, 403, 'not_paired'),
      ]) {
        final (got, body) = await rest.call('POST', '/v1/wake/$id');
        expect((got, body.string('error')), (status, code));
      }
    });
  }, skip: needsDatabase);

  test('a paired host is woken, one without an address is not', () async {
    final receiver = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(receiver.close);
    final packet = receiver
        .where((event) => event == RawSocketEvent.read)
        .map((_) => receiver.receive())
        .firstWhere((datagram) => datagram != null);
    final server = await TestServer.start(wakeBroadcast: '127.0.0.1:${receiver.port}');
    addTearDown(server.dispose);
    final phone = await server.phone();
    final wired = await server.host(mac: ['02:00:00:00:00:01']);
    final wireless = await server.host();
    await pairDevices(host: wired, phone: phone);
    await pairDevices(host: wireless, phone: phone);
    await wired.close();
    final offline = (await phone.nextPresence()).peers.single;
    expect((offline.online, offline.canWake), (false, true));

    final rest = server.rest(phone);
    expect((await rest.call('POST', '/v1/wake/${wired.id}')).$1, 200);
    expect((await packet)!.data, magicPacket('02:00:00:00:00:01'));
    final (status, body) = await rest.call('POST', '/v1/wake/${wireless.id}');
    expect((status, body.string('error')), (409, 'no_mac'));
  }, skip: needsDatabase);
}
