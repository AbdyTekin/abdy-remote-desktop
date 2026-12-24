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
  tables: [Hosts, SessionLogs, ShortcutLayouts, Macros, Transfers, Settings, SyncQueue],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'ard'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.addColumn(schema.transfers, schema.transfers.savedUri);
        await m.createIndex(schema.sessionLogsByHost);
      },
    ),
  );
}
