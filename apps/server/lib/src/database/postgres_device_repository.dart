import 'package:ard_protocol/ard_protocol.dart';
import 'package:postgres/postgres.dart';

import 'device_repository.dart';
import 'migrations.dart';

class PostgresDeviceRepository implements DeviceRepository {
  const PostgresDeviceRepository(this._pool);

  final Pool<void> _pool;

  @override
  Future<bool> register(DeviceRecord device, DateTime now) => _pool.runTx((tx) async {
    final stored = await tx.execute(
      Sql.named('''
        INSERT INTO devices (id, public_key, kind, name, app_version, mac_addresses)
        VALUES (@id, @key, @kind, @name, @version, @mac:_text)
        ON CONFLICT (id) DO UPDATE SET
          name = excluded.name,
          app_version = excluded.app_version,
          mac_addresses = excluded.mac_addresses,
          updated_at = now()
        WHERE devices.kind = excluded.kind AND devices.public_key = excluded.public_key
        RETURNING id'''),
      parameters: {
        'id': device.deviceId,
        'key': device.publicKey.base64,
        'kind': device.kind.name,
        'name': device.name,
        'version': device.appVersion,
        'mac': device.macAddresses,
      },
    );
    if (stored.isEmpty) return false;
    await tx.execute(
      Sql.named('''
        INSERT INTO presence (device_id, online, last_seen) VALUES (@id, true, @now:timestamptz)
        ON CONFLICT (device_id) DO UPDATE SET online = true, last_seen = excluded.last_seen'''),
      parameters: {'id': device.deviceId, 'now': now.toUtc()},
    );
    return true;
  });

  @override
  Future<DevicePublicKey?> publicKeyOf(String deviceId) async {
    final rows = await _pool.execute(
      r'SELECT public_key FROM devices WHERE id = $1',
      parameters: [deviceId],
    );
    return rows.isEmpty ? null : DevicePublicKey.fromBase64(rows.first[0]! as String);
  }

  @override
  Future<List<PeerRecord>> peersOf(String deviceId) async {
    final rows = await _pool.execute(
      Sql.named('''
        SELECT d.id, d.kind, d.name, cardinality(d.mac_addresses) > 0, p.last_seen
        FROM (
          SELECT client_id AS id FROM pairings WHERE host_id = @id
          UNION
          SELECT host_id FROM pairings WHERE client_id = @id
        ) peer
        JOIN devices d ON d.id = peer.id
        LEFT JOIN presence p ON p.device_id = d.id
        ORDER BY d.name, d.id'''),
      parameters: {'id': deviceId},
    );
    return [
      for (final row in rows)
        PeerRecord(
          deviceId: row[0]! as String,
          kind: DeviceKind.values.byName(row[1]! as String),
          name: row[2]! as String,
          hasMacAddress: row[3]! as bool,
          lastSeen: row[4] as DateTime?,
        ),
    ];
  }

  @override
  Future<bool> arePaired(String a, String b) async {
    final rows = await _pool.execute(
      Sql.named(
        'SELECT 1 FROM pairings '
        'WHERE (host_id = @a AND client_id = @b) OR (host_id = @b AND client_id = @a)',
      ),
      parameters: {'a': a, 'b': b},
    );
    return rows.isNotEmpty;
  }

  @override
  Future<bool> addPairing({required String hostId, required String clientId}) =>
      _pool.runTx((tx) async {
        final added = await tx.execute(
          r'INSERT INTO pairings (host_id, client_id) VALUES ($1, $2) ON CONFLICT DO NOTHING',
          parameters: [hostId, clientId],
        );
        if (added.affectedRows == 0) return false;
        // The phone may hold a cursor from another host that is already past these items.
        // Fresh revisions make them show up in its next incremental sync.
        await tx.execute('SELECT pg_advisory_xact_lock(${AdvisoryLock.syncRevisions})');
        await tx.execute(
          r"UPDATE sync_items SET revision = nextval('sync_revision') WHERE host_id = $1",
          parameters: [hostId],
        );
        return true;
      });

  @override
  Future<bool> removePairing(String a, String b) async {
    final result = await _pool.execute(
      Sql.named(
        'DELETE FROM pairings '
        'WHERE (host_id = @a AND client_id = @b) OR (host_id = @b AND client_id = @a)',
      ),
      parameters: {'a': a, 'b': b},
    );
    return result.affectedRows > 0;
  }

  @override
  Future<List<String>> macAddressesOf(String hostId) async {
    final rows = await _pool.execute(
      r'SELECT mac_addresses FROM devices WHERE id = $1',
      parameters: [hostId],
    );
    return rows.isEmpty ? const [] : (rows.first[0]! as List<Object?>).cast<String>();
  }

  @override
  Future<void> touch(Iterable<String> onlineDeviceIds, DateTime now) =>
      _setPresence(onlineDeviceIds, now, online: true);

  @override
  Future<void> markOffline(Iterable<String> deviceIds, DateTime now) =>
      _setPresence(deviceIds, now, online: false);

  @override
  Future<void> markAllOffline() async {
    await _pool.execute('UPDATE presence SET online = false WHERE online');
  }

  Future<void> _setPresence(Iterable<String> ids, DateTime now, {required bool online}) async {
    await _pool.execute(
      Sql.named(
        'UPDATE presence SET online = @online, last_seen = @now:timestamptz '
        'WHERE device_id = ANY(@ids:_text)',
      ),
      parameters: {'online': online, 'now': now.toUtc(), 'ids': ids.toList()},
    );
  }
}
