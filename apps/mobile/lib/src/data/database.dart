import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'converters.dart';
import 'database.steps.dart';
import 'tables.dart';

part 'database.g.dart';

/// The phone's own storage (FR-60, PRD 7.4). Everything the home screen needs is here, so
/// the list opens without a network and without the server.
@DriftDatabase(
  tables: [
    Hosts,
    SessionLogs,
    ShortcutLayouts,
    Macros,
    Transfers,
    Settings,
    SyncQueue,
    RestoredItems,
    SyncVersions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'ard'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.addColumn(schema.transfers, schema.transfers.savedUri);
        await m.createIndex(schema.sessionLogsByHost);
      },
      from2To3: (m, schema) async {
        await m.createTable(schema.restoredItems);
        await m.createTable(schema.syncVersions);
        // The three places that knew the time of a record until now. A deletion that was
        // already uploaded left no trace; everything else is remembered. Records that
        // are here already stay trusted: this phone has been running them.
        await customStatement('''
          INSERT INTO sync_versions (host_id, kind, item_id, updated_at)
          SELECT host_id, kind, item_id, max(updated_at) FROM (
            SELECT host_id, 'macro' AS kind, id AS item_id, updated_at FROM macros
            UNION ALL
            SELECT host_id, 'shortcutLayout', id, updated_at FROM shortcut_layouts
            UNION ALL
            SELECT host_id, kind, item_id, updated_at FROM sync_queue
          ) GROUP BY host_id, kind, item_id''');
      },
    ),
  );
}
