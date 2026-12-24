import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../dev/src/fake_host.dart';

export '../../dev/src/fake_host.dart';
export '../../dev/src/fake_platform.dart';

final Uri testServer = Uri.parse('https://ard.example.ts.net');

/// A database that lives in memory and is closed after the test.
AppDatabase testDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final database = AppDatabase(
    DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
  );
  addTearDown(database.close);
  return database;
}

Future<void> addHost(AppDatabase database, FakeHost host, {Uri? server}) =>
    HostRepository(database)
        .addPaired(key: host.identity.publicKey, server: server ?? testServer, name: host.name);

/// A fast host with nothing to wait for.
Future<FakeHost> testHost({String name = 'Dizüstü'}) async =>
    (await FakeHost.create(name: name))..delay = Duration.zero;

/// Lets everything that is already scheduled happen.
Future<void> settle([int rounds = 20]) async {
  for (var i = 0; i < rounds; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Waits until [condition] is true, at most two seconds.
Future<void> waitFor(bool Function() condition, {String? reason}) async {
  for (var i = 0; i < 400; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail(reason ?? 'condition never became true');
}

SyncItem macroItem(
  String hostId,
  String id, {
  required int updatedAt,
  String name = 'Makro',
  bool deleted = false,
}) => SyncItem(
  hostId: hostId,
  kind: SyncKind.macro,
  id: id,
  updatedAt: updatedAt,
  deleted: deleted,
  data: deleted
      ? const {}
      : {
          'name': name,
          'icon': 'bolt',
          'color': 'teal',
          'position': 0,
          'steps': [const MacroDelay(100).toJson()],
        },
);
