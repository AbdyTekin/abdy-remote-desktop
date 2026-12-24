import 'package:ard_mobile/src/app/app.dart';
import 'package:ard_mobile/src/app/providers.dart';
import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/shortcut_layout.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/features/macros/macro_tile.dart';
import 'package:ard_mobile/src/services/pairing_service.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

void main() {
  group('pairing', () {
    testWidgets('typing the code pairs the PC', (tester) async {
      final app = await TestApp.start(tester, isPaired: false);
      app.host.delay = const Duration(milliseconds: 60);
      await app.open('/pair/manual');
      await tester.enterText(find.byType(TextField).first, 'ard.example.ts.net');
      await tester.enterText(find.byType(TextField).last, 'abcd efgh jkmn');
      await tester.pump();
      final code = tester.widget<TextField>(find.byType(TextField).last).controller!;
      expect(code.text, 'ABCD-EFGH-JKMN');
      await tester.tap(find.text('Eşleştir'));
      await app.settle(4);
      expect(find.text("PC'de onayla"), findsOneWidget);
      // The code the PC shows as well, so that the user can compare.
      expect(find.text(deviceFingerprint(app.phone.deviceId)), findsOneWidget);
      await app.settle(20);
      expect(find.text('Dizüstü eşleşti'), findsOneWidget);
      await app.tap(find.text('Listeye dön'));
      expect(find.text('Çevrimiçi'), findsOneWidget);
    });

    testWidgets('a wrong code keeps the form filled in', (tester) async {
      final app = await TestApp.start(tester, isPaired: false);
      await app.open('/pair/manual');
      await tester.enterText(find.byType(TextField).first, 'https://ard.example.ts.net');
      await tester.enterText(find.byType(TextField).last, '000000000000');
      await tester.pump();
      await app.tap(find.text('Eşleştir'));
      await app.settle();
      expect(find.text('Bu kodla bekleyen PC yok'), findsOneWidget);
      expect(find.text('0000-0000-0000'), findsOneWidget);

      // Coming back starts afresh.
      Navigator.of(TestApp.navigator).pop();
      await tester.pump();
      app.container.read(routerProvider).push('/pair/manual').ignore();
      await app.settle();
      expect(find.text('Bu kodla bekleyen PC yok'), findsNothing);
    });

    testWidgets('the camera page handles foreign codes and refusals', (tester) async {
      final app = await TestApp.start(tester, isPaired: false);
      await app.open('/pair');
      app.scan('https://example.com/menu');
      await app.settle();
      expect(find.text('Farklı bir QR kod'), findsOneWidget);
      await app.tap(find.text('Yeniden tara'));

      app.host.pairingRejection = 'declined';
      app.scan(
        PairingLink(
          server: testServer,
          code: FakeHost.pairingCode,
          hostKey: app.host.identity.publicKey,
        ).encode(),
      );
      await app.settle(20);
      expect(find.text('İstek reddedildi'), findsOneWidget);
    });

    testWidgets('pairing brings back macros from the server', (tester) async {
      final app = await TestApp.start(tester, isPaired: false);
      app.api.store(macroItem(app.host.id, 'm1', updatedAt: 5, name: 'Yedekteki makro'));
      await app.open('/pair/manual');
      await tester.enterText(find.byType(TextField).first, 'https://ard.example.ts.net');
      await tester.enterText(find.byType(TextField).last, 'ABCDEFGHJKMN');
      await tester.pump();
      await app.tap(find.text('Eşleştir'));
      await app.settle(20);
      await app.tap(find.text('Listeye dön'));
      await app.settle(10);
      // The server could have made it up, so it is only offered (PRD section 8).
      expect(find.text('Yedekteki makro'), findsNothing);
      await app.tap(find.text('İncele'));
      await app.tap(find.text('Ekle'));
      await app.tap(find.text('Tamam'));
      expect(find.widgetWithText(MacroTile, 'Yedekteki makro'), findsOneWidget);
    });
  });

  group('panel', () {
    testWidgets('shows live values without a screen session', (tester) async {
      final app = await TestApp.start(tester, size: const Size(411, 1800));
      await app.open('/panel/HOST');
      expect(app.link.mode, SessionMode.data);
      expect(find.text('Canlı'), findsOneWidget);
      expect(find.text('%82'), findsOneWidget);
      expect(find.text('Şarj oluyor'), findsOneWidget);
      expect(find.text('212 GB boş'), findsOneWidget);
    });

    testWidgets('media and volume reach the PC', (tester) async {
      final app = await TestApp.start(tester, size: const Size(411, 1800));
      await app.open('/panel/HOST');
      app.host.received.clear();
      await app.tap(find.byTooltip('Oynat ya da duraklat'));
      await tester.drag(find.byType(Slider), const Offset(80, 0));
      await app.settle();
      await app.tap(find.byTooltip('Sesi kapat'));
      expect(app.host.received.whereType<MediaCommand>().map((m) => m.action), [
        MediaAction.playPause,
        MediaAction.toggleMute,
      ]);
      expect(app.host.received.whereType<SetVolume>().last.level, greaterThan(0.45));
      expect(find.byTooltip('Sesi aç'), findsOneWidget);
    });

    testWidgets('locking warns that it cannot be undone from here', (tester) async {
      final app = await TestApp.start(tester, size: const Size(411, 1800));
      await app.open('/panel/HOST');
      await app.tap(find.text('Kilitle'));
      expect(find.textContaining('uzaktan açılamaz'), findsOneWidget);
      expect(app.host.received.whereType<PowerCommand>(), isEmpty);
      await app.tap(find.text('Kilitle').last);
      await app.settle();
      expect(app.host.received.whereType<PowerCommand>().single.action, PowerAction.lock);
    });

    testWidgets('an offline PC still shows what is known, and why', (tester) async {
      final app = await TestApp.start(tester, isHostOnline: false);
      await app.open('/panel/HOST');
      expect(find.text('Bilgisayar çevrimdışı'), findsOneWidget);
      app.host.isOnline = true;
      await app.tap(find.text('Yeniden dene'));
      await app.settle(40);
      expect(find.text('%82'), findsOneWidget);
    });
  });

  group('macro editor', () {
    testWidgets('builds a macro, tries it and stores it', (tester) async {
      final app = await TestApp.start(tester, size: const Size(411, 1400));
      await app.open('/macros/HOST/new');
      await tester.enterText(find.byType(TextField), 'Masaüstü');
      await app.tap(find.text('Tuşlar'));
      await app.tap(find.text('Win'));
      await app.tap(find.widgetWithText(ChoiceChip, 'D'));
      expect(find.text('Win+D'), findsOneWidget);
      await app.tap(find.text('Tamam'));
      await app.tap(find.text('Bekle'));
      await app.tap(find.text('0,5 sn'));
      await app.tap(find.text('Metin yaz'));
      await tester.enterText(find.byType(TextField).last, 'günaydın');
      await app.tap(find.text('Tamam'));

      await app.tap(find.text("PC'de dene"));
      await app.settle();
      final steps = app.host.received.whereType<RunMacro>().single.steps;
      expect(steps.map((s) => s.toJson()['t']), ['keys', 'delay', 'text']);

      await app.tap(find.text('Kaydet'));
      final stored = (await tester.runAsync(
        () => SyncedRepository(app.database).macros(app.host.id),
      ))!.single;
      expect(stored.name, 'Masaüstü');
      expect(stored.steps, hasLength(3));
    });

    testWidgets('a site in a Zen space is one form and one tap', (tester) async {
      final app = await TestApp.start(tester);
      // The allow list comes from the PC.
      await app.open('/panel/HOST');
      Navigator.of(TestApp.navigator).pop();
      await app.settle();
      await app.open('/macros/HOST');
      await app.tap(find.byType(FloatingActionButton));
      await app.tap(find.text('Site aç'));
      await tester.enterText(find.byType(TextField), 'file:///C:/x.exe');
      await app.tap(find.text('Tamam'));
      expect(find.textContaining('http veya https'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'www.github.com/notifications');
      await app.tap(find.text('Tamam'));
      final macro = (await app.container.read(macrosProvider(app.host.id).future)).single;
      expect(macro.name, 'github.com');
      expect((macro.steps.single as MacroOpenLink).url, 'https://www.github.com/notifications');
    });

    testWidgets('a Claude session with a prepared text', (tester) async {
      final app = await TestApp.start(tester);
      // The allow list comes from the PC.
      await app.open('/panel/HOST');
      Navigator.of(TestApp.navigator).pop();
      await app.settle();
      await app.open('/macros/HOST');
      await app.tap(find.byType(FloatingActionButton));
      await app.tap(find.text("Claude'da yeni oturum"));
      await tester.enterText(find.byType(TextField), 'Bugünkü işleri özetle');
      await app.settle();
      await app.tap(find.text('Yazıp gönder'));
      await app.tap(find.text('Tamam'));
      final macro = (await app.container.read(macrosProvider(app.host.id).future)).single;
      final step = macro.steps.single as MacroClaudeChat;
      expect((step.appId, step.prompt, step.send), ('claude', 'Bugünkü işleri özetle', true));

      await app.tap(find.byType(FloatingActionButton));
      await app.tap(find.text('Site aç'));
      await tester.enterText(find.byType(TextField), 'example.com');
      await app.tap(find.text('Tamam'));
      // The newest is first, where the home screen shows it.
      final both = await app.container.read(macrosProvider(app.host.id).future);
      expect(both.map((macro) => macro.name), ['example.com', 'Claude: Bugünkü işleri özetle']);
    });

    testWidgets('apps come from the PC, also while it is offline', (tester) async {
      final app = await TestApp.start(tester, size: const Size(411, 1400));
      await app.open('/panel/HOST');
      Navigator.of(TestApp.navigator).pop();
      await app.settle();
      await app.open('/macros/HOST/new');
      await app.tap(find.text('Uygulama aç'));
      await app.tap(find.text('Sunum'));
      expect(find.text('Sunum'), findsOneWidget);
    });

    testWidgets('leaving with changes asks', (tester) async {
      final app = await TestApp.start(tester);
      await app.open('/macros/HOST/new');
      await tester.enterText(find.byType(TextField), 'Yarım');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await app.settle();
      expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
      // "Vazgeç" would leave open what is being given up.
      await app.tap(find.text('Düzenlemeye devam et'));
      expect(find.text('Yarım'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await app.settle();
      await app.tap(find.text('Kaydetmeden çık'));
      expect(find.text('Yarım'), findsNothing);
    });

    testWidgets('a macro too long for the backup is not lost, but explained', (tester) async {
      final app = await TestApp.start(tester, size: const Size(411, 2400));
      // A quotation mark takes twice the space in the backup.
      final steps = [for (var i = 0; i < 15; i++) MacroText('"' * 1000)];
      await tester.runAsync(
        () =>
            SyncedRepository(app.database)
                .saveMacro(Macro(id: 'm', hostId: app.host.id, name: 'Uzun', steps: steps)),
      );
      await app.open('/macros/HOST/m');
      await app.tap(find.text('Metin yaz').last);
      await tester.enterText(find.byType(TextField).last, '"' * 1000);
      await app.tap(find.text('Tamam'));
      await app.tap(find.text('Kaydet'));
      expect(find.textContaining('yedeklenemeyecek kadar uzun'), findsOneWidget);
    });

    testWidgets('starter macros are added with one tap', (tester) async {
      final app = await TestApp.start(tester);
      await app.open('/macros/HOST');
      await app.tap(find.text('Hazır makroları ekle'));
      await app.settle();
      expect(find.text('Sonraki slayt'), findsOneWidget);
      expect(find.text('Win+D'), findsOneWidget);
    });
  });

  testWidgets('shortcuts can be removed, added and are remembered', (tester) async {
    final app = await TestApp.start(tester, size: const Size(411, 1600));
    await app.open('/shortcuts/HOST');
    await app.tap(find.byTooltip('Kaldır: Ctrl'));
    await app.tap(find.text('Tuş ekle'));
    await app.tap(find.widgetWithText(ChoiceChip, 'S'));
    await app.tap(find.widgetWithText(FilterChip, 'Ctrl'));
    await app.tap(find.text('Tamam'));
    final layout = (await tester.runAsync(
      () => SyncedRepository(app.database).watchLayout(app.host.id).first,
    ))!;
    expect(layout.shortcuts, isNot(contains(const Shortcut([RemoteKey.ctrl]))));
    expect(layout.shortcuts.last, const Shortcut([RemoteKey.ctrl, RemoteKey.s]));
  });

  testWidgets('a file from the PC is downloaded', (tester) async {
    final app = await TestApp.start(tester);
    await app.open('/files/HOST');
    await app.tap(find.text('Belgeler'));
    await app.settle();
    await app.tap(find.text('notlar.txt'));
    await app.settle(60);
    expect(app.files.downloads.keys, ['notlar.txt']);
    await app.open('/transfers');
    await app.tap(find.text('notlar.txt').last);
    expect(app.files.opened, ['content://downloads/notlar.txt']);
  });

  testWidgets('a macro of a newer version does not break the list', (tester) async {
    await TestApp.start(
      tester,
      prepare: (app) async {
        final records = SyncedRepository(app.database);
        await records.saveMacro(
          Macro(id: 'a', hostId: app.host.id, name: 'Bilinen', steps: const [MacroDelay(1)]),
        );
        final item = SyncItem(
          hostId: app.host.id,
          kind: SyncKind.macro,
          id: 'b',
          updatedAt: 1,
          data: const {
            'name': 'Yeni',
            'steps': [
              {'t': 'future'},
            ],
          },
        );
        await records.applyRemote(
          [OpenedSyncItem(content: item, isOwn: false)],
          hostIds: {app.host.id},
        );
      },
    );
    expect(find.text('Bilinen'), findsOneWidget);
    expect(find.text('Yeni'), findsNothing);
  });
}
