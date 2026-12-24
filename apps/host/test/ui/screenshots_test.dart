import 'dart:io';
import 'dart:ui' as ui;

import 'package:ard_host/src/app/providers.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/pairing/pairing_controller.dart';
import 'package:ard_host/src/system/app_launcher.dart';
import 'package:ard_host/src/ui/host_app.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// Writes pictures of every page with made-up data, so the documentation never shows a
/// real name or address. Run from apps/host with ARD_SCREENSHOTS set to the target folder.
void main() {
  final target = Platform.environment['ARD_SCREENSHOTS'];
  if (target == null) {
    test('screenshots', () {}, skip: 'ARD_SCREENSHOTS is not set');
    return;
  }
  final frame = GlobalKey();

  Future<void> save(WidgetTester tester, String name) => tester.runAsync(() async {
    final boundary = frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$target/$name.png')..parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });

  for (final language in [LanguageChoice.tr, LanguageChoice.en]) {
    for (final appearance in [AppearanceChoice.light, AppearanceChoice.dark]) {
      final suffix = '${language.name}-${appearance.name}';
      testWidgets(suffix, (tester) async {
        tester.view
          ..physicalSize = const Size(1068, 704)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final english = language == LanguageChoice.en;
        final empty = HostConfig(
          deviceName: english ? 'Laptop' : 'Dizüstü',
          language: language,
          appearance: appearance,
        );
        late DeviceIdentity phone;
        late DeviceIdentity tablet;
        final bench = (await tester.runAsync(() async {
          phone = await DeviceIdentity.fromSeed(List.filled(32, 1));
          tablet = await DeviceIdentity.fromSeed(List.filled(32, 2));
          return RuntimeBench.create(
            config: empty,
            identity: await DeviceIdentity.fromSeed(List.filled(32, 3)),
          );
        }))!;
        final runtime = bench.runtime;
        await tester.runAsync(runtime.start);
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: ProviderScope(
              overrides: [
                runtimeProvider.overrideWithValue(runtime),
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
          ),
        );
        Future<void> settle() async {
          // Pictures are decoded outside of the test's own clock.
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pumpAndSettle();
        }

        await settle();
        await save(tester, 'setup-$suffix');

        await tester.runAsync(() async {
          await runtime.config.update(
            (c) => c
                .copyWith(
                  server: Uri.parse('https://ard.example.ts.net'),
                  apps: [
                    ApprovedApp(
                      id: 'notepad',
                      name: english ? 'Notepad' : 'Not Defteri',
                      path: r'C:\Windows\System32\notepad.exe',
                    ),
                  ],
                  folders: [
                    SharedFolder(
                      name: english ? 'Lecture notes' : 'Ders notları',
                      path: english ? r'D:\Lecture notes' : r'D:\Ders notları',
                    ),
                  ],
                )
                .withDevice(
                  paired(
                    phone,
                    name: english ? 'Phone' : 'Telefonum',
                  ).usedAt(DateTime(2026, 12, 24, 14, 5)),
                )
                .withDevice(paired(tablet, name: 'Tablet')),
          );
          await until(() => runtime.link.value.isOnline);
        });
        await settle();
        await save(tester, 'overview-$suffix');

        for (final (icon, name) in [
          (Icons.smartphone_outlined, 'phones'),
          (Icons.shield_outlined, 'permissions'),
          (Icons.settings_outlined, 'settings'),
        ]) {
          await tester.tap(find.byIcon(icon).first);
          await settle();
          await save(tester, '$name-$suffix');
        }
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
        await settle();
        await save(tester, 'settings-about-$suffix');
        await tester.tap(find.byIcon(Icons.home_outlined));
        await settle();

        await tester.runAsync(() async {
          await bench.fromPhone(
            phone,
            const SessionRequest(sessionId: 's', mode: SessionMode.screen),
          );
          await until(() => bench.session.transports.all.isNotEmpty);
          await until(() => bench.session.transports.last.opened.isNotEmpty);
          bench.session.transports.last.connect();
        });
        await settle();
        await save(tester, 'session-$suffix');
        await tester.runAsync(() => runtime.sessions.end(SessionEndReason.hostEnded));

        await tester.runAsync(runtime.pairing.start);
        await settle();
        await save(tester, 'pairing-code-$suffix');
        final code = (runtime.pairing.value as PairingWaiting).code;
        await tester.runAsync(() async {
          final name = english ? 'New phone' : 'Yeni telefon';
          final other = await DeviceIdentity.fromSeed(List.filled(32, 4));
          await bench.fromPhone(
            other,
            PairRequest(
              publicKey: other.publicKey,
              name: name,
              proof: code.requestProof(client: other.publicKey, clientName: name),
            ),
            to: code.address,
          );
          await until(() => runtime.pairing.value is PairingApproval);
        });
        await settle();
        await save(tester, 'pairing-approval-$suffix');
        await tester.runAsync(runtime.pairing.cancel);
        await settle();

        await tester.runAsync(() async {
          await bench.relay.drop();
          await until(() => runtime.link.value.error != null);
        });
        await settle();
        await save(tester, 'offline-$suffix');
        await tester.runAsync(runtime.dispose);
      });
    }
  }
}
