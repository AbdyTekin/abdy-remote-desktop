import 'dart:convert';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:postgres/postgres.dart';

import 'migrations.dart';

class SyncPage {
  const SyncPage({required this.items, required this.cursor, required this.hasMore});

  final List<SyncItem> items;

  /// Server revision up to which the caller is now up to date.
  final int cursor;
  final bool hasMore;
}

class SyncResult {
  const SyncResult({required this.cursor, required this.rejected});

  final int cursor;
  final List<String> rejected;
}

/// Shortcut layouts and macros, backed up per host (FR-62).
///
/// Changes are ordered by a server revision instead of by time: phones have wrong clocks,
/// and two changes can carry the same timestamp.
class SyncRepository {
  const SyncRepository(this._pool);

  static const int pageSize = 500;

  final Pool<void> _pool;

  /// Items changed after revision [since] on the hosts that [deviceId] is paired with.
  Future<SyncPage> changesSince(String deviceId, int since) => _pool.runTx((tx) async {
    final newest = await _newestRevision(tx);
    // A cursor from the future means that the database was restored from a backup. Starting
    // over is safe, because applying an item twice changes nothing.
    final from = since > newest ? 0 : since;
    final rows = await tx.execute(
      Sql.named('''
        SELECT host_id, kind, id, updated_at, data, deleted, revision
        FROM sync_items
        WHERE revision > @from:int8 AND (host_id = @device OR host_id IN (
          SELECT host_id FROM pairings WHERE client_id = @device
        ))
        ORDER BY revision
        LIMIT ${pageSize + 1}'''),
      parameters: {'from': from, 'device': deviceId},
    );
    final hasMore = rows.length > pageSize;
    final page = rows.take(pageSize).toList();
    return SyncPage(
      items: [for (final row in page) _toItem(row)],
      cursor: hasMore ? page.last[6]! as int : newest,
      hasMore: hasMore,
    );
  }, settings: TransactionSettings(isolationLevel: IsolationLevel.repeatableRead));

  /// Stores items unless the server has a newer version. Items of hosts that [deviceId]
  /// isn't paired with are rejected one by one, so a leftover in the phone's queue can't
  /// block the rest.
  Future<SyncResult> store(String deviceId, List<SyncItem> items, {required int latest}) =>
      _pool.runTx((tx) async {
        await tx.execute('SELECT pg_advisory_xact_lock(${AdvisoryLock.syncRevisions})');
        final hosts = await tx.execute(
          r'SELECT host_id FROM pairings WHERE client_id = $1 '
          r"UNION SELECT id FROM devices WHERE id = $1 AND kind = 'host'",
          parameters: [deviceId],
        );
        final allowed = {for (final row in hosts) row[0]! as String};
        final rejected = <String>[];
        for (final item in items) {
          // A clock years ahead would otherwise win against every later edit.
          final updatedAt = item.updatedAt > latest ? latest : item.updatedAt;
          if (!allowed.contains(item.hostId) || !await _upsert(tx, item, updatedAt)) {
            rejected.add(item.id);
          }
        }
        return SyncResult(cursor: await _newestRevision(tx), rejected: rejected);
      });

  Future<bool> _upsert(TxSession tx, SyncItem item, int updatedAt) async {
    final parameters = {
      'host': item.hostId,
      'kind': item.kind.name,
      'id': item.id,
      'updated': updatedAt,
      'data': jsonEncode(item.data),
      'deleted': item.deleted,
    };
    final stored = await tx.execute(
      Sql.named('''
        INSERT INTO sync_items (host_id, kind, id, updated_at, data, deleted)
        VALUES (@host, @kind, @id, @updated:int8, @data, @deleted:boolean)
        ON CONFLICT (host_id, kind, id) DO UPDATE SET
          updated_at = excluded.updated_at,
          data = excluded.data,
          deleted = excluded.deleted,
          revision = excluded.revision
        WHERE sync_items.updated_at < excluded.updated_at'''),
      parameters: parameters,
    );
    if (stored.affectedRows > 0) return true;
    // A retry after a lost response carries the same content and isn't a conflict.
    final same = await tx.execute(
      Sql.named('''
        SELECT 1 FROM sync_items
        WHERE host_id = @host AND kind = @kind AND id = @id
          AND updated_at = @updated:int8 AND data = @data AND deleted = @deleted:boolean'''),
      parameters: parameters,
    );
    return same.isNotEmpty;
  }

  /// Rows are never removed, only marked as deleted, so this never goes down.
  Future<int> _newestRevision(Session session) async {
    final rows = await session.execute('SELECT coalesce(max(revision), 0) FROM sync_items');
    return rows.first[0]! as int;
  }

  static SyncItem _toItem(ResultRow row) => SyncItem(
    hostId: row[0]! as String,
    kind: SyncKind.values.byName(row[1]! as String),
    id: row[2]! as String,
    updatedAt: row[3]! as int,
    data: JsonReader.parse(row[4]! as String).raw,
    deleted: row[5]! as bool,
  );
}
