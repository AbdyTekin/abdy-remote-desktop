import 'package:ard_protocol/ard_protocol.dart';
import 'package:postgres/postgres.dart';

/// History of finished sessions (FR-63).
class SessionLogRepository {
  const SessionLogRepository(this._pool);

  final Pool<void> _pool;

  /// Storing the same entry again is a no-op, so a phone can safely retry.
  Future<void> add(String clientId, SessionLogEntry entry) async {
    await _pool.execute(
      Sql.named('''
        INSERT INTO session_logs (client_id, id, host_id, started_at, duration, mode,
                                  connection, end_reason, rtt, first_frame)
        VALUES (@client, @id, @host, @started:int8, @duration:int8, @mode,
                @connection, @reason, @rtt:int8, @frame:int8)
        ON CONFLICT DO NOTHING'''),
      parameters: {
        'client': clientId,
        'id': entry.id,
        'host': entry.hostId,
        'started': entry.startedAt,
        'duration': entry.durationSeconds,
        'mode': entry.mode.name,
        'connection': entry.connection.name,
        'reason': entry.endReason,
        'rtt': entry.averageRttMs,
        'frame': entry.firstFrameMs,
      },
    );
  }

  /// Newest first, for the hosts [deviceId] is paired with or for the host itself.
  Future<List<SessionLogEntry>> recent(String deviceId, {required int limit}) async {
    final rows = await _pool.execute(
      Sql.named('''
        SELECT id, host_id, started_at, duration, mode, connection, end_reason, rtt, first_frame
        FROM session_logs
        WHERE host_id = @device OR host_id IN (
          SELECT host_id FROM pairings WHERE client_id = @device
        )
        ORDER BY started_at DESC, id
        LIMIT @limit:int4'''),
      parameters: {'device': deviceId, 'limit': limit},
    );
    return [
      for (final row in rows)
        SessionLogEntry(
          id: row[0]! as String,
          hostId: row[1]! as String,
          startedAt: row[2]! as int,
          durationSeconds: row[3]! as int,
          mode: SessionMode.values.byName(row[4]! as String),
          connection: ConnectionKind.values.byName(row[5]! as String),
          endReason: row[6]! as String,
          averageRttMs: row[7] as int?,
          firstFrameMs: row[8] as int?,
        ),
    ];
  }
}
