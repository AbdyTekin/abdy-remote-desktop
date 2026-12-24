import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ard_mobile/src/app/app.dart';
import 'package:ard_mobile/src/app/bootstrap.dart';
import 'package:ard_mobile/src/app/providers.dart';
import 'package:ard_mobile/src/app/router.dart';
import 'package:ard_mobile/src/app/texts.dart';
import 'package:ard_mobile/src/data/app_settings.dart';
import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/history_repository.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/data/synced_repository.dart';
import 'package:ard_mobile/src/features/lock/lock_controller.dart';
import 'package:ard_mobile/src/features/macros/macro_templates.dart';
import 'package:ard_mobile/src/platform/authenticator.dart';
import 'package:ard_mobile/src/platform/system_bridge.dart';
import 'package:ard_mobile/src/session/gesture_engine.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart' show LinkState;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'src/fake_host.dart';
import 'src/fake_platform.dart';

/// Developer preview: the whole app against a PC that exists only in memory.
///
///     flutter run -t dev/preview_main.dart
///
/// It can be driven from a script for screenshots, for example
/// `adb forward tcp:8787 tcp:8787` and `curl "localhost:8787/?to=/settings&theme=dark"`.
///
/// With `--dart-define=ANDROID=true` only the PC and the server are made up: files, share
/// sheet, notifications and sensors are the phone's own. Meant for recording videos, which
/// also need `--profile` to be smooth.
/// Never part of a release: `flutter build` uses lib/main.dart.
const bool _useAndroid = bool.fromEnvironment('ANDROID');

Future<void> main() async {
  assert(kDebugMode, 'the preview is a debug tool');
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase(NativeDatabase.memory());
  final laptop = await FakeHost.create();
  final office = await FakeHost.create(name: 'Ofis bilgisayarı')
    ..isOnline = false;
  final preview = _Preview(database, [laptop, office]);
  await preview.fill();
  await bootstrap(
    database: database,
    system: _useAndroid ? null : preview.system,
    secrets: MemorySecretStore(),
    overrides: [
      authenticatorProvider.overrideWithValue(preview.authenticator),
      elapsedTimeProvider.overrideWithValue(() => preview._clock.elapsed + preview._timeSkipped),
      if (!_useAndroid) ...[
        deviceFilesProvider.overrideWithValue(FakeDeviceFiles()),
        motionSourceProvider.overrideWithValue(FakeMotionSource()),
      ],
      speechInputProvider.overrideWithValue(FakeSpeechInput()),
      serverApiProvider.overrideWithValue((_) => FakeServerApi()),
      signalingFactoryProvider.overrideWithValue(
        ({required identity, required server, required deviceName, required keyFor}) =>
            preview.signaling = FakeSignaling(identity: identity, hosts: preview.shown)
              ..pairingHost = laptop,
      ),
      peerLinkFactoryProvider.overrideWithValue(
        ({required sessionId, required mode, required sendSignal}) async =>
            preview.link = FakePeerLink(host: laptop, mode: mode),
      ),
    ],
  );
  await preview.listen();
}

class _Preview {
  _Preview(this.database, this.hosts);

  final AppDatabase database;
  final List<FakeHost> hosts;
  final FakeSystemBridge system = FakeSystemBridge();
  final FakeAuthenticator authenticator = FakeAuthenticator();
  final Stopwatch _clock = Stopwatch()..start();
  Duration _timeSkipped = Duration.zero;
  late final List<FakeHost> shown = [hosts.first];
  FakeSignaling? signaling;
  FakePeerLink? link;

  Future<void> fill() async {
    final repository = HostRepository(database);
    final server = Uri.parse('https://ard.example.ts.net');
    final laptop = hosts.first
      ..sharedFiles = {...hosts.first.sharedFiles, 'Belgeler/proje-raporu.pdf': Uint8List(2483200)};
    await repository.addPaired(
      key: laptop.identity.publicKey,
      server: server,
      name: laptop.name,
      now: DateTime.now().subtract(const Duration(days: 30)),
    );
    final macros = SyncedRepository(database);
    for (final (index, macro) in macroTemplates(l10nFor(AppLanguage.tr), laptop.id).indexed) {
      await macros.saveMacro(macro.copyWith(position: index));
    }
    final history = HistoryRepository(database);
    for (final (index, (minutes, rtt, first, kind)) in const [
      (24, 18, 1240, ConnectionKind.tailscale),
      (3, 9, 860, ConnectionKind.local),
      (71, 41, 2310, ConnectionKind.tailscale),
      (12, 11, 910, ConnectionKind.local),
      (46, 37, 1980, ConnectionKind.tailscale),
    ].indexed) {
      await history.addSession(
        SessionLogEntry(
          id: 's$index',
          hostId: laptop.id,
          startedAt: DateTime.now()
              .subtract(Duration(hours: 5 + index * 19))
              .millisecondsSinceEpoch,
          durationSeconds: minutes * 60 + 12,
          mode: index == 3 ? SessionMode.data : SessionMode.screen,
          connection: kind,
          endReason: 'clientLeft',
          averageRttMs: rtt,
          firstFrameMs: index == 3 ? null : first,
        ),
      );
    }
  }

  /// Small HTTP interface on the emulator's own loopback address.
  Future<void> listen() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8787, shared: true);
    await for (final request in server) {
      String answer;
      try {
        answer = await _run(request.uri.queryParameters);
      } on Object catch (error) {
        answer = 'error: $error';
      }
      request.response.write(answer);
      await request.response.close();
    }
  }

  Future<String> _run(Map<String, String> command) async {
    final context = rootNavigatorKey.currentContext ?? _rootElement();
    final container = ProviderScope.containerOf(context, listen: false);
    void change(AppSettings Function(AppSettings s) edit) =>
        container.read(settingsProvider.notifier).change(edit);
    final repository = HostRepository(database);
    for (final MapEntry(:key, :value) in command.entries) {
      switch (key) {
        case 'theme':
          change((s) => s.copyWith(theme: ThemeMode.values.byName(value)));
        case 'lang':
          change((s) => s.copyWith(language: AppLanguage.values.byName(value)));
        case 'guide':
          change((s) => s.copyWith(gestureGuideSeen: value == 'seen'));
        case 'mode':
          change((s) => s.copyWith(pointerMode: PointerMode.values.byName(value)));
        case 'stats':
          change((s) => s.copyWith(showStatistics: value == 'on'));
        case 'side':
          change((s) => s.copyWith(toolSide: ToolSide.values.byName(value)));
        case 'lock':
          final lock = container.read(lockProvider.notifier)..onLeave();
          _timeSkipped += LockController.grace;
          lock.onReturn();
        case 'auth':
          authenticator.result = UnlockResult.values.byName(value);
        case 'chunk':
          hosts.first.chunkDelay = Duration(milliseconds: int.parse(value));
        case 'restored':
          await SyncedRepository(database).applyRemote(
            [
              for (final (index, macro) in macroTemplates(l10nFor(AppLanguage.tr), 'x').indexed)
                OpenedSyncItem(
                  isOwn: false,
                  content: SyncItem(
                    hostId: hosts.first.id,
                    kind: SyncKind.macro,
                    id: 'restored$index',
                    updatedAt: 1 + index,
                    data: macro.toData(),
                  ),
                ),
            ],
            hostIds: {hosts.first.id},
          );
        case 'screenlock':
          system.screenLock = value == 'on';
        case 'server':
          signaling?.isReachable = value == 'on';
          value == 'on' ? signaling?.retryNow() : signaling?.drop();
        case 'pc':
          hosts.first.isOnline = value == 'on';
          signaling?.announce();
        case 'reject':
          hosts.first.rejectWith = SessionRejectReason.values
              .where((reason) => reason.name == value)
              .firstOrNull;
        case 'hosts':
          shown
            ..clear()
            ..addAll(hosts.take(int.parse(value)));
          signaling?.isEmpty = shown.isEmpty;
          for (final host in hosts) {
            if (!shown.contains(host)) await repository.remove(host.id);
          }
          for (final host in shown) {
            await repository.addPaired(
              key: host.identity.publicKey,
              server: Uri.parse('https://ard.example.ts.net'),
              name: host.name,
            );
          }
          signaling?.announce();
        case 'link':
          link?.setState(LinkState.values.byName(value));
        case 'silent':
          link?.isSilent = value == 'on';
        case 'notice':
          link?.sendNotice(value);
        case 'share':
          system
            ..requests = [
              const ShareFilesRequest(['content://demo/1', 'content://demo/2']),
            ]
            ..added.add(null);
        case 'to':
          final router = container.read(routerProvider);
          final target = value.replaceAll('HOST', hosts.first.id);
          router.go('/');
          if (target != '/') unawaited(router.push(target));
        case 'received':
          return jsonEncode([for (final m in hosts.first.received) m.toJson()]);
      }
    }
    return 'ok';
  }

  Element _rootElement() {
    late Element found;
    void visit(Element element) {
      if (element.widget is ArdApp) {
        found = element;
      } else {
        element.visitChildren(visit);
      }
    }

    WidgetsBinding.instance.rootElement!.visitChildren(visit);
    return found;
  }
}
