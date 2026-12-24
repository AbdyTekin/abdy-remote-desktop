import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';

import 'database.dart';
import 'tables.dart';

/// Finished sessions (FR-63) and file transfers (FR-51, FR-52).
class HistoryRepository {
  const HistoryRepository(this._db);

  final AppDatabase _db;

  Stream<List<SessionLogRow>> watchSessions({String? hostId, int limit = 200}) {
    final query = _db.select(_db.sessionLogs)
      ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
      ..limit(limit);
    if (hostId != null) query.where((t) => t.hostId.equals(hostId));
    return query.watch();
  }

  Future<void> addSession(SessionLogEntry entry) => _db
      .into(_db.sessionLogs)
      .insertOnConflictUpdate(
        SessionLogsCompanion.insert(
          id: entry.id,
          hostId: entry.hostId,
          startedAt: entry.startedAt,
          durationSeconds: entry.durationSeconds,
          mode: entry.mode,
          connection: entry.connection,
          endReason: entry.endReason,
          averageRttMs: Value(entry.averageRttMs),
          firstFrameMs: Value(entry.firstFrameMs),
        ),
      );

  /// Sessions of [hostIds] that the server doesn't have yet.
  Future<List<SessionLogEntry>> sessionsToUpload(Iterable<String> hostIds) async {
    final rows =
        await (_db.select(_db.sessionLogs)
              ..where((t) => t.uploaded.equals(false) & t.hostId.isIn(hostIds))
              ..orderBy([(t) => OrderingTerm.asc(t.startedAt)])
              ..limit(50))
            .get();
    return [
      for (final row in rows)
        SessionLogEntry(
          id: row.id,
          hostId: row.hostId,
          startedAt: row.startedAt,
          durationSeconds: row.durationSeconds,
          mode: row.mode,
          connection: row.connection,
          endReason: row.endReason,
          averageRttMs: row.averageRttMs,
          firstFrameMs: row.firstFrameMs,
        ),
    ];
  }

  Future<void> markUploaded(String sessionId) =>
      (_db.update(_db.sessionLogs)..where((t) => t.id.equals(sessionId))).write(
        const SessionLogsCompanion(uploaded: Value(true)),
      );

  Future<void> clearSessions() => _db.delete(_db.sessionLogs).go();

  Stream<List<TransferRow>> watchTransfers({String? hostId, int limit = 100}) {
    final query = _db.select(_db.transfers)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);
    if (hostId != null) query.where((t) => t.hostId.equals(hostId));
    return query.watch();
  }

  Future<void> addTransfer({
    required String id,
    required String hostId,
    required TransferDirection direction,
    required String name,
    required int size,
    DateTime? now,
  }) => _db
      .into(_db.transfers)
      .insert(
        TransfersCompanion.insert(
          id: id,
          hostId: hostId,
          direction: direction,
          name: name,
          size: size,
          state: TransferState.queued,
          createdAt: (now ?? DateTime.now()).millisecondsSinceEpoch,
        ),
      );

  Future<void> updateTransfer(
    String id, {
    required TransferState state,
    String? code,
    String? name,
    int? size,
    String? savedUri,
  }) {
    final finished = state != TransferState.queued && state != TransferState.running;
    return (_db.update(_db.transfers)..where((t) => t.id.equals(id))).write(
      TransfersCompanion(
        state: Value(state),
        code: Value(code),
        name: Value.absentIfNull(name),
        size: Value.absentIfNull(size),
        savedUri: Value.absentIfNull(savedUri),
        finishedAt: Value(finished ? DateTime.now().millisecondsSinceEpoch : null),
      ),
    );
  }

  /// Transfers can't be continued after the process has ended: the permission to read a
  /// shared file ended with it.
  Future<void> failInterrupted() =>
      (_db.update(_db.transfers)
            ..where((t) => t.state.isInValues([TransferState.queued, TransferState.running])))
          .write(
            TransfersCompanion(
              state: const Value(TransferState.failed),
              code: const Value('interrupted'),
              finishedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );

  Future<void> clearTransfers() =>
      (_db.delete(_db.transfers)..where(
            (t) => t.state.isNotInValues([TransferState.queued, TransferState.running]),
          ))
          .go();
}
