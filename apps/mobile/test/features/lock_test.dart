import 'package:ard_mobile/src/app/app.dart';
import 'package:ard_mobile/src/app/providers.dart';
import 'package:ard_mobile/src/data/macro.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/platform/authenticator.dart';
import 'package:ard_mobile/src/platform/system_bridge.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/services.dart' hide TextInput;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// The app lock (FR-05) and what must not get past it.
void main() {
  const minutes = Duration(minutes: 10);

  /// An unlocked app whose next unlock the user cancels.
  Future<TestApp> start(WidgetTester tester) async {
    final app = await TestApp.start(
      tester,
      settings: plainSettings.copyWith(lockEnabled: true),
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
    expect(find.text('Dizüstü'), findsOneWidget);
    app.authenticator.result = UnlockResult.cancelled;
    return app;
  }

  Future<void> unlock(TestApp app) async {
    app.authenticator.result = UnlockResult.success;
    await app.tap(find.text('Kilidi aç'));
    await app.settle(30);
  }

  Iterable<RunMacro> macros(TestApp app) => app.host.received.whereType<RunMacro>();

  group('time', () {
    testWidgets('a short absence keeps it open, a longer one locks', (tester) async {
      final app = await start(tester);
      app
        ..leave()
        ..elapsed += const Duration(seconds: 59)
        ..comeBack();
      await app.settle();
      expect(find.text('Kilitli'), findsNothing);
      app
        ..leave()
        ..elapsed += const Duration(seconds: 60)
        ..comeBack();
      await app.settle();
      expect(find.text('Kilitli'), findsOneWidget);
      expect(find.text('Dizüstü'), findsNothing);
    });

    testWidgets('visible without focus, as in split screen, is locked too', (tester) async {
      final app = await start(tester);
      final asked = app.authenticator.requests;
      app
        ..leave()
        ..elapsed += minutes
        ..lifecycle([AppLifecycleState.hidden, AppLifecycleState.inactive]);
      await app.settle();
      expect(find.text('Kilitli'), findsOneWidget);
      // Android's prompt waits until the user turns to the app.
      expect(app.authenticator.requests, asked);
      app.lifecycle([AppLifecycleState.resumed]);
      await app.settle();
      expect(app.authenticator.requests, asked + 1);
    });
  });

  group('a macro button on the widget', () {
    for (final whileAway in [true, false]) {
      testWidgets('runs only after the unlock, tapped while away: $whileAway', (tester) async {
        final app = await start(tester);
        app
          ..leave()
          ..elapsed += minutes
          ..system.requests = [RunMacroRequest(hostId: app.host.id, macroId: 'm')];
        if (whileAway) {
          app.system.added.add(null);
          await app.settle();
        }
        app.comeBack();
        await app.settle(40);
        expect(find.text('Kilitli'), findsOneWidget);
        expect(macros(app), isEmpty);

        await unlock(app);
        expect(macros(app), hasLength(1));
      });
    }

    testWidgets('waits even if the return is reported before the lock has heard of it', (
      tester,
    ) async {
      final app = await start(tester);
      app
        ..leave()
        ..elapsed += minutes
        ..system.requests = [RunMacroRequest(hostId: app.host.id, macroId: 'm')]
        ..lifecycle([AppLifecycleState.resumed]);
      await app.settle(40);
      expect(find.text('Kilitli'), findsOneWidget);
      expect(macros(app), isEmpty);
    });

    testWidgets('waits in the background even before the lock is due', (tester) async {
      final app = await start(tester);
      app
        ..leave()
        ..system.requests = [RunMacroRequest(hostId: app.host.id, macroId: 'm')]
        ..system.added.add(null);
      await app.settle(30);
      expect(macros(app), isEmpty);
      app.comeBack();
      await app.settle(30);
      expect(macros(app), hasLength(1));
    });

    testWidgets('is stopped by a lock that comes while an earlier request is open', (tester) async {
      final app = await start(tester);
      app.system
        ..requests = [
          const ShareFilesRequest(['content://demo/1']),
          RunMacroRequest(hostId: app.host.id, macroId: 'm'),
        ]
        ..added.add(null);
      await app.settle();
      expect(find.text('Dizüstü cihazına gönder'), findsOneWidget);
      app
        ..leave()
        ..elapsed += minutes
        ..comeBack();
      Navigator.of(TestApp.navigator).pop();
      await app.settle(40);
      expect(find.text('Kilitli'), findsOneWidget);
      expect(macros(app), isEmpty);
    });
  });

  group('a session below the lock', () {
    for (final isKeyboardHidden in [true, false]) {
      testWidgets('gets no typing, keyboard hidden by Android: $isKeyboardHidden', (tester) async {
        final app = await start(tester);
        app.container
            .read(settingsProvider.notifier)
            .change((settings) => settings.copyWith(androidKeyboard: true));
        await app.open('/session/HOST');
        await app.tap(find.text('Klavye').first);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await app.settle(5);
        expect(tester.testTextInput.isVisible, isTrue);
        app
          ..leave()
          ..elapsed += minutes;
        if (isKeyboardHidden) tester.view.viewInsets = FakeViewPadding.zero;
        app.comeBack();
        await app.settle(20);
        expect(find.text('Kilitli'), findsOneWidget);
        expect(tester.testTextInput.hasAnyClients, isFalse);

        app.host.received.clear();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK, character: 'k');
        await app.settle(3);
        expect(app.host.received, isEmpty);

        // A hardware keyboard works again without a tap first.
        tester.view.viewInsets = FakeViewPadding.zero;
        await unlock(app);
        app.host.received.clear();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK, character: 'k');
        await app.settle(3);
        expect(app.host.received.whereType<TextInput>().single.text, 'k');
      });
    }

    testWidgets('gets nothing from the own keyboard, not even from a held key', (tester) async {
      final app = await start(tester);
      await app.open('/session/HOST');
      await app.tap(find.text('Klavye').first);
      final backspace = tester.getCenter(find.byIcon(Icons.backspace_outlined));
      final finger = await tester.startGesture(backspace);
      await tester.pump(const Duration(milliseconds: 600));
      app
        ..leave()
        ..elapsed += minutes
        ..comeBack();
      await app.settle(20);
      expect(find.text('Kilitli'), findsOneWidget);
      app.host.received.clear();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tapAt(backspace + const Offset(-60, 0), pointer: 77);
      await app.settle(3);
      expect(app.host.received, isEmpty);
      await finger.up();
    });

    testWidgets('gets the clipboard only after the unlock', (tester) async {
      final clipboard = FakeClipboard(tester);
      final app = await start(tester);
      await app.open('/session/HOST');
      app.leave();
      clipboard.text = 'başka uygulamadan';
      app
        ..system.stamp = 2
        ..elapsed += minutes
        ..comeBack();
      await app.settle(20);
      expect(find.text('Kilitli'), findsOneWidget);
      expect(clipboard.reads, 0);
      expect(app.host.received.whereType<ClipboardText>(), isEmpty);

      await unlock(app);
      expect(app.host.received.whereType<ClipboardText>().single.text, 'başka uygulamadan');
    });

    testWidgets('is not replaced by a page that another app asks for', (tester) async {
      final app = await start(tester);
      await app.open('/session/HOST');
      final before = app.container.read(routerProvider).state.uri;
      for (final page in ['x://y/pair', '/settings']) {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.navigation.name,
          const JSONMethodCodec().encodeMethodCall(
            MethodCall('pushRouteInformation', {'location': page, 'state': null}),
          ),
          (_) {},
        );
        await app.settle(20);
        expect(app.container.read(routerProvider).state.uri, before);
      }
      final session = app.container.read(sessionManagerProvider).sessionOf(app.host.id);
      expect(session!.status.value.isEnded, isFalse);
    });
  });
}
