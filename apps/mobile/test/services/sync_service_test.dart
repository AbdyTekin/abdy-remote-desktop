import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/history_repository.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/settings_repository.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/services/server_directory.dart';
import 'package:ard_mobile/src/services/sync_service.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

/// One phone with its own database, talking to a shared server.
class _Phone {
  _Phone(this.db, this.records, this.sync);

  static Future<_Phone> create(FakeServerApi api, FakeHost host) async {
    final db = testDatabase();
    await addHost(db, host);
    late DateTime Function() clock;
    clock = DateTime.now;
    final records = SyncedRepository(db, clock: () => clock());
    final sync = SyncService(
      directory: ServerDirectory(
        identity: await DeviceIdentity.generate(),
        deviceName: 'Telefon',
        hosts: HostRepository(db),
        connect: ({required identity, required server, required deviceName, required keyFor}) =>
            FakeSignaling(identity: identity, hosts: [host]),
      ),
      hosts: HostRepository(db),
      records: records,
      history: HistoryRepository(db),
      settings: SettingsRepository(db),
      apiFor: (_) => api,
    );
    return _Phone(db, records, sync).._setClock = (c) => clock = c;
  }

  final AppDatabase db;
  final SyncedRepository records;
  final SyncService sync;
  late void Function(DateTime Function() clock) _setClock;

  set time(int ms) => _setClock(() => DateTime.fromMillisecondsSinceEpoch(ms));

  Future<void> run() => sync.syncServer(testServer.toString());

  Future<List<String>> names(String hostId) async => [
    for (final macro in await records.macros(hostId)) macro.name,
  ];
}

void main() {
  late FakeServerApi api;
  late FakeHost host;
  late _Phone phone;

  setUp(() async {
    api = FakeServerApi();
    host = await testHost();
    phone = await _Phone.create(api, host);
  });

  Macro macro(String name, {String id = 'm1'}) =>
      Macro(id: id, hostId: host.id, name: name, steps: const [MacroDelay(100)]);

  test('changes made offline wait and are uploaded later', () async {
    api.error = 'unreachable';
    await phone.records.saveMacro(macro('Bir'));
    await phone.run();
    expect(api.items, isEmpty);
    expect(await phone.records.pending([host.id]), hasLength(1));

    api.error = null;
    await phone.run();
    expect(api.items, hasLength(1));
    expect(await phone.records.pending([host.id]), isEmpty);
  });

  test('a new phone gets everything back after pairing', () async {
    await phone.records.saveMacro(macro('Bir'));
    await phone.records.saveMacro(macro('İki', id: 'm2'));
    await phone.run();

    final newPhone = await _Phone.create(api, host);
    await newPhone.run();
    expect(await newPhone.names(host.id), unorderedEquals(['Bir', 'İki']));
    expect(await newPhone.records.pending([host.id]), isEmpty);
  });

  test('the newest change wins on both sides', () async {
    phone.time = 1000;
    await phone.records.saveMacro(macro('eski'));
    api.store(macroItem(host.id, 'm1', updatedAt: 2000, name: 'yeni'));
    await phone.run();
    expect(await phone.names(host.id), ['yeni']);

    phone.time = 3000;
    await phone.records.saveMacro(macro('en yeni'));
    await phone.run();
    expect(api.items.values.single.$2.data['name'], 'en yeni');
  });

  test('an older change from the server does not undo a local one', () async {
    phone.time = 5000;
    await phone.records.saveMacro(macro('yerel'));
    await phone.records.applyRemote([macroItem(host.id, 'm1', updatedAt: 4000, name: 'uzak')]);
    expect(await phone.names(host.id), ['yerel']);
  });

  test('a deleted macro stays deleted', () async {
    phone.time = 1000;
    await phone.records.saveMacro(macro('Bir'));
    await phone.run();
    phone.time = 2000;
    await phone.records.deleteMacro(macro('Bir'));
    // The server's older copy arrives before the deletion was uploaded.
    await phone.records.applyRemote([macroItem(host.id, 'm1', updatedAt: 1000)]);
    expect(await phone.names(host.id), isEmpty);
    await phone.run();
    expect(api.items.values.single.$2.deleted, isTrue);

    final other = await _Phone.create(api, host);
    await other.run();
    expect(await other.names(host.id), isEmpty);
  });

  test('a clock that was set back still produces a newer version', () async {
    phone.time = 9000;
    await phone.records.saveMacro(macro('Bir'));
    phone.time = 10;
    await phone.records.saveMacro(macro('İki'));
    expect((await phone.records.pending([host.id])).single.updatedAt, 9001);
  });

  test('a change during the upload is not lost', () async {
    phone.time = 1000;
    await phone.records.saveMacro(macro('Bir'));
    final uploaded = await phone.records.pending([host.id]);
    phone.time = 1500;
    await phone.records.saveMacro(macro('İki'));
    await phone.records.confirm(uploaded);
    expect((await phone.records.pending([host.id])).single.data['name'], 'İki');
  });

  test('records of unknown computers are ignored', () async {
    final stranger = await testHost(name: 'Yabancı');
    await phone.records.applyRemote([macroItem(stranger.id, 'x', updatedAt: 1)]);
    expect(await phone.names(stranger.id), isEmpty);
  });

  test('pairing another PC fetches records older than the last position', () async {
    final second = await testHost(name: 'Ofis');
    api
      ..store(macroItem(second.id, 'o1', updatedAt: 1, name: 'Ofis makrosu'))
      ..store(macroItem(host.id, 'm1', updatedAt: 2));
    await phone.run();
    await addHost(phone.db, second);
    await phone.run();
    expect(await phone.names(second.id), isEmpty);
    await phone.sync.restart(testServer);
    await phone.run();
    expect(await phone.names(second.id), ['Ofis makrosu']);
  });

  test('sessions are uploaded once', () async {
    final entry = SessionLogEntry(
      id: 's1',
      hostId: host.id,
      startedAt: 1,
      durationSeconds: 60,
      mode: SessionMode.screen,
      connection: ConnectionKind.local,
      endReason: 'clientLeft',
      averageRttMs: 12,
    );
    await HistoryRepository(phone.db).addSession(entry);
    await phone.run();
    await phone.run();
    expect(api.sessions.single.toJson(), entry.toJson());
  });
}
