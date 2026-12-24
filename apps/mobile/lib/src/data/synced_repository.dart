import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';

import 'database.dart';
import 'macro.dart';
import 'shortcut_layout.dart';

/// Macros and shortcut bars, together with the queue that backs them up (FR-42, FR-62).
///
/// Every change is written to its table and to the queue in one transaction. A change made
/// offline can therefore neither get lost nor be uploaded without being stored here.
class SyncedRepository {
  SyncedRepository(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<Macro>> watchMacros(String hostId) => _macros(hostId).watch().map(_decodeMacros);

  /// A number that changes with every change of any macro.
  Stream<int> watchMacroChanges() {
    var version = 0;
    return _db.tableUpdates(TableUpdateQuery.onTable(_db.macros)).map((_) => ++version);
  }

  Future<List<Macro>> macros(String hostId) async => _decodeMacros(await _macros(hostId).get());

  SimpleSelectStatement<$MacrosTable, MacroRow> _macros(String hostId) => _db.select(_db.macros)
    ..where((t) => t.hostId.equals(hostId))
    ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.updatedAt)]);

  /// A macro written by a newer version may contain steps this one doesn't know. It is left
  /// out of the list but stays in the table and in the backup.
  static List<Macro> _decodeMacros(List<MacroRow> rows) {
    final result = <Macro>[];
    for (final row in rows) {
      try {
        result.add(Macro.fromData(hostId: row.hostId, id: row.id, data: row.data));
      } on ProtocolException {
        continue;
      }
    }
    return result;
  }

  Future<void> saveMacro(Macro macro) => _db.transaction(() => _putMacro(macro));

  /// Saves the order of [macros] as they are in the list.
  Future<void> reorderMacros(List<Macro> macros) => _db.transaction(() async {
    for (final (index, macro) in macros.indexed) {
      if (macro.position != index) await _putMacro(macro.copyWith(position: index));
    }
  });

  Future<void> _putMacro(Macro macro) async {
    final time = await _nextTime(SyncKind.macro, macro.hostId, macro.id);
    await _storeMacro(macro.hostId, macro.id, macro.toData(), time);
    await _enqueue(SyncKind.macro, macro.hostId, macro.id, macro.toData(), time);
  }

  Future<void> deleteMacro(Macro macro) => _db.transaction(() async {
    final time = await _nextTime(SyncKind.macro, macro.hostId, macro.id);
    await _removeMacro(macro.hostId, macro.id);
    await _enqueue(SyncKind.macro, macro.hostId, macro.id, const {}, time, deleted: true);
  });

  Stream<ShortcutLayout> watchLayout(String hostId) =>
      _layout(hostId, ShortcutLayout.mainId).watchSingleOrNull().map(_decodeLayout);

  static ShortcutLayout _decodeLayout(ShortcutLayoutRow? row) {
    if (row == null) return ShortcutLayout.standard;
    try {
      return ShortcutLayout.fromData(row.data);
    } on ProtocolException {
      return ShortcutLayout.standard;
    }
  }

  SimpleSelectStatement<$ShortcutLayoutsTable, ShortcutLayoutRow> _layout(
    String hostId,
    String id,
  ) => _db.select(_db.shortcutLayouts)..where((t) => t.hostId.equals(hostId) & t.id.equals(id));

  Future<void> saveLayout(String hostId, ShortcutLayout layout) => _db.transaction(() async {
    const id = ShortcutLayout.mainId;
    final time = await _nextTime(SyncKind.shortcutLayout, hostId, id);
    await _storeLayout(hostId, id, layout.toData(), time);
    await _enqueue(SyncKind.shortcutLayout, hostId, id, layout.toData(), time);
  });

  /// Changes of [hostIds] that still have to be uploaded, oldest first.
  Future<List<SyncItem>> pending(Iterable<String> hostIds, {int limit = 100}) async {
    final rows =
        await (_db.select(_db.syncQueue)
              ..where((t) => t.hostId.isIn(hostIds))
              ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)])
              ..limit(limit))
            .get();
    return [
      for (final row in rows)
        SyncItem(
          hostId: row.hostId,
          kind: row.kind,
          id: row.itemId,
          updatedAt: row.updatedAt,
          data: row.data,
          deleted: row.deleted,
        ),
    ];
  }

  Stream<int> watchPendingCount() {
    final count = _db.syncQueue.itemId.count();
    return (_db.selectOnly(
      _db.syncQueue,
    )..addColumns([count])).watchSingle().map((row) => row.read(count) ?? 0);
  }

  /// Removes uploaded [items] from the queue, unless they were changed again meanwhile.
  Future<void> confirm(List<SyncItem> items) => _db.transaction(() async {
    for (final item in items) {
      await (_db.delete(
        _db.syncQueue,
      )..where((t) => _isQueued(t, item) & t.updatedAt.isSmallerOrEqualValue(item.updatedAt))).go();
    }
  });

  static Expression<bool> _isQueued($SyncQueueTable t, SyncItem item) =>
      t.hostId.equals(item.hostId) & t.kind.equalsValue(item.kind) & t.itemId.equals(item.id);

  /// Takes over what the server has, item by item, when it is newer: last write wins.
  Future<void> applyRemote(Iterable<SyncItem> items) => _db.transaction(() async {
    final known = {for (final host in await _db.select(_db.hosts).get()) host.id};
    for (final item in items) {
      if (!known.contains(item.hostId)) continue;
      final local = await _localTime(item.kind, item.hostId, item.id);
      if (local != null && local >= item.updatedAt) continue;
      await (_db.delete(_db.syncQueue)..where((t) => _isQueued(t, item))).go();
      switch (item.kind) {
        case SyncKind.macro when item.deleted:
          await _removeMacro(item.hostId, item.id);
        case SyncKind.macro:
          await _storeMacro(item.hostId, item.id, item.data, item.updatedAt);
        case SyncKind.shortcutLayout when item.deleted:
          await (_db.delete(
            _db.shortcutLayouts,
          )..where((t) => t.hostId.equals(item.hostId) & t.id.equals(item.id))).go();
        case SyncKind.shortcutLayout:
          await _storeLayout(item.hostId, item.id, item.data, item.updatedAt);
      }
    }
  });

  /// Time of the newest version on this phone. A deleted record only lives in the queue.
  Future<int?> _localTime(SyncKind kind, String hostId, String id) async {
    final queued =
        await (_db.select(_db.syncQueue)..where(
              (t) => t.hostId.equals(hostId) & t.kind.equalsValue(kind) & t.itemId.equals(id),
            ))
            .getSingleOrNull();
    final stored = switch (kind) {
      SyncKind.macro => (await (_db.select(
        _db.macros,
      )..where((t) => t.hostId.equals(hostId) & t.id.equals(id))).getSingleOrNull())?.updatedAt,
      SyncKind.shortcutLayout => (await _layout(hostId, id).getSingleOrNull())?.updatedAt,
    };
    if (queued == null) return stored;
    return stored == null || queued.updatedAt > stored ? queued.updatedAt : stored;
  }

  /// Now, but always later than the version it replaces, even if the clock was set back.
  Future<int> _nextTime(SyncKind kind, String hostId, String id) async {
    final now = _clock().millisecondsSinceEpoch;
    final last = await _localTime(kind, hostId, id) ?? 0;
    return now > last ? now : last + 1;
  }

  Future<void> _storeMacro(String hostId, String id, Map<String, Object?> data, int time) {
    final position = data['position'];
    return _db
        .into(_db.macros)
        .insertOnConflictUpdate(
          MacrosCompanion.insert(
            hostId: hostId,
            id: id,
            position: position is int ? position : 0,
            data: data,
            updatedAt: time,
          ),
        );
  }

  Future<void> _removeMacro(String hostId, String id) =>
      (_db.delete(_db.macros)..where((t) => t.hostId.equals(hostId) & t.id.equals(id))).go();

  Future<void> _storeLayout(String hostId, String id, Map<String, Object?> data, int time) => _db
      .into(_db.shortcutLayouts)
      .insertOnConflictUpdate(
        ShortcutLayoutsCompanion.insert(hostId: hostId, id: id, data: data, updatedAt: time),
      );

  Future<void> _enqueue(
    SyncKind kind,
    String hostId,
    String id,
    Map<String, Object?> data,
    int time, {
    bool deleted = false,
  }) => _db
      .into(_db.syncQueue)
      .insertOnConflictUpdate(
        SyncQueueCompanion.insert(
          hostId: hostId,
          kind: kind,
          itemId: id,
          updatedAt: time,
          data: data,
          deleted: deleted,
        ),
      );
}
