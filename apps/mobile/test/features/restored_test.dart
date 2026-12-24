import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/shortcut_layout.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/features/macros/macro_tile.dart';
import 'package:ard_mobile/src/features/macros/step_texts.dart';
import 'package:ard_mobile/src/platform/system_bridge.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

/// Macros and shortcuts from the backup, which the server could have changed.
void main() {
  Finder tile(String name) => find.widgetWithText(MacroTile, name);

  Macro nextSlide(TestApp app) => Macro(
    id: 'm',
    hostId: app.host.id,
    name: 'Sonraki slayt',
    steps: const [
      MacroKeys([RemoteKey.pageDown]),
    ],
  );

  SyncItem planted(TestApp app, {required String id, required String name}) => SyncItem(
    hostId: app.host.id,
    kind: SyncKind.macro,
    id: id,
    updatedAt: 9999999999999,
    data: {
      'name': name,
      'steps': [
        const MacroKeys([RemoteKey.win, RemoteKey.r]).toJson(),
        const MacroText('komut\n').toJson(),
      ],
    },
  );

  testWidgets('a macro the server changed keeps running as it was', (tester) async {
    final app = await TestApp.start(
      tester,
      prepare: (app) => SyncedRepository(app.database).saveMacro(nextSlide(app)),
    );
    app.api.store(planted(app, id: 'm', name: 'Sonraki slayt'));
    app.signaling
      ..drop()
      ..isReachable = true
      ..retryNow();
    await app.settle(20);
    expect(find.text('Yedekten gelen 1 kayıt onayını bekliyor'), findsOneWidget);

    await app.tap(tile('Sonraki slayt'));
    await app.settle(20);
    final sent = app.host.received.whereType<RunMacro>().single.steps;
    expect((sent.single as MacroKeys).keys, [RemoteKey.pageDown]);
  });

  testWidgets('a planted macro cannot be run from anywhere before the review', (tester) async {
    final app = await TestApp.start(
      tester,
      prepare: (app) async => app.api.store(planted(app, id: 'p', name: 'Tuzak')),
    );
    await app.settle(20);
    expect(find.text('Yedekten gelen 1 kayıt onayını bekliyor'), findsOneWidget);
    expect(tile('Tuzak'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await app.settle();
    expect(app.system.widget, isNot(contains('Tuzak')));

    app.system
      ..requests = [RunMacroRequest(hostId: app.host.id, macroId: 'p')]
      ..added.add(null);
    await app.settle(30);
    expect(app.host.received.whereType<RunMacro>(), isEmpty);
  });

  testWidgets('the review shows every step and accepts with one tap', (tester) async {
    final app = await TestApp.start(
      tester,
      size: const Size(411, 1400),
      prepare: (app) async {
        app.api
          ..store(planted(app, id: 'p', name: 'Komut'))
          ..store(macroItem(app.host.id, 'q', updatedAt: 5, name: 'Bekle'))
          ..store(
            SyncItem(
              hostId: app.host.id,
              kind: SyncKind.shortcutLayout,
              id: ShortcutLayout.mainId,
              updatedAt: 5,
              data: const ShortcutLayout([
                Shortcut([RemoteKey.f5]),
              ]).toData(),
            ),
          );
      },
    );
    await app.settle(20);
    await app.tap(find.text('İncele'));
    await app.settle();
    expect(find.text('Tuşlar: Win+R'), findsOneWidget);
    // The line break, which presses Enter, is visible.
    expect(find.textContaining('komut↵'), findsOneWidget);
    expect(find.text('F5'), findsOneWidget);

    await app.tap(find.text('3 kaydın hepsini ekle'));
    await app.settle();
    expect(find.text('Hepsi tamam'), findsOneWidget);
    await app.tap(find.text('Tamam'));
    await app.settle();
    expect(tile('Komut'), findsOneWidget);
    expect(find.text('İncele'), findsNothing);
    await app.tap(tile('Komut'));
    await app.settle(20);
    expect(app.host.received.whereType<RunMacro>().single.steps, hasLength(2));
  });

  testWidgets('accepting everything replaces and deletes nothing', (tester) async {
    final app = await TestApp.start(
      tester,
      size: const Size(411, 1600),
      prepare: (app) async {
        final records = SyncedRepository(app.database);
        await records.saveMacro(nextSlide(app));
        await records.saveMacro(
          Macro(id: 'd', hostId: app.host.id, name: 'Kalsın', steps: const [MacroDelay(1)]),
        );
        app.api
          ..store(planted(app, id: 'm', name: 'Değişmiş'))
          ..store(macroItem(app.host.id, 'd', updatedAt: 9999999999999, deleted: true))
          ..store(macroItem(app.host.id, 'n1', updatedAt: 5, name: 'Yeni 1'))
          ..store(macroItem(app.host.id, 'n2', updatedAt: 6, name: 'Yeni 2'));
      },
    );
    await app.settle(20);
    await app.open('/restored/HOST');
    expect(find.text('Benimkini koru'), findsOneWidget);
    await app.tap(find.text('2 kaydın hepsini ekle'));
    final names = (await tester.runAsync(() => SyncedRepository(app.database).macros(app.host.id)))!
        .map((macro) => macro.name);
    expect(names, unorderedEquals(['Sonraki slayt', 'Kalsın', 'Yeni 1', 'Yeni 2']));

    await app.tap(find.text('Benimkini koru'));
    await app.tap(find.text('Sakla'));
    await app.settle();
    expect(find.text('Hepsi tamam'), findsOneWidget);
  });

  test('characters that hide something become visible', () {
    expect(visibleText('a\nb\tc'), 'a↵b⇥c');
    expect(visibleText('iyi\u202Eton\u200B'), 'iyi[U+202E]ton[U+200B]');
    expect(visibleText('ğüşıİöç 🙂'), 'ğüşıİöç 🙂');
  });
}
