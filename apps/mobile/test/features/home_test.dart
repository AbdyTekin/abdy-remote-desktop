import 'package:ard_mobile/src/data/app_settings.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/features/home/host_card.dart';
import 'package:ard_mobile/src/platform/authenticator.dart';
import 'package:ard_mobile/src/platform/system_bridge.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

void main() {
  group('home', () {
    testWidgets('shows the setup steps only while the list is empty', (tester) async {
      final app = await TestApp.start(tester, isPaired: false);
      expect(find.text('Bilgisayarını ekle'), findsOneWidget);
      expect(find.byType(HostCard), findsNothing);
      await tester.runAsync(() => addHost(app.database, app.host));
      await app.settle();
      expect(find.text('Bilgisayarını ekle'), findsNothing);
      expect(find.text('Dizüstü'), findsOneWidget);
    });

    testWidgets('the status follows the PC', (tester) async {
      final app = await TestApp.start(tester);
      expect(find.text('Çevrimiçi'), findsOneWidget);
      app.host.isOnline = false;
      app.signaling.announce();
      await app.settle();
      expect(find.textContaining('42 dk önce görüldü'), findsOneWidget);
    });

    testWidgets('opens without server and network, and says so after a moment', (tester) async {
      final app = await TestApp.start(tester, isServerReachable: false);
      expect(find.text('Dizüstü'), findsOneWidget);
      expect(find.textContaining('Durum bilinmiyor'), findsOneWidget);
      expect(find.text('Sunucuya ulaşılamıyor'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await app.settle();
      expect(find.text('Sunucuya ulaşılamıyor'), findsOneWidget);
      expect(find.textContaining('Tailscale açık mı'), findsOneWidget);

      app.signaling.isReachable = true;
      await app.tap(find.text('Yeniden dene'));
      expect(find.text('Sunucuya ulaşılamıyor'), findsNothing);
      expect(find.text('Çevrimiçi'), findsOneWidget);
    });

    testWidgets('removing asks first and tells the server', (tester) async {
      final app = await TestApp.start(tester);
      await app.tap(find.byTooltip('Diğer işlemler: Dizüstü'));
      await app.tap(find.text('Bilgisayarı kaldır'));
      expect(find.text('Dizüstü kaldırılsın mı?'), findsOneWidget);
      await app.tap(find.text('Kaldır'));
      expect(app.api.removedPairings, [app.host.id]);
      expect(find.text('Bilgisayarını ekle'), findsOneWidget);
    });

    testWidgets('waking explains why it is not possible', (tester) async {
      final app = await TestApp.start(tester, isHostOnline: false);
      await app.tap(find.byTooltip('Diğer işlemler: Dizüstü'));
      await app.tap(find.text('Uyandır'));
      expect(find.text('Bu bilgisayar uyandırılamıyor'), findsOneWidget);
      expect(app.api.woken, isEmpty);
    });

    testWidgets('a pairing that ended elsewhere is explained, not hidden', (tester) async {
      final app = await TestApp.start(tester);
      app.signaling.revoke(app.host.id);
      await app.settle();
      expect(find.text('Eşleşme kaldırıldı'), findsOneWidget);
      expect(find.text('Yeniden eşleştir'), findsOneWidget);
      expect(find.text('Bağlan'), findsNothing);
    });

    testWidgets('a macro runs without opening the screen', (tester) async {
      final app = await TestApp.start(
        tester,
        prepare: (app) => SyncedRepository(app.database).saveMacro(
          Macro(
            id: 'm',
            hostId: app.host.id,
            name: 'Sonraki slayt',
            steps: const [
              MacroKeys([RemoteKey.pageDown]),
            ],
          ),
        ),
      );
      await app.tap(find.text('Sonraki slayt'));
      await app.settle();
      expect(app.host.received.whereType<RunMacro>(), hasLength(1));
      expect(app.link.mode, SessionMode.data);

      app.host.macroResult = 'app_not_allowed';
      await tester.pump(const Duration(seconds: 3));
      await app.tap(find.text('Sonraki slayt'));
      await app.settle();
      expect(find.textContaining('izin listesinde yok'), findsOneWidget);
    });
  });

  group('requests from outside', () {
    testWidgets('shared files wait for a tap before anything is sent', (tester) async {
      final app = await TestApp.start(tester);
      app.system
        ..requests = [
          const ShareFilesRequest(['content://demo/1', 'content://demo/2', 'content://gone']),
        ]
        ..added.add(null);
      await app.settle();
      expect(find.text('Dizüstü cihazına gönder'), findsOneWidget);
      expect(find.textContaining('2 dosya'), findsOneWidget);
      expect(app.host.savedFiles, isEmpty);
      await app.tap(find.text('Dizüstü').last);
      await app.settle(40);
      expect(app.host.savedFiles.keys, containsAll(['tatil-fotoğrafı.jpg', 'ders-programı.pdf']));
    });

    testWidgets('nothing is taken from the inbox while the app is locked', (tester) async {
      final app = await TestApp.start(
        tester,
        settings: plainSettings.copyWith(lockEnabled: true),
        prepare: (app) async {
          app.authenticator.result = UnlockResult.cancelled;
          app.system.requests = [
            const ShareFilesRequest(['content://demo/1']),
          ];
        },
      );
      expect(app.system.requests, hasLength(1));
      expect(find.text('Kilitli'), findsOneWidget);
      app.authenticator.result = UnlockResult.success;
      await app.tap(find.text('Kilidi aç'));
      await app.settle();
      expect(app.system.requests, isEmpty);
      expect(find.text('Dizüstü cihazına gönder'), findsOneWidget);
    });

    testWidgets('the home-screen widget gets status and two macros', (tester) async {
      final app = await TestApp.start(
        tester,
        prepare: (app) async {
          for (final name in ['A', 'B', 'C']) {
            await SyncedRepository(app.database).saveMacro(
              Macro(id: name, hostId: app.host.id, name: name, steps: const [MacroDelay(1)]),
            );
          }
        },
      );
      await tester.pump(const Duration(seconds: 1));
      await app.settle();
      final content = JsonReader.parse(app.system.widget!);
      expect(content.string('title'), 'Dizüstü');
      expect(content.boolean('online'), isTrue);
      expect(content.string('status'), startsWith('Çevrimiçi'));
      expect(content.list('macros', (m) => JsonReader.of(m).string('name')), ['A', 'B']);

      app.system
        ..requests = [RunMacroRequest(hostId: app.host.id, macroId: 'B')]
        ..added.add(null);
      await app.settle(30);
      expect(app.host.received.whereType<RunMacro>(), hasLength(1));
    });
  });

  group('lock', () {
    final locked = plainSettings.copyWith(lockEnabled: true);

    testWidgets('nothing is shown or loaded before the unlock', (tester) async {
      final app = await TestApp.start(
        tester,
        settings: locked,
        prepare: (app) async => app.authenticator.result = UnlockResult.cancelled,
      );
      expect(find.text('Kilitli'), findsOneWidget);
      expect(find.text('Dizüstü', skipOffstage: false), findsNothing);
      expect(app.system.isHiddenFromRecents, isTrue);
      app.authenticator.result = UnlockResult.success;
      await app.tap(find.text('Kilidi aç'));
      expect(find.text('Dizüstü'), findsOneWidget);
      expect(app.authenticator.requests, 2);
    });

    testWidgets('a phone without a screen lock is explained', (tester) async {
      final app = await TestApp.start(
        tester,
        settings: locked,
        prepare: (app) async => app.system.screenLock = false,
      );
      expect(find.text('Telefonunda ekran kilidi yok'), findsOneWidget);
      await app.tap(find.text('Kilitsiz devam et'));
      expect(find.text('Dizüstü'), findsOneWidget);
    });
  });

  group('languages and text size', () {
    testWidgets('English', (tester) async {
      await TestApp.start(tester, settings: plainSettings.copyWith(language: AppLanguage.en));
      expect(find.text('Connect'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
    });

    for (final size in const [Size(360, 740), Size(740, 360)]) {
      testWidgets('text twice as large fits on ${size.width}x${size.height}', (tester) async {
        final app = await TestApp.start(
          tester,
          size: size,
          textScale: 2,
          prepare: (app) async =>
              app.api.store(macroItem(app.host.id, 'm', updatedAt: 5, name: 'Yedekteki makro')),
        );
        // An overflow would fail the test by itself.
        for (final page in [
          '/settings',
          '/settings/gestures',
          '/settings/about',
          '/panel/HOST',
          '/macros/HOST',
          '/macros/HOST/new',
          '/restored/HOST',
          '/shortcuts/HOST',
          '/history',
          '/transfers',
          '/pair/manual',
        ]) {
          await app.open(page);
          expect(tester.takeException(), isNull, reason: page);
          Navigator.of(TestApp.navigator).pop();
          await app.settle();
        }
      });
    }

    testWidgets('targets are large enough and have labels', (tester) async {
      final handle = tester.ensureSemantics();
      final app = await TestApp.start(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await app.open('/panel/HOST');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  testWidgets('renaming shows the new name', (tester) async {
    final app = await TestApp.start(tester);
    await app.tap(find.byTooltip('Diğer işlemler: Dizüstü'));
    await app.tap(find.text('Yeniden adlandır'));
    await tester.enterText(find.byType(TextField), 'Çalışma odası');
    await app.tap(find.text('Kaydet'));
    expect(find.text('Çalışma odası'), findsOneWidget);
    final row = await tester.runAsync(() => HostRepository(app.database).byId(app.host.id));
    expect(row!.name, 'Dizüstü');
  });
}
