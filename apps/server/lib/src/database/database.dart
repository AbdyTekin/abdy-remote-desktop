import 'dart:async';
import 'dart:io';

import 'package:postgres/postgres.dart';

import '../config.dart';
import '../logger.dart';
import 'migrations.dart';

/// The connection pool. Broken connections are replaced by the pool, so a restart of the
/// database only fails the queries that were running at that moment.
class Database {
  Database._(this.pool);

  static const Duration _firstRetryDelay = Duration(milliseconds: 500);
  static const Duration _maxRetryDelay = Duration(seconds: 5);

  final Pool<void> pool;

  /// Waits for the database, which may start later than this server, and migrates it.
  static Future<Database> open(
    ServerConfig config,
    Logger logger, {
    Duration patience = const Duration(minutes: 2),
  }) async {
    final pool = Pool<void>.withEndpoints(
      [config.database],
      settings: PoolSettings(
        applicationName: 'ard-server',
        maxConnectionCount: 8,
        connectTimeout: const Duration(seconds: 5),
        queryTimeout: const Duration(seconds: 5),
        idleCheckAfter: const Duration(seconds: 5),
        sslMode: config.databaseSsl,
      ),
    );
    final waited = Stopwatch()..start();
    var delay = _firstRetryDelay;
    while (true) {
      try {
        final version = await migrate(pool);
        logger.info('database_ready', {'schema': version});
        return Database._(pool);
      } on Exception catch (error) {
        if (!_isTemporary(error) || waited.elapsed + delay > patience) {
          await pool.close(force: true);
          rethrow;
        }
        logger.warning('database_unavailable', {'retryMs': delay.inMilliseconds});
        await Future<void>.delayed(delay);
        delay = delay * 2 > _maxRetryDelay ? _maxRetryDelay : delay * 2;
      }
    }
  }

  static bool _isTemporary(Exception error) => switch (error) {
    // Class 08: connection problem. 57P03: the database is still starting.
    ServerException(:final code) => code == null || code.startsWith('08') || code == '57P03',
    PgException() || SocketException() || TimeoutException() => true,
    _ => false,
  };

  Future<bool> isReachable() async {
    try {
      await pool.execute('SELECT 1', timeout: const Duration(seconds: 2));
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> close() => pool.close();
}
