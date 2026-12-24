import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';

import 'database.dart';

extension HostNames on HostRow {
  String get displayName => alias ?? name;

  Uri get serverUrl => parseServerUrl(server);

  DevicePublicKey get key => DevicePublicKey.fromBase64(publicKey);

  DateTime? get lastSeenAt =>
      lastSeen == null ? null : DateTime.fromMillisecondsSinceEpoch(lastSeen!);
}

/// Paired computers.
class HostRepository {
  const HostRepository(this._db);

  final AppDatabase _db;

  Stream<List<HostRow>> watchAll() => _ordered().watch();

  Future<List<HostRow>> all() => _ordered().get();

  SimpleSelectStatement<$HostsTable, HostRow> _ordered() =>
      _db.select(_db.hosts)..orderBy([(t) => OrderingTerm.asc(t.pairedAt)]);

  Future<HostRow?> byId(String id) =>
      (_db.select(_db.hosts)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Adds a computer, or refreshes it when the user pairs the same one again. The name the
  /// user chose and the history stay.
  Future<void> addPaired({
    required DevicePublicKey key,
    required Uri server,
    required String name,
    DateTime? now,
  }) {
    final time = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return _db
        .into(_db.hosts)
        .insert(
          HostsCompanion.insert(
            id: key.deviceId,
            server: server.toString(),
            publicKey: key.base64,
            name: name,
            pairedAt: time,
            lastSeen: Value(time),
          ),
          onConflict: DoUpdate(
            (_) => HostsCompanion(
              server: Value(server.toString()),
              name: Value(name),
              lastSeen: Value(time),
              revoked: const Value(false),
            ),
          ),
        );
  }

  Future<void> rename(String id, String? alias) {
    final text = alias?.trim() ?? '';
    return _write(id, HostsCompanion(alias: Value(text.isEmpty ? null : text)));
  }

  /// Removes the computer with everything that belongs to it, in one step.
  Future<void> remove(String id) => _db.transaction(() async {
    await (_db.delete(_db.sessionLogs)..where((t) => t.hostId.equals(id))).go();
    await (_db.delete(_db.shortcutLayouts)..where((t) => t.hostId.equals(id))).go();
    await (_db.delete(_db.macros)..where((t) => t.hostId.equals(id))).go();
    await (_db.delete(_db.transfers)..where((t) => t.hostId.equals(id))).go();
    await (_db.delete(_db.syncQueue)..where((t) => t.hostId.equals(id))).go();
    await (_db.delete(_db.restoredItems)..where((t) => t.hostId.equals(id))).go();
    // sync_versions stays: it protects against old versions after pairing again.
    await (_db.delete(_db.hosts)..where((t) => t.id.equals(id))).go();
  });

  Future<void> savePresence(PeerPresence peer) => _write(
    peer.deviceId,
    HostsCompanion(
      name: Value(peer.name),
      canWake: Value(peer.canWake),
      lastSeen: peer.lastSeen == null
          ? const Value.absent()
          : Value(peer.lastSeen!.millisecondsSinceEpoch),
    ),
  );

  Future<void> markRevoked(String id) => _write(id, const HostsCompanion(revoked: Value(true)));

  Future<void> saveInfo(String id, Telemetry info, {DateTime? now}) => _write(
    id,
    HostsCompanion(
      lastInfo: Value(info),
      lastInfoAt: Value((now ?? DateTime.now()).millisecondsSinceEpoch),
    ),
  );

  Future<void> saveApps(String id, List<AllowedApp> apps) =>
      _write(id, HostsCompanion(apps: Value(apps)));

  Future<void> _write(String id, HostsCompanion values) =>
      (_db.update(_db.hosts)..where((t) => t.id.equals(id))).write(values);
}
