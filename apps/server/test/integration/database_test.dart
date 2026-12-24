import 'package:ard_server/ard_server.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

import '../support/harness.dart';

void main() {
  group('migrations', () {
    late TestServer server;
    late Pool<void> pool;

    setUp(() async {
      server = await TestServer.start();
      pool = Pool.withEndpoints([
        server.config.database,
      ], settings: const PoolSettings(sslMode: SslMode.disable, maxConnectionCount: 4));
    });
    tearDown(() async {
      await pool.close();
      await server.dispose();
    });

    test('run once, also when several servers start together', () async {
      final versions = await Future.wait([for (var i = 0; i < 4; i++) migrate(pool)]);
      expect(versions, everyElement(kMigrations.length));
      final rows = await server.query('SELECT version FROM schema_migrations ORDER BY version');
      expect(rows.map((row) => row[0]), [for (var i = 1; i <= kMigrations.length; i++) i]);
    });

    test('a failing step leaves nothing behind', () async {
      await expectLater(
        migrate(pool, migrations: [...kMigrations, 'CREATE TABLE extra (id int); SELECT nope']),
        throwsA(isA<ServerException>()),
      );
      expect(await server.query("SELECT 1 FROM pg_tables WHERE tablename = 'extra'"), isEmpty);
    });

    test('a schema from a newer server is refused', () async {
      await server.query('INSERT INTO schema_migrations (version) VALUES (999)');
      await expectLater(migrate(pool), throwsStateError);
    });

    test('dropped database connections are replaced', () async {
      final phone = await server.phone();
      final rest = server.rest(phone);
      expect((await rest.call('GET', '/v1/devices')).$1, 200);
      await server.query(
        'SELECT pg_terminate_backend(pid) FROM pg_stat_activity '
        "WHERE datname = current_database() AND application_name = 'ard-server'",
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect((await rest.call('GET', '/v1/devices')).$1, 200);
    });
  }, skip: needsDatabase);
}
