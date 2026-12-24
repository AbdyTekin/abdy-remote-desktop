import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/history_repository.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/restored_record.dart';
import 'package:ard_mobile/src/data/settings_repository.dart';
import 'package:ard_mobile/src/data/shortcut_layout.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/services/server_directory.dart';
import 'package:ard_mobile/src/services/sync_service.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

/// One phone with its own key and database, talking to a shared server.
class _Phone {
  _Phone(this.identity, this.db, this.records, this.sync);

  static Future<_Phone> create(FakeServerApi api, FakeHost host) async {
    final db = testDatabase();
    await addHost(db, host);
    final identity = await DeviceIdentity.generate();
    late DateTime Function() clock;
    clock = DateTime.now;
    final records = SyncedRepository(db, clock: () => clock());
    final sync = SyncService(
      identity: identity,
      directory: ServerDirectory(
        identity: identity,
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
    return _Phone(identity, db, records, sync).._setClock = (c) => clock = c;
  }

  final DeviceIdentity identity;
  final AppDatabase db;
  final SyncedRepository records;
  final SyncService sync;
  late void Function(DateTime Function() clock) _setClock;

  set time(int ms) => _setClock(() => DateTime.fromMillisecondsSinceEpoch(ms));

  Future<void> run() => sync.syncServer(testServer.toString());

  /// What can run on the PC.
  Future<List<String>> names(String hostId) async => [
    for (final macro in await records.macros(hostId)) macro.name,
  ];

  /// What waits for the user.
  Future<List<RestoredRecord>> restored(String hostId) => records.watchRestored(hostId).first;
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

  Macro macro(String name, {String id = 'm1', int position = 0}) => Macro(
    id: id,
    hostId: host.id,
    name: name,
    position: position,
    steps: const [MacroDelay(100)],
  );

  /// Takes the only record from the server's shelf, to be tampered with.
  SyncItem onServer() => api.items.values.single.$2;

  group('backup', () {
    test('changes made offline wait and are uploaded later, signed', () async {
      api.error = 'unreachable';
      await phone.records.saveMacro(macro('Bir'));
      await phone.run();
      expect(api.items, isEmpty);
      expect(await phone.records.pending([host.id]), hasLength(1));

      api.error = null;
      await phone.run();
      expect((await openSyncItem(onServer(), phone.identity.publicKey)).isOwn, isTrue);
      expect(await phone.records.pending([host.id]), isEmpty);
    });

    test('our own record coming back changes nothing and asks nothing', () async {
      await phone.records.saveMacro(macro('Bir'));
      await phone.run();
      await phone.sync.restart(testServer);
      await phone.run();
      expect(await phone.names(host.id), ['Bir']);
      expect(await phone.restored(host.id), isEmpty);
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

    test('a macro that is too long is refused when it is saved', () async {
      final steps = [for (var i = 0; i < 34; i++) MacroText('x' * 1000)];
      await expectLater(
        phone.records.saveMacro(Macro(id: 'big', hostId: host.id, name: 'Uzun', steps: steps)),
        throwsA(isA<RecordTooLargeException>()),
      );
      expect(await phone.names(host.id), isEmpty);
    });

    test('an old oversized record does not hold up the others', () async {
      await phone.records.saveMacro(macro('Küçük'));
      // As an earlier version of the app could have stored it.
      await phone.db
          .into(phone.db.syncQueue)
          .insert(
            SyncQueueCompanion.insert(
              hostId: host.id,
              kind: SyncKind.macro,
              itemId: 'big',
              updatedAt: 1,
              data: {'name': 'x' * SyncItem.maxDataLength},
              deleted: false,
            ),
          );
      await phone.run();
      expect(api.items.values.map((e) => e.$2.id), ['m1']);
      expect(await phone.records.pending([host.id]), isEmpty);
    });

    test('many large records are sent in several requests', () async {
      for (var i = 0; i < 40; i++) {
        await phone.records.saveMacro(
          Macro(
            id: 'm$i',
            hostId: host.id,
            name: '$i',
            steps: [for (var j = 0; j < 28; j++) MacroText('ş' * 1000)],
          ),
        );
      }
      await phone.run();
      expect(api.items, hasLength(40));
    });

    test('a server that refuses our records still delivers its own', () async {
      final other = await _Phone.create(api, host);
      await other.records.saveMacro(macro('Diğer', id: 'm2'));
      await other.run();
      api.refuseUploads = true;
      await phone.records.saveMacro(macro('Bir'));
      await phone.run();
      expect((await phone.restored(host.id)).single.macro!.name, 'Diğer');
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
  });

  group('restoring on a new phone', () {
    late _Phone newPhone;

    setUp(() async {
      await phone.records.saveMacro(macro('Bir'));
      await phone.records.saveMacro(macro('İki', id: 'm2', position: 1));
      await phone.records.saveLayout(
        host.id,
        const ShortcutLayout([
          Shortcut([RemoteKey.f5]),
        ]),
      );
      await phone.run();
      newPhone = await _Phone.create(api, host);
      await newPhone.run();
    });

    test('everything comes back, but takes effect only after approval', () async {
      expect(await newPhone.names(host.id), isEmpty);
      expect(
        (await newPhone.records.watchLayout(host.id).first).shortcuts,
        ShortcutLayout.standard.shortcuts,
      );
      final restored = await newPhone.restored(host.id);
      expect(restored, hasLength(3));

      await newPhone.records.approve(restored);
      expect(await newPhone.names(host.id), ['Bir', 'İki']);
      expect((await newPhone.records.watchLayout(host.id).first).shortcuts, const [
        Shortcut([RemoteKey.f5]),
      ]);
      expect(await newPhone.restored(host.id), isEmpty);
    });

    test('approved records are signed again and need no second review', () async {
      await newPhone.records.approve(await newPhone.restored(host.id));
      await newPhone.run();
      for (final (_, item) in api.items.values) {
        expect((await openSyncItem(item, newPhone.identity.publicKey)).isOwn, isTrue);
      }
      await newPhone.sync.restart(testServer);
      await newPhone.run();
      expect(await newPhone.restored(host.id), isEmpty);
      // The first phone has the same content already.
      await phone.run();
      expect(await phone.restored(host.id), isEmpty);
    });

    test('a declined record is gone for good', () async {
      final record = (await newPhone.restored(host.id))
          .firstWhere((record) => record.macro?.name == 'Bir');
      await newPhone.records.decline(record);
      await newPhone.run();
      await newPhone.sync.restart(testServer);
      await newPhone.run();
      final left = await newPhone.restored(host.id);
      expect(left.map((record) => record.macro?.name), isNot(contains('Bir')));
      expect(left, hasLength(2));
    });

    test('only what was shown is approved', () async {
      final shown = await newPhone.restored(host.id);
      phone.time = DateTime.now().millisecondsSinceEpoch + 60000;
      await phone.records.saveMacro(macro('Değişti'));
      await phone.run();
      await newPhone.run();
      await newPhone.records.approve(shown);
      expect(await newPhone.names(host.id), ['İki']);
      expect((await newPhone.restored(host.id)).single.macro!.name, 'Değişti');
    });
  });

  group('a server that tries to take control', () {
    const future = 9999999999999;

    setUp(() async {
      await phone.records.saveMacro(macro('Sonraki slayt'));
      await phone.run();
    });

    SyncItem altered(SyncItem item, {Map<String, Object?>? data, bool? deleted}) => SyncItem(
      hostId: item.hostId,
      kind: item.kind,
      id: item.id,
      updatedAt: future,
      data: data ?? item.data,
      deleted: deleted ?? item.deleted,
    );

    Future<void> expectUntouched() async {
      await phone.run();
      expect(await phone.names(host.id), ['Sonraki slayt']);
      expect((await phone.records.macros(host.id)).single.steps.single, isA<MacroDelay>());
    }

    const evil = [
      {
        't': 'keys',
        'keys': ['win', 'r'],
      },
      {'t': 'text', 's': 'powershell'},
    ];

    test('cannot change the steps of a macro, signed or not', () async {
      final item = onServer();
      final body = item.data['body']! as Map<String, Object?>;
      api.store(
        altered(
          item,
          data: {
            ...item.data,
            'at': future,
            'body': {...body, 'steps': evil},
          },
        ),
      );
      await expectUntouched();
      final proposal = (await phone.restored(host.id)).single;
      expect(proposal.replacesLocal, isTrue);
      expect(proposal.macro!.steps, hasLength(2));

      // Keeping the own version puts it back on the server.
      await phone.records.decline(proposal);
      expect(await phone.restored(host.id), isEmpty);
      expect((await phone.records.pending([host.id])).single.data['name'], 'Sonraki slayt');
    });

    test('cannot plant a macro', () async {
      api.store(
        SyncItem(
          hostId: host.id,
          kind: SyncKind.macro,
          id: 'planted',
          updatedAt: future,
          data: const {'name': 'Ses', 'steps': evil},
        ),
      );
      await expectUntouched();
      expect((await phone.restored(host.id)).single.macro!.name, 'Ses');
    });

    test('cannot delete a macro', () async {
      api.store(altered(onServer(), deleted: true));
      await expectUntouched();
      final proposal = (await phone.restored(host.id)).single;
      expect(proposal.isDeletion, isTrue);
      await phone.records.approve([proposal]);
      expect(await phone.names(host.id), isEmpty);
    });

    test('cannot swap the shortcut bar', () async {
      const layout = ShortcutLayout([
        Shortcut([RemoteKey.escape]),
      ]);
      await phone.records.saveLayout(host.id, layout);
      await phone.run();
      api.store(
        SyncItem(
          hostId: host.id,
          kind: SyncKind.shortcutLayout,
          id: ShortcutLayout.mainId,
          updatedAt: future,
          data: ShortcutLayout.standard.toData(),
        ),
      );
      await expectUntouched();
      expect((await phone.records.watchLayout(host.id).first).shortcuts, layout.shortcuts);
      expect(await phone.restored(host.id), hasLength(1));
    });

    test('cannot bring back an older version we have signed', () async {
      final old = onServer();
      await phone.records.saveMacro(macro('Yeni ad'));
      await phone.run();
      api.items.clear();
      api.store(altered(old));
      await phone.run();
      expect(await phone.names(host.id), ['Yeni ad']);
      expect(await phone.restored(host.id), isEmpty);
    });

    test('cannot revive a deleted macro, even after pairing again', () async {
      final old = onServer();
      await phone.records.deleteMacro((await phone.records.macros(host.id)).single);
      await phone.run();
      api.items.clear();
      api.store(altered(old));
      await phone.run();
      expect(await phone.names(host.id), isEmpty);

      await HostRepository(phone.db).remove(host.id);
      await addHost(phone.db, host);
      await phone.sync.restart(testServer);
      await phone.run();
      expect(await phone.names(host.id), isEmpty);
      expect(await phone.restored(host.id), isEmpty);
    });

    test('our latest version does come back after pairing again', () async {
      await HostRepository(phone.db).remove(host.id);
      await addHost(phone.db, host);
      await phone.sync.restart(testServer);
      await phone.run();
      expect(await phone.names(host.id), ['Sonraki slayt']);
      expect(await phone.restored(host.id), isEmpty);
    });

    test('cannot write records for a PC of another server', () async {
      final foreign = await testHost(name: 'Ofis');
      await addHost(phone.db, foreign, server: Uri.parse('https://other.example.ts.net'));
      api.store(macroItem(foreign.id, 'x', updatedAt: 5));
      await phone.run();
      expect(await phone.restored(foreign.id), isEmpty);
    });

    test('contents this version cannot show are not offered', () async {
      api.store(
        SyncItem(
          hostId: host.id,
          kind: SyncKind.macro,
          id: 'new',
          updatedAt: 5,
          data: const {
            'name': 'Yeni',
            'steps': [
              {'t': 'future'},
            ],
          },
        ),
      );
      await expectUntouched();
      expect(await phone.restored(host.id), isEmpty);
    });
  });

  test('another order alone needs no review', () async {
    await phone.records.saveMacro(macro('Bir', position: 3));
    await phone.run();
    final other = await _Phone.create(api, host);
    await other.records.saveMacro(macro('Bir', position: 1));
    await other.records.saveMacro(macro('Bir', position: 2));
    await other.run();
    await phone.sync.restart(testServer);
    await phone.run();
    expect(await phone.restored(host.id), isEmpty);
  });

  test('pairing another PC fetches records older than the last position', () async {
    final second = await testHost(name: 'Ofis');
    api
      ..store(macroItem(second.id, 'o1', updatedAt: 1, name: 'Ofis makrosu'))
      ..store(macroItem(host.id, 'm1', updatedAt: 2));
    await phone.run();
    await addHost(phone.db, second);
    await phone.run();
    expect(await phone.restored(second.id), isEmpty);
    await phone.sync.restart(testServer);
    await phone.run();
    expect((await phone.restored(second.id)).single.macro!.name, 'Ofis makrosu');
  });
}
