import 'package:ard_mobile/src/app/app.dart';
import 'package:ard_mobile/src/app/providers.dart';
import 'package:ard_mobile/src/app/router.dart';
import 'package:ard_mobile/src/data/app_settings.dart';
import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/features/pairing/scan_page.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

/// Settings most widget tests want: no lock, no guide in the way, Turkish.
const AppSettings plainSettings = AppSettings(
  language: AppLanguage.tr,
  theme: ThemeMode.light,
  lockEnabled: false,
  gestureGuideSeen: true,
);

/// The whole app with everything outside of it replaced.
class TestApp {
  TestApp._(this.tester, this.database, this.host, this.phone);

  /// Starts the app. [size] is in logical pixels; the default is a common 20:9 phone.
  static Future<TestApp> start(
    WidgetTester tester, {
    AppSettings settings = plainSettings,
    Size size = const Size(411, 914),
    double textScale = 1,
    bool isPaired = true,
    bool isServerReachable = true,
    bool isHostOnline = true,
    EdgeInsets cutout = EdgeInsets.zero,
    Future<void> Function(TestApp app)? prepare,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = FakeViewPadding(left: cutout.left, right: cutout.right, top: cutout.top)
      ..viewPadding = FakeViewPadding(left: cutout.left, right: cutout.right, top: cutout.top);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final app = (await tester.runAsync(() async {
      final host = await testHost()
        ..isOnline = isHostOnline
        ..delay = const Duration(milliseconds: 10);
      return TestApp._(tester, testDatabase(), host, await DeviceIdentity.generate());
    }))!;
    app.system.stamp = 1;
    app.isServerReachable = isServerReachable;
    if (isPaired) await tester.runAsync(() => addHost(app.database, app.host));
    if (prepare != null) await tester.runAsync(() => prepare(app));

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          databaseProvider.overrideWithValue(app.database),
          systemBridgeProvider.overrideWithValue(app.system),
          elapsedTimeProvider.overrideWithValue(() => app.elapsed),
          identityProvider.overrideWithValue(app.phone),
          deviceNameProvider.overrideWithValue('Telefon'),
          initialSettingsProvider.overrideWithValue(settings),
          authenticatorProvider.overrideWithValue(app.authenticator),
          deviceFilesProvider.overrideWithValue(app.files),
          motionSourceProvider.overrideWithValue(app.motion),
          speechInputProvider.overrideWithValue(app.speech),
          serverApiProvider.overrideWithValue((_) => app.api),
          scannerBuilderProvider.overrideWithValue((onCode) {
            app.scan = onCode;
            return const Placeholder();
          }),
          signalingFactoryProvider.overrideWithValue(
            ({required identity, required server, required deviceName, required keyFor}) =>
                app.signaling = FakeSignaling(
                  identity: identity,
                  hosts: [app.host],
                  isReachable: app.isServerReachable,
                  isEmpty: !isPaired,
                ),
          ),
          peerLinkFactoryProvider.overrideWithValue(
            ({required sessionId, required mode, required sendSignal}) async =>
                app.link = FakePeerLink(host: app.host, mode: mode, isLive: false),
          ),
        ],
        child: const ArdApp(),
      ),
    );
    await app.settle();
    addTearDown(app._close);
    return app;
  }

  final WidgetTester tester;
  final AppDatabase database;
  final FakeHost host;
  final DeviceIdentity phone;
  final FakeSystemBridge system = FakeSystemBridge();
  final FakeAuthenticator authenticator = FakeAuthenticator();
  final FakeDeviceFiles files = FakeDeviceFiles();
  final FakeMotionSource motion = FakeMotionSource();
  final FakeSpeechInput speech = FakeSpeechInput();
  final FakeServerApi api = FakeServerApi();
  late bool isServerReachable;

  /// What the clock of the app lock shows. Only a test moves it.
  Duration elapsed = const Duration(hours: 1);
  late FakeSignaling signaling;
  late FakePeerLink link;
  late void Function(String text) scan;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(ArdApp)), listen: false);

  /// Gives real work (database, keys) and the widgets alternating time. Animations that
  /// never end, such as the pulsing status, make pumpAndSettle useless here.
  Future<void> settle([int rounds = 12]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 8)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  void lifecycle(List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  /// The user switches to another app.
  void leave() =>
      lifecycle([AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);

  void comeBack() =>
      lifecycle([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle();
  }

  Future<void> open(String location) async {
    container.read(routerProvider).push(location.replaceAll('HOST', host.id)).ignore();
    await settle(20);
  }

  /// Ends sessions and timers, so that the test can finish.
  Future<void> _close() async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(seconds: 2));
    }
  }

  static BuildContext get navigator => rootNavigatorKey.currentContext!;
}

/// Answers the platform calls of Flutter's own clipboard.
class FakeClipboard {
  FakeClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      switch (call.method) {
        case 'Clipboard.getData':
          reads++;
          return text == null ? null : {'text': text};
        case 'Clipboard.setData':
          text = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        case 'Clipboard.hasStrings':
          return {'value': text != null};
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  String? text;
  int reads = 0;
}
