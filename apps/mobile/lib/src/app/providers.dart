import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_settings.dart';
import '../data/database.dart';
import '../data/history_repository.dart';
import '../data/host_repository.dart';
import '../data/macro.dart';
import '../data/restored_record.dart';
import '../data/settings_repository.dart';
import '../data/shortcut_layout.dart';
import '../data/synced_repository.dart';
import '../platform/authenticator.dart';
import '../platform/device_files.dart';
import '../platform/elapsed_time.dart';
import '../platform/motion_source.dart';
import '../platform/screen_hold.dart';
import '../platform/speech_input.dart';
import '../platform/system_bridge.dart';
import '../services/api_client.dart';
import '../services/pairing_service.dart';
import '../services/server_directory.dart';
import '../services/signaling_port.dart';
import '../services/sync_service.dart';
import '../services/transfer_manager.dart';
import '../session/peer_link.dart';
import '../session/remote_session.dart';
import '../session/session_manager.dart';
import 'texts.dart';

// Everything that touches Android or the network. Tests and the developer preview replace
// these; nothing below knows the difference.

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
final systemBridgeProvider = Provider<SystemBridge>((_) => AndroidSystemBridge());
final elapsedTimeProvider = Provider<Duration Function()>((_) => elapsedSinceBoot);
final screenHoldProvider = Provider((ref) => ScreenHold(ref.watch(systemBridgeProvider)));
final deviceFilesProvider = Provider<DeviceFiles>((_) => const AndroidDeviceFiles());
final authenticatorProvider = Provider<Authenticator>((_) => LocalAuthenticator());
final motionSourceProvider = Provider<MotionSource>((_) => const GyroscopeMotionSource());
final speechInputProvider = Provider<SpeechInput>((_) => SystemSpeechInput());
final signalingFactoryProvider = Provider<SignalingFactory>((_) => ServerSignaling.new);
final peerLinkFactoryProvider = Provider<PeerLinkFactory>((_) => RtcPeerLink.open);
final serverApiProvider = Provider<ServerApi Function(Uri server)>((ref) {
  final identity = ref.watch(identityProvider);
  return (server) => HttpServerApi(server: server, identity: identity);
});

// Values that are loaded before the first frame, see bootstrap.dart.

final identityProvider = Provider<DeviceIdentity>((_) => throw StateError('set at start'));
final deviceNameProvider = Provider<String>((_) => throw StateError('set at start'));
final initialSettingsProvider = Provider<AppSettings>((_) => const AppSettings());

// Repositories.

final hostRepositoryProvider = Provider((ref) => HostRepository(ref.watch(databaseProvider)));
final syncedRepositoryProvider = Provider((ref) => SyncedRepository(ref.watch(databaseProvider)));
final historyRepositoryProvider = Provider((ref) => HistoryRepository(ref.watch(databaseProvider)));
final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

// Services.

final serverDirectoryProvider = Provider<ServerDirectory>((ref) {
  final directory = ServerDirectory(
    identity: ref.watch(identityProvider),
    deviceName: ref.watch(deviceNameProvider),
    hosts: ref.watch(hostRepositoryProvider),
    connect: ref.watch(signalingFactoryProvider),
  )..start();
  ref.onDispose(directory.dispose);
  return directory;
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    identity: ref.watch(identityProvider),
    directory: ref.watch(serverDirectoryProvider),
    hosts: ref.watch(hostRepositoryProvider),
    records: ref.watch(syncedRepositoryProvider),
    history: ref.watch(historyRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    apiFor: ref.watch(serverApiProvider),
  )..start();
  ref.onDispose(service.dispose);
  return service;
});

final pairingServiceProvider = Provider(
  (ref) => PairingService(directory: ref.watch(serverDirectoryProvider)),
);

final sessionManagerProvider = Provider<SessionManager>((ref) {
  final manager = SessionManager(
    directory: ref.watch(serverDirectoryProvider),
    hosts: ref.watch(hostRepositoryProvider),
    history: ref.watch(historyRepositoryProvider),
    openLink: ref.watch(peerLinkFactoryProvider),
    options: () {
      final settings = ref.read(settingsProvider);
      return SessionOptions(quality: settings.quality, audio: settings.sound);
    },
  );
  ref.onDispose(manager.closeAll);
  return manager;
});

final transferManagerProvider = Provider<TransferManager>((ref) {
  final manager = TransferManager(
    sessions: ref.watch(sessionManagerProvider),
    files: ref.watch(deviceFilesProvider),
    system: ref.watch(systemBridgeProvider),
    history: ref.watch(historyRepositoryProvider),
    texts: () => LocalizedTransferTexts(ref.read(settingsProvider).language),
  );
  ref.onDispose(manager.dispose);
  return manager;
});

// State for the screens.

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialSettingsProvider);

  /// Applies the change at once and stores it afterwards; a slider can't wait for a disk.
  void change(AppSettings Function(AppSettings settings) edit) {
    state = edit(state);
    unawaited(ref.read(settingsRepositoryProvider).save(state));
  }
}

final hostsProvider = StreamProvider<List<HostRow>>(
  (ref) => ref.watch(hostRepositoryProvider).watchAll(),
);

final hostProvider = Provider.family<HostRow?, String>(
  (ref, id) => ref.watch(hostsProvider).value?.where((host) => host.id == id).firstOrNull,
);

final directoryStateProvider = NotifierProvider<DirectoryNotifier, DirectoryState>(
  DirectoryNotifier.new,
);

class DirectoryNotifier extends Notifier<DirectoryState> {
  @override
  DirectoryState build() {
    final directory = ref.watch(serverDirectoryProvider);
    final subscription = directory.states.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return directory.state;
  }
}

final macrosProvider = StreamProvider.family<List<Macro>, String>(
  (ref, hostId) => ref.watch(syncedRepositoryProvider).watchMacros(hostId),
);

/// Records from the backup that wait for the user's approval.
final restoredProvider = StreamProvider.family<List<RestoredRecord>, String>(
  (ref, hostId) => ref.watch(syncedRepositoryProvider).watchRestored(hostId),
);

/// Fires when a macro of any PC changes, for the home-screen widget.
final allMacrosProvider = StreamProvider<int>(
  (ref) => ref.watch(syncedRepositoryProvider).watchMacroChanges(),
);

final shortcutLayoutProvider = StreamProvider.family<ShortcutLayout, String>(
  (ref, hostId) => ref.watch(syncedRepositoryProvider).watchLayout(hostId),
);

/// Sessions of one PC, or of all with a null ID.
final sessionHistoryProvider = StreamProvider.family<List<SessionLogRow>, String?>(
  (ref, hostId) => ref.watch(historyRepositoryProvider).watchSessions(hostId: hostId),
);

final transferHistoryProvider = StreamProvider<List<TransferRow>>(
  (ref) => ref.watch(historyRepositoryProvider).watchTransfers(),
);

final activeTransfersProvider = NotifierProvider<ActiveTransfersNotifier, List<ActiveTransfer>>(
  ActiveTransfersNotifier.new,
);

class ActiveTransfersNotifier extends Notifier<List<ActiveTransfer>> {
  @override
  List<ActiveTransfer> build() {
    final active = ref.watch(transferManagerProvider).active;
    void update() => state = active.value;
    active.addListener(update);
    ref.onDispose(() => active.removeListener(update));
    return active.value;
  }
}
