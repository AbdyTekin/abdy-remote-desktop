import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/tables.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/app/generated/schema.dart';
import 'generated/app/generated/schema_v1.dart' as v1;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('every old version becomes exactly the current schema', () async {
    final current = GeneratedHelper.versions.last;
    for (final version in GeneratedHelper.versions.where((v) => v < current)) {
      final connection = await verifier.startAt(version);
      final database = AppDatabase(connection);
      await verifier.migrateAndValidate(database, current);
      await database.close();
    }
  });

  test('version 1 data survives the update', () async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    await old.customStatement(
      'INSERT INTO hosts (id, server, public_key, name, paired_at) '
      "VALUES ('h1', 'https://ard.example.ts.net', 'key', 'Dizüstü', 5)",
    );
    await old.customStatement(
      'INSERT INTO transfers (id, host_id, direction, name, size, state, created_at) '
      "VALUES ('t1', 'h1', 'receive', 'notlar.txt', 12, 'done', 7)",
    );
    await old.customStatement(
      'INSERT INTO macros (host_id, id, position, data, updated_at) '
      "VALUES ('h1', 'm1', 0, '{}', 40)",
    );
    await old.customStatement(
      'INSERT INTO sync_queue (host_id, kind, item_id, updated_at, data, deleted) '
      "VALUES ('h1', 'macro', 'm2', 50, '{}', 1)",
    );
    await old.close();

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    final host = await database.select(database.hosts).getSingle();
    final transfer = await database.select(database.transfers).getSingle();
    expect(host.name, 'Dizüstü');
    expect(host.apps, isEmpty);
    expect(transfer.state, TransferState.done);
    expect(transfer.savedUri, isNull);
    // The memory that protects against old versions starts with what was known.
    final versions = {
      for (final row in await database.select(database.syncVersions).get())
        row.itemId: row.updatedAt,
    };
    expect(versions, {'m1': 40, 'm2': 50});
  });
}
