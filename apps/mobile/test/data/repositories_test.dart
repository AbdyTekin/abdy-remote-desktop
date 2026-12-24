import 'package:ard_mobile/src/data/app_settings.dart';
import 'package:ard_mobile/src/data/history_repository.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/settings_repository.dart';
import 'package:ard_mobile/src/data/shortcut_layout.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/data/tables.dart';
import 'package:ard_mobile/src/session/gesture_engine.dart' show PointerMode;
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  group('hosts', () {
    test('pairing again keeps the chosen name and the history', () async {
      final db = testDatabase();
      final host = await testHost();
      final hosts = HostRepository(db);
      await addHost(db, host);
      await hosts.rename(host.id, '  Çalışma odası ');
      await hosts.markRevoked(host.id);
      await addHost(db, host, server: Uri.parse('https://other.example.ts.net'));
      final row = (await hosts.all()).single;
      expect(row.displayName, 'Çalışma odası');
      expect(row.revoked, isFalse);
      expect(row.serverUrl.host, 'other.example.ts.net');
      expect(row.key.deviceId, host.id);
    });

    test('an empty name goes back to the one of the PC', () async {
      final db = testDatabase();
      final host = await testHost();
      await addHost(db, host);
      await HostRepository(db).rename(host.id, 'X');
      await HostRepository(db).rename(host.id, '   ');
      expect((await HostRepository(db).byId(host.id))!.displayName, 'Dizüstü');
    });

    test('removing a PC removes everything that belongs to it', () async {
      final db = testDatabase();
      final host = await testHost();
      final other = await testHost(name: 'Ofis');
      await addHost(db, host);
      await addHost(db, other);
      final records = SyncedRepository(db);
      for (final h in [host, other]) {
        await records.saveMacro(
          Macro(id: 'm', hostId: h.id, name: 'M', steps: const [MacroDelay(1)]),
        );
        await records.saveLayout(h.id, ShortcutLayout.standard);
      }
      await HostRepository(db).remove(host.id);
      expect((await HostRepository(db).all()).single.id, other.id);
      expect(await records.macros(host.id), isEmpty);
      expect(await records.macros(other.id), hasLength(1));
      expect(await records.pending([host.id]), isEmpty);
    });
  });

  group('settings', () {
    test('survive a restart', () async {
      final db = testDatabase();
      final repository = SettingsRepository(db);
      await repository.save(
        const AppSettings(
          language: AppLanguage.en,
          pointerMode: PointerMode.touch,
          pointerSensitivity: 1.7,
          haptics: false,
          lockEnabled: false,
          widgetHostId: 'h',
        ),
      );
      final loaded = await repository.load();
      expect(loaded.toMap(), {
        ...const AppSettings().toMap(),
        'language': 'en',
        'pointerMode': 'touch',
        'pointerSensitivity': '1.7',
        'haptics': 'false',
        'lockEnabled': 'false',
        'widgetHostId': 'h',
      });
    });

    test('damaged values fall back to the defaults', () {
      final settings = AppSettings.fromMap(const {
        'language': 'xx',
        'pointerSensitivity': 'NaN?',
        'scrollSensitivity': '900',
        'lockEnabled': 'maybe',
      });
      expect(settings.language, AppLanguage.system);
      expect(settings.pointerSensitivity, 1);
      expect(settings.scrollSensitivity, AppSettings.maxSensitivity);
      expect(settings.lockEnabled, isTrue);
    });
  });

  group('macros', () {
    test('every kind of step survives storage', () {
      const macro = Macro(
        id: 'm',
        hostId: 'h',
        name: 'Sunum',
        icon: MacroIcon.play,
        color: MacroColor.orange,
        position: 3,
        steps: [
          MacroKeys([RemoteKey.win, RemoteKey.d]),
          MacroText('ğüşıİöç'),
          MacroDelay(500),
          MacroOpenApp('slides'),
          MacroMedia(MediaAction.playPause),
        ],
      );
      final copy = Macro.fromData(hostId: 'h', id: 'm', data: macro.toData());
      expect(copy.toData(), macro.toData());
    });

    test('a macro with an unknown step is not run half-way', () {
      final data = {
        'name': 'Yeni',
        'steps': [
          {'t': 'shell', 'cmd': 'x'},
        ],
      };
      expect(
        () => Macro.fromData(hostId: 'h', id: 'm', data: data),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('order is stored', () async {
      final db = testDatabase();
      final records = SyncedRepository(db);
      for (final (index, name) in ['A', 'B', 'C'].indexed) {
        await records.saveMacro(
          Macro(id: name, hostId: 'h', name: name, position: index, steps: const [MacroDelay(1)]),
        );
      }
      final macros = await records.macros('h');
      await records.reorderMacros([macros[2], macros[0], macros[1]]);
      expect((await records.macros('h')).map((m) => m.name), ['C', 'A', 'B']);
    });
  });

  test('a shortcut bar survives storage; a damaged one falls back', () async {
    final db = testDatabase();
    final records = SyncedRepository(db);
    expect(await records.watchLayout('h').first, ShortcutLayout.standard);
    const layout = ShortcutLayout([
      Shortcut([RemoteKey.ctrl]),
      Shortcut([RemoteKey.ctrl, RemoteKey.shift, RemoteKey.escape]),
    ]);
    await records.saveLayout('h', layout);
    expect((await records.watchLayout('h').first).shortcuts, layout.shortcuts);
    expect(
      () => ShortcutLayout.fromData(const {
        'shortcuts': [
          {
            'keys': ['nope'],
          },
        ],
      }),
      throwsA(isA<ProtocolException>()),
    );
  });

  test('transfers that were running when the app ended are marked', () async {
    final db = testDatabase();
    final history = HistoryRepository(db);
    for (final id in ['a', 'b']) {
      await history.addTransfer(
        id: id,
        hostId: 'h',
        direction: TransferDirection.send,
        name: 'x',
        size: 1,
      );
    }
    await history.updateTransfer('b', state: TransferState.done);
    await history.failInterrupted();
    final rows = {for (final row in await history.watchTransfers().first) row.id: row};
    expect(rows['a']!.state, TransferState.failed);
    expect(rows['a']!.code, 'interrupted');
    expect(rows['b']!.state, TransferState.done);
  });
}
