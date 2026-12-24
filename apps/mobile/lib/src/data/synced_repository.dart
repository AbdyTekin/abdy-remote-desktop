import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';

import 'database.dart';
import 'macro.dart';
import 'restored_record.dart';
import 'shortcut_layout.dart';

/// Macros and shortcut bars, together with the queue that backs them up (FR-42, FR-62).
///
/// Every change is written to its table and to the queue in one transaction. A change made
/// offline can therefore neither get lost nor be uploaded without being stored here.
///
/// The tables for macros and layouts only hold what the user made or approved on this phone.
/// What the server delivers gets there by itself only if this phone has signed it; the rest
/// waits as a [RestoredRecord].
class SyncedRepository {
  SyncedRepository(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const int _maxClockLead = 10 * 60 * 1000;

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

  /// Throws a [RecordTooLargeException] when the macro couldn't be backed up.
  Future<void> saveMacro(Macro macro) async {
    if (!fitsIntoSyncItem(macro.toData())) throw const RecordTooLargeException();
    await _db.transaction(() => _putMacro(macro));
  }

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

  Future<void> deleteMacro(Macro macro) =>
      _db.transaction(() => _deleteRecord(SyncKind.macro, macro.hostId, macro.id));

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

  Future<void> saveLayout(String hostId, ShortcutLayout layout) =>
      _db.transaction(() => _putLayout(hostId, ShortcutLayout.mainId, layout));

  Future<void> _putLayout(String hostId, String id, ShortcutLayout layout) async {
    final time = await _nextTime(SyncKind.shortcutLayout, hostId, id);
    await _storeLayout(hostId, id, layout.toData(), time);
    await _enqueue(SyncKind.shortcutLayout, hostId, id, layout.toData(), time);
  }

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

  /// Takes in what the server has for the PCs in [hostIds], the ones paired through it.
  ///
  /// The server isn't trusted with control. Only an item this phone has signed itself, and
  /// that isn't older than what it remembers, changes something directly. Any other version
  /// becomes a proposal and leaves the local one alone.
  Future<void> applyRemote(Iterable<OpenedSyncItem> items, {required Set<String> hostIds}) =>
      _db.transaction(() async {
        for (final item in items) {
          if (!hostIds.contains(item.content.hostId)) continue;
          await (item.isOwn ? _applyOwn(item.content) : _propose(item.content));
        }
      });

  Future<void> _applyOwn(SyncItem item) async {
    final known = await _knownTime(item.kind, item.hostId, item.id);
    // A valid signature says who wrote it, not that it is the latest version. Without a
    // memory of the record that can't be told, so the user has to look at it.
    if (known == null) return _propose(item);
    if (item.updatedAt < known) return;
    if (item.updatedAt == known && (item.deleted || await _localBody(item) != null)) return;
    await (_db.delete(_db.syncQueue)..where((t) => _isQueued(t, item))).go();
    await _dropProposal(item.kind, item.hostId, item.id);
    await _remember(item.kind, item.hostId, item.id, item.updatedAt);
    if (item.deleted) return _removeLocal(item.kind, item.hostId, item.id);
    switch (item.kind) {
      case SyncKind.macro:
        await _storeMacro(item.hostId, item.id, item.data, item.updatedAt);
      case SyncKind.shortcutLayout:
        await _storeLayout(item.hostId, item.id, item.data, item.updatedAt);
    }
  }

  Future<void> _propose(SyncItem item) async {
    final known = await _knownTime(item.kind, item.hostId, item.id);
    if (known != null && item.updatedAt <= known) return;
    final pending = await _proposal(item.kind, item.hostId, item.id);
    if (pending != null && pending.updatedAt >= item.updatedAt) return;
    final local = await _localBody(item);
    final changesNothing = item.deleted ? local == null : _hasSameEffect(local, item.data);
    if (changesNothing) return _dropProposal(item.kind, item.hostId, item.id);
    await _db
        .into(_db.restoredItems)
        .insertOnConflictUpdate(
          RestoredItemsCompanion.insert(
            hostId: item.hostId,
            kind: item.kind,
            itemId: item.id,
            updatedAt: item.updatedAt,
            data: item.data,
            deleted: item.deleted,
          ),
        );
  }

  /// The place in the list does nothing on the PC, so another order alone needs no review.
  static bool _hasSameEffect(Map<String, Object?>? a, Map<String, Object?> b) =>
      a != null &&
      canonicalJson({...a}..remove('position')) == canonicalJson({...b}..remove('position'));

  /// Records waiting for the user's decision. Those this version can't show are left out;
  /// they appear after an update of the app.
  Stream<List<RestoredRecord>> watchRestored(String hostId) =>
      (_db.select(_db.restoredItems)
            ..where((t) => t.hostId.equals(hostId))
            ..orderBy([(t) => OrderingTerm.asc(t.kind), (t) => OrderingTerm.asc(t.updatedAt)]))
          .watch()
          .asyncMap((rows) async => [for (final row in rows) ?await _toRecord(row)]);

  Future<RestoredRecord?> _toRecord(RestoredItemRow row) async => RestoredRecord.tryCreate(
    hostId: row.hostId,
    kind: row.kind,
    id: row.itemId,
    updatedAt: row.updatedAt,
    body: row.data,
    isDeletion: row.deleted,
    replacesLocal: await _bodyOf(row.kind, row.hostId, row.itemId) != null,
  );

  /// Makes [records] this phone's own, signed with its key at the next upload. Exactly what
  /// was shown is taken; a version that arrived meanwhile stays and needs its own review.
  Future<void> approve(List<RestoredRecord> records) => _db.transaction(() async {
    for (final record in records) {
      if (!await _isCurrent(record)) continue;
      final macro = record.macro;
      final layout = record.layout;
      if (record.isDeletion) {
        await _deleteRecord(record.kind, record.hostId, record.id);
      } else if (macro != null) {
        await _putMacro(macro.copyWith(position: await _positionFor(macro)));
      } else if (layout != null) {
        await _putLayout(record.hostId, record.id, layout);
      }
      await _dropProposal(record.kind, record.hostId, record.id);
    }
  });

  /// Keeps things as they are on this phone and tells the server so. Otherwise the same
  /// proposal would come back after the next pairing.
  Future<void> decline(RestoredRecord record) => _db.transaction(() async {
    if (!await _isCurrent(record)) return;
    final time = await _nextTime(record.kind, record.hostId, record.id);
    await _dropProposal(record.kind, record.hostId, record.id);
    final local = await _bodyOf(record.kind, record.hostId, record.id);
    if (local == null) {
      return _enqueue(record.kind, record.hostId, record.id, const {}, time, deleted: true);
    }
    switch (record.kind) {
      case SyncKind.macro:
        await _storeMacro(record.hostId, record.id, local, time);
      case SyncKind.shortcutLayout:
        await _storeLayout(record.hostId, record.id, local, time);
    }
    await _enqueue(record.kind, record.hostId, record.id, local, time);
  });

  Future<bool> _isCurrent(RestoredRecord record) async =>
      (await _proposal(record.kind, record.hostId, record.id))?.updatedAt == record.updatedAt;

  Future<int> _positionFor(Macro macro) async {
    final rows = await _macros(macro.hostId).get();
    return rows.where((row) => row.id == macro.id).firstOrNull?.position ?? rows.length;
  }

  SimpleSelectStatement<$RestoredItemsTable, RestoredItemRow> _proposalQuery(
    SyncKind kind,
    String hostId,
    String id,
  ) =>
      _db.select(_db.restoredItems)
        ..where((t) => t.hostId.equals(hostId) & t.kind.equalsValue(kind) & t.itemId.equals(id));

  Future<RestoredItemRow?> _proposal(SyncKind kind, String hostId, String id) =>
      _proposalQuery(kind, hostId, id).getSingleOrNull();

  Future<void> _dropProposal(SyncKind kind, String hostId, String id) => (_db.delete(
    _db.restoredItems,
  )..where((t) => t.hostId.equals(hostId) & t.kind.equalsValue(kind) & t.itemId.equals(id))).go();

  Future<Map<String, Object?>?> _localBody(SyncItem item) =>
      _bodyOf(item.kind, item.hostId, item.id);

  /// Content of the trusted version, or null when there is none.
  Future<Map<String, Object?>?> _bodyOf(SyncKind kind, String hostId, String id) async =>
      switch (kind) {
        SyncKind.macro => (await (_db.select(
          _db.macros,
        )..where((t) => t.hostId.equals(hostId) & t.id.equals(id))).getSingleOrNull())?.data,
        SyncKind.shortcutLayout => (await _layout(hostId, id).getSingleOrNull())?.data,
      };

  Future<void> _removeLocal(SyncKind kind, String hostId, String id) => switch (kind) {
    SyncKind.macro => _removeMacro(hostId, id),
    SyncKind.shortcutLayout => (_db.delete(
      _db.shortcutLayouts,
    )..where((t) => t.hostId.equals(hostId) & t.id.equals(id))).go(),
  };

  Future<void> _deleteRecord(SyncKind kind, String hostId, String id) async {
    final time = await _nextTime(kind, hostId, id);
    await _removeLocal(kind, hostId, id);
    await _enqueue(kind, hostId, id, const {}, time, deleted: true);
  }

  /// Newest time this phone has written, see [SyncVersions].
  Future<int?> _knownTime(SyncKind kind, String hostId, String id) async =>
      (await (_db.select(_db.syncVersions)..where(
                (t) => t.hostId.equals(hostId) & t.kind.equalsValue(kind) & t.itemId.equals(id),
              ))
              .getSingleOrNull())
          ?.updatedAt;

  Future<void> _remember(SyncKind kind, String hostId, String id, int time) => _db
      .into(_db.syncVersions)
      .insertOnConflictUpdate(
        SyncVersionsCompanion.insert(hostId: hostId, kind: kind, itemId: id, updatedAt: time),
      );

  /// Now, but always later than the version it replaces, even if the clock was set back.
  Future<int> _nextTime(SyncKind kind, String hostId, String id) async {
    final now = _clock().millisecondsSinceEpoch;
    final known = await _knownTime(kind, hostId, id) ?? 0;
    // A version from a phone whose clock is slightly ahead has to be topped as well, or the
    // server would refuse the user's decision. A time far ahead is not taken over.
    final other = (await _proposal(kind, hostId, id))?.updatedAt ?? 0;
    final last = other > known && other <= now + _maxClockLead ? other : known;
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

  /// Every change of this phone ends here, which makes it the place to remember its time.
  Future<void> _enqueue(
    SyncKind kind,
    String hostId,
    String id,
    Map<String, Object?> data,
    int time, {
    bool deleted = false,
  }) async {
    await _remember(kind, hostId, id, time);
    await _db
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
}
