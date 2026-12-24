import 'package:ard_host/src/app/providers.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/pairing/pairing_controller.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_host/src/ui/host_app.dart';
import 'package:ard_host/src/ui/widgets/qr_view.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_ui/ard_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  final server = Uri.parse('https://ard.example.ts.net');
  late DeviceIdentity phone;

  Future<RuntimeBench> show(
    WidgetTester tester,
    HostConfig config, {
    Size size = const Size(1080, 700),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bench = (await tester.runAsync(() async {
      phone = await DeviceIdentity.generate();
      final bench = await RuntimeBench.create(config: config);
      await bench.runtime.start();
      if (config.server != null) await until(() => bench.runtime.link.value.isOnline);
      return bench;
    }))!;
    addTearDown(() => tester.runAsync(bench.runtime.dispose));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runtimeProvider.overrideWithValue(bench.runtime),
          suggestedAppsProvider.overrideWithValue(
            suggestedApps(
              environment: const {'ProgramFiles': r'C:\Program Files'},
              hasClaude: true,
              exists: (path) => path.endsWith('zen.exe'),
            ),
          ),
        ],
        child: const HostApp(),
      ),
    );
    await tester.pumpAndSettle();
    return bench;
  }

  for (final (language, labels) in [
    (LanguageChoice.tr, ['Genel bakış', 'Telefonlar', 'İzinler', 'Ayarlar']),
    (LanguageChoice.en, ['Overview', 'Phones', 'Permissions', 'Settings']),
  ]) {
    for (final appearance in [AppearanceChoice.light, AppearanceChoice.dark]) {
      testWidgets('all pages fit in ${language.name}, ${appearance.name}', (tester) async {
        await show(
          tester,
          // The smallest size the window can have.
          size: const Size(864, 562),
          HostConfig(
            deviceName: 'Dizüstü',
            server: server,
            language: language,
            appearance: appearance,
            folders: const [SharedFolder(name: 'Belgeler', path: r'C:\Belgeler')],
          ),
        );
        for (final label in labels) {
          await tester.tap(find.text(label).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: label);
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      });
    }
  }

  test('text colors are readable on their backgrounds', () {
    double contrast(Color a, Color b) {
      final values = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (values[1] + 0.05) / (values[0] + 0.05);
    }

    for (final brightness in Brightness.values) {
      final scheme = ardTheme(brightness).colorScheme;
      for (final (text, background) in [
        (scheme.onSurfaceVariant, scheme.surface),
        (scheme.onSurfaceVariant, scheme.surfaceContainerLowest),
        (scheme.onSurface, scheme.surfaceContainerLow),
        (scheme.onPrimary, scheme.primary),
        (scheme.onTertiary, scheme.tertiary),
        (scheme.onPrimaryContainer, scheme.primaryContainer),
      ]) {
        expect(contrast(text, background), greaterThan(4.5), reason: '$brightness $text');
      }
    }
  });

  testWidgets('setup steps are only shown until a phone is paired', (tester) async {
    final bench = await show(tester, const HostConfig(deviceName: 'Dizüstü'));
    expect(find.text('Başlamak için üç adım'), findsOneWidget);
    await tester.tap(find.text('Adresi gir'));
    await tester.pumpAndSettle();
    expect(find.text('Sunucu adresi'), findsOneWidget);
    await tester.tap(find.text('Genel bakış'));
    await bench.runtime.config.update((c) => c.copyWith(server: server).withDevice(paired(phone)));
    await tester.pumpAndSettle();
    expect(find.text('Başlamak için üç adım'), findsNothing);
    expect(find.text('1 telefon eşleşmiş'), findsOneWidget);
  });

  testWidgets('refuses a public address without encryption', (tester) async {
    final bench = await show(tester, const HostConfig(deviceName: 'Dizüstü'));
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField).first;
    final save = find.widgetWithText(FilledButton, 'Kaydet').first;

    await tester.enterText(field, 'http://example.com');
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    expect(find.textContaining('Şifresiz http'), findsOneWidget);
    expect(bench.runtime.config.value.server, isNull);

    await tester.enterText(field, 'ard.example.ts.net');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(bench.runtime.config.value.server, server);
    await tester.runAsync(() => until(() => bench.runtime.link.value.isOnline));
  });

  testWidgets('pairing shows the code and asks before it lets a phone in', (tester) async {
    final bench = await show(tester, HostConfig(deviceName: 'Dizüstü', server: server));
    final pairing = bench.runtime.pairing;
    await tester.tap(find.widgetWithText(FilledButton, 'Telefon eşleştir'));
    await tester.runAsync(() => until(() => pairing.value is PairingWaiting));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final code = (pairing.value as PairingWaiting).code;
    expect(find.byType(QrView), findsOneWidget);
    expect(find.text(code.display), findsOneWidget);

    await tester.runAsync(() async {
      await bench.fromPhone(
        phone,
        PairRequest(
          publicKey: phone.publicKey,
          name: 'Galaxy',
          proof: code.requestProof(client: phone.publicKey, clientName: 'Galaxy'),
        ),
        to: code.address,
      );
      await until(() => pairing.value is PairingApproval);
    });
    await tester.pump();
    expect(find.text('Galaxy bu bilgisayarı kontrol etmek istiyor'), findsOneWidget);
    expect(find.text(deviceFingerprint(phone.publicKey)), findsOneWidget);
    expect(bench.runtime.config.value.devices, isEmpty);

    await tester.tap(find.text('Onayla'));
    await tester.runAsync(() => until(() => pairing.value is PairingDone));
    await tester.pumpAndSettle();
    expect(find.text('Galaxy eşleşti'), findsOneWidget);
    expect(bench.runtime.config.value.devices, hasLength(1));
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('removing a phone needs a confirmation', (tester) async {
    final key = (await tester.runAsync(DeviceIdentity.generate))!;
    final bench = await show(
      tester,
      HostConfig(
        deviceName: 'Dizüstü',
        server: server,
        devices: [paired(key, name: 'Galaxy')],
      ),
    );
    await tester.tap(find.text('Telefonlar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eşleşmeyi kaldır'));
    await tester.pumpAndSettle();
    expect(find.text('Galaxy kaldırılsın mı?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(bench.runtime.config.value.devices, hasLength(1));

    await tester.tap(find.text('Eşleşmeyi kaldır'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eşleşmeyi kaldır'));
    await tester.runAsync(() => until(() => bench.runtime.config.value.devices.isEmpty));
    await tester.pumpAndSettle();
    expect(find.text('Henüz telefon yok'), findsOneWidget);
  });

  testWidgets('the owner edits the allow list and the shares', (tester) async {
    final bench = await show(tester, HostConfig(deviceName: 'Dizüstü', server: server));
    await tester.tap(find.text('İzinler'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Makrolar uygulama açamaz'), findsOneWidget);

    await tester.ensureVisible(find.text('Hesap Makinesi'));
    await tester.tap(find.text('Hesap Makinesi'));
    await tester.pumpAndSettle();
    expect(bench.runtime.config.value.apps.single.id, 'calculator');

    bench.shell.appToPick = r'C:\betik.bat';
    await tester.tap(find.text('Uygulama seç'));
    await tester.pumpAndSettle();
    expect(find.text('Yalnızca .exe uzantılı uygulamalar eklenebilir.'), findsOneWidget);
    expect(bench.runtime.config.value.apps, hasLength(1));

    bench.shell.folderToPick = r'C:\Belgeler';
    await tester.ensureVisible(find.text('Klasör ekle'));
    await tester.tap(find.text('Klasör ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Klasör ekle'));
    await tester.pumpAndSettle();
    expect(bench.runtime.config.value.folders.single.name, 'Belgeler');
  });

  testWidgets('permissions are locked while a phone is connected', (tester) async {
    final key = (await tester.runAsync(DeviceIdentity.generate))!;
    final bench = await show(
      tester,
      HostConfig(
        deviceName: 'Dizüstü',
        server: server,
        devices: [paired(key, name: 'Galaxy')],
        folders: const [SharedFolder(name: 'Belgeler', path: r'C:\Belgeler')],
      ),
    );
    await tester.runAsync(() async {
      await bench.fromPhone(key, const SessionRequest(sessionId: 's', mode: SessionMode.screen));
      await until(() => bench.session.transports.all.isNotEmpty);
    });
    await tester.tap(find.text('İzinler'));
    await tester.pumpAndSettle();
    expect(find.text('İzinler oturum sürerken değiştirilemez'), findsOneWidget);
    final before = bench.runtime.config.value;
    bench.shell
      ..folderToPick = r'C:\'
      ..appToPick = r'C:\Windows\System32\cmd.exe';
    for (final control in [
      find.text('Değiştir'),
      find.text('Klasör ekle'),
      find.text('Uygulama seç'),
      find.text('Hesap Makinesi'),
      find.byTooltip('Kaldır'),
      find.byType(Switch),
    ]) {
      await tester.ensureVisible(control);
      await tester.tap(control, warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(bench.runtime.config.value, same(before));

    await tester.ensureVisible(find.text('Oturumu bitir'));
    await tester.tap(find.text('Oturumu bitir'));
    await tester.runAsync(() => until(() => bench.runtime.sessions.value == null));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hesap Makinesi'));
    await tester.tap(find.text('Hesap Makinesi'));
    await tester.pumpAndSettle();
    expect(bench.runtime.config.value.apps, hasLength(1));
  });

  testWidgets('approval is locked while another phone is connected', (tester) async {
    final key = (await tester.runAsync(DeviceIdentity.generate))!;
    final bench = await show(
      tester,
      HostConfig(
        deviceName: 'Dizüstü',
        server: server,
        devices: [paired(key, name: 'Galaxy')],
      ),
    );
    final pairing = bench.runtime.pairing;
    await tester.runAsync(() async {
      await pairing.start();
      final code = (pairing.value as PairingWaiting).code;
      await bench.fromPhone(key, const SessionRequest(sessionId: 's', mode: SessionMode.screen));
      await until(() => bench.runtime.sessions.value != null);
      await bench.fromPhone(
        phone,
        PairRequest(
          publicKey: phone.publicKey,
          name: 'Yabancı',
          proof: code.requestProof(client: phone.publicKey, clientName: 'Yabancı'),
        ),
        to: code.address,
      );
      await until(() => pairing.value is PairingApproval);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('onay düğmesine o telefon basmış olabilir'), findsOneWidget);
    await tester.tap(find.text('Onayla'), warnIfMissed: false);
    await tester.pump();
    expect(bench.runtime.config.value.devices, hasLength(1));

    await tester.tap(
      find.descendant(of: find.byType(Dialog), matching: find.text('Oturumu bitir')),
    );
    await tester.runAsync(() => until(() => bench.runtime.sessions.value == null));
    await tester.pump();
    await tester.tap(find.text('Onayla'));
    await tester.runAsync(() => until(() => pairing.value is PairingDone));
    expect(bench.runtime.config.value.devices, hasLength(2));
    await tester.runAsync(pairing.cancel);
    await tester.pumpAndSettle();
  });

  testWidgets('a running session is shown first and can be ended', (tester) async {
    final key = (await tester.runAsync(DeviceIdentity.generate))!;
    final bench = await show(
      tester,
      HostConfig(
        deviceName: 'Dizüstü',
        server: server,
        devices: [paired(key, name: 'Galaxy')],
      ),
    );
    await tester.runAsync(() async {
      await bench.fromPhone(key, const SessionRequest(sessionId: 's', mode: SessionMode.screen));
      await until(() => bench.session.transports.all.isNotEmpty);
    });
    await tester.pumpAndSettle();
    expect(find.text('Galaxy ekranını görüyor'), findsOneWidget);
    await tester.tap(find.text('Oturumu bitir'));
    await tester.runAsync(() => until(() => bench.runtime.sessions.value == null));
    await tester.pumpAndSettle();
    expect(find.text('Oturumu bitir'), findsNothing);
  });
}
