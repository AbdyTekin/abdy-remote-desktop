import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

import '../../l10n/generated/app_localizations.dart';
import '../core/app_log.dart';
import '../core/config_store.dart';
import '../core/host_config.dart';
import '../core/server_link.dart';
import '../files/receiving_file.dart';
import '../input/input_events.dart';
import '../input/release_guard.dart';
import '../pairing/pairing_controller.dart';
import '../session/session_controller.dart';
import '../session/session_services.dart';
import '../session/session_transport.dart';
import '../system/app_launcher.dart';
import '../system/autostart.dart';
import '../system/cursor_source.dart';
import '../system/monitors.dart';
import '../system/native_shell.dart';
import '../system/power_control.dart';
import 'keep_awake.dart';
import 'keep_awake_power.dart';
import 'shell_presenter.dart';

/// The parts of the host that touch the operating system or the network.
class HostPlatform {
  const HostPlatform({
    required this.shell,
    required this.monitors,
    required this.cursor,
    required this.injector,
    required this.launcher,
    required this.power,
    required this.autostart,
    required this.createTransport,
    required this.createClient,
    this.onDisplaysChanged,
  });

  final NativeShell shell;
  final MonitorSource monitors;
  final CursorSource cursor;
  final InputInjector injector;
  final AppLauncher launcher;
  final PowerControl power;
  final Autostart autostart;
  final TransportFactory createTransport;
  final SignalingClientFactory createClient;

  /// Lets the injector forget the old desktop size.
  final void Function()? onDisplaysChanged;
}

/// The running host, independent of its window: connects the server, pairing, sessions
/// and the Windows shell with each other.
class HostRuntime {
  HostRuntime({
    required this.identity,
    required this.config,
    required this.log,
    required HostPlatform platform,
    required this.defaultReceiveFolder,
    required this.systemLocale,
    DateTime? startedAt,
  }) : _platform = platform {
    link = ServerLink(
      createClient: platform.createClient,
      startedAt: startedAt,
      handlers: ServerLinkHandlers(
        onMessage: (envelope) => unawaited(sessions.handle(envelope)),
        onPairing: (envelope) => unawaited(pairing.handle(envelope)),
        onPresence: _onPresence,
        onRelayError: (error) => pairing.handleRelayError(error),
        onRevoked: (id) => unawaited(_forget(id)),
      ),
    );
    presenter = ShellPresenter(
      shell: platform.shell,
      texts: () => texts,
      onIndicatorFailed: () => unawaited(sessions.end(SessionEndReason.hostEnded)),
    );
    _keepAwake = KeepAwake(platform.shell);
    _input = ReleaseGuard(platform.injector);
  }

  static const List<Locale> _locales = L10n.supportedLocales;

  /// A new pairing may be missing from a list the server sent a moment earlier.
  static const Duration _presenceGrace = Duration(minutes: 1);

  /// Addresses change several times while a network comes up.
  static const Duration _networkSettleTime = Duration(seconds: 2);

  final DeviceIdentity identity;
  final ConfigController config;
  final AppLog log;
  final HostPlatform _platform;
  final String defaultReceiveFolder;

  /// Language of Windows.
  final Locale Function() systemLocale;

  late final ServerLink link;
  late final ShellPresenter presenter;
  late final KeepAwake _keepAwake;
  late final ReleaseGuard _input;

  late final PairingController pairing = PairingController(
    identity: identity,
    send: link.send,
    config: () => config.value,
    onPaired: (device) => unawaited(config.update((c) => c.withDevice(device))),
    onPairingUndone: (id) => unawaited(config.update((c) => c.withoutDevice(id))),
    isSessionRunning: () => isRemoteControlled,
    unnamed: () => texts.unnamedPhone,
    log: log,
  );

  late final SessionController sessions = SessionController(
    send: link.send,
    onConnected: _onConnected,
    services: SessionServices(
      config: () => config.value,
      shell: shell,
      monitors: _platform.monitors,
      cursor: _platform.cursor,
      injector: _input,
      launcher: _platform.launcher,
      power: KeepAwakePower(_platform.power, _keepAwake),
      createTransport: _platform.createTransport,
      receiveFolder: () => receiveFolder,
      monitorName: (monitor) => texts.monitorName(monitor.number),
      onFilesSaved: (names) => unawaited(presenter.notifyFiles(names)),
      isLocked: () => _isLocked,
      log: log,
    ),
  );

  final List<StreamSubscription<Object?>> _subscriptions = [];
  HostConfig? _applied;
  bool _isLocked = false;
  Timer? _networkTimer;

  NativeShell get shell => _platform.shell;
  Autostart get autostart => _platform.autostart;
  String get receiveFolder => config.value.receiveFolder ?? defaultReceiveFolder;

  /// While a phone is connected, a click or a key in this window may come from the phone.
  bool get isRemoteControlled => sessions.value != null;

  Locale get locale => switch (config.value.language) {
    LanguageChoice.tr => const Locale('tr'),
    LanguageChoice.en => const Locale('en'),
    LanguageChoice.system => _locales.firstWhere(
      (locale) => locale.languageCode == systemLocale().languageCode,
      orElse: () => const Locale('en'),
    ),
  };

  L10n get texts => lookupL10n(locale);

  Future<void> start() async {
    config.addListener(_onConfigChanged);
    link.addListener(_onLinkChanged);
    sessions.addListener(_onSessionChanged);
    pairing.addListener(_onPairingChanged);
    _subscriptions
      ..add(shell.events.listen(_onShellEvent))
      ..add(shell.menuSelections.listen(_onMenu));
    _keepAwake.setPluggedIn(pluggedIn: await shell.isOnAcPower());
    _onConfigChanged();
    // Off the UI thread: the folder may be on a slow disk.
    unawaited(compute(ReceivingFile.deleteLeftovers, receiveFolder));
  }

  /// Changes what phones may do: allowed apps, shared folders and the receive folder.
  /// Refused while a phone is connected, so that it can't widen its own rights by pressing
  /// the buttons here. Returns whether the change was made.
  Future<bool> changePermissions(HostConfig Function(HostConfig config) change) async {
    if (isRemoteControlled) {
      log.add('permissions', 'refused_during_session');
      return false;
    }
    await config.update(change);
    return true;
  }

  /// Removes a phone at the owner's request. Works offline: the key is deleted here right
  /// away, and the server hears about it now or at the next login.
  Future<void> revoke(String deviceId) async {
    await _forget(deviceId);
    try {
      await link.send(kServerAddress, PairRevoke(deviceId));
    } on ProtocolException {
      log.add('pairing', 'revoke_pending');
    }
  }

  Future<void> openReceiveFolder() async {
    await Directory(receiveFolder).create(recursive: true);
    await Process.start('explorer.exe', [receiveFolder], mode: ProcessStartMode.detached);
  }

  Future<void> quit() async {
    await pairing.cancel();
    await sessions.end(SessionEndReason.shuttingDown);
    await link.close();
    await shell.quit();
  }

  Future<void> dispose() async {
    _networkTimer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await sessions.end(SessionEndReason.shuttingDown);
    _input.dispose();
    await link.close();
    pairing.dispose();
  }

  Future<void> _forget(String deviceId) async {
    if (config.value.device(deviceId) == null) return;
    // The key goes first, so nothing the phone sends from now on is accepted.
    final saved = config.update((c) => c.withoutDevice(deviceId));
    await sessions.onRevoked(deviceId);
    await saved;
    log.add('pairing', 'revoked');
  }

  /// Compares the server's list with ours after each login, which settles pairings that
  /// ended while one side was offline.
  void _onPresence(PresenceUpdate update) {
    if (!update.full) return;
    final server = config.value.server?.toString();
    final known = {for (final peer in update.peers) peer.deviceId};
    final now = DateTime.now();
    for (final device in config.value.devices) {
      final isSettled = now.difference(device.pairedAt) > _presenceGrace;
      if (device.server == server && isSettled && !known.contains(device.id)) {
        unawaited(_forget(device.id));
      }
    }
    for (final id in known) {
      if (config.value.device(id) == null) {
        unawaited(link.send(kServerAddress, PairRevoke(id)).then((_) {}, onError: (Object _) {}));
      }
    }
  }

  void _onConnected(String deviceId, DateTime time) {
    final device = config.value.device(deviceId);
    if (device != null) unawaited(config.update((c) => c.withDevice(device.usedAt(time))));
  }

  void _onConfigChanged() {
    final before = _applied;
    final now = _applied = config.value;
    link.apply(now);
    _keepAwake.setEnabled(enabled: now.keepAwake);
    _refreshTray();
    if (before == null) return;
    if (before.language != now.language) presenter.showSession(sessions.value);
    if (before.apps != now.apps ||
        before.folders != now.folders ||
        before.clipboardSync != now.clipboardSync ||
        before.deviceName != now.deviceName) {
      sessions.withSession((session) => session.sendHostInfo());
    }
  }

  void _onLinkChanged() {
    _refreshTray();
    if (link.value.isOnline) sessions.withSession((session) => session.onSignalingBack());
  }

  void _onSessionChanged() {
    presenter.showSession(sessions.value);
    _refreshTray();
  }

  void _onPairingChanged() {
    // The request has to be noticed even when the window is behind others.
    if (pairing.value is PairingApproval) unawaited(shell.showWindow());
  }

  void _refreshTray() =>
      unawaited(presenter.updateTray(session: sessions.value, isOnline: link.value.isOnline));

  void _onMenu(String id) {
    switch (TrayAction.values.asNameMap()[id]) {
      case TrayAction.open:
        unawaited(shell.showWindow());
      case TrayAction.pair:
        unawaited(shell.showWindow());
        unawaited(pairing.start());
      case TrayAction.endSession:
        unawaited(sessions.end(SessionEndReason.hostEnded));
      case TrayAction.quit:
        unawaited(quit());
      case null:
        break;
    }
  }

  void _onShellEvent(ShellEvent event) {
    switch (event) {
      case ShellEvent.endSession:
        unawaited(sessions.end(SessionEndReason.hostEnded));
      case ShellEvent.windowClosed:
        // A code must not stay valid when nobody can see it.
        unawaited(pairing.cancel());
        if (!config.value.closeHintShown) {
          unawaited(presenter.explainTray());
          unawaited(config.update((c) => c.copyWith(closeHintShown: true)));
        }
      case ShellEvent.clipboardChanged:
        sessions.withSession((session) => unawaited(session.onLocalClipboard()));
      case ShellEvent.displaysChanged:
        _platform.onDisplaysChanged?.call();
        sessions.withSession((session) => unawaited(session.onDisplaysChanged()));
      case ShellEvent.locked:
        _isLocked = true;
        sessions.withSession((session) => session.onLockChanged(locked: true));
      case ShellEvent.unlocked:
        _isLocked = false;
        _input.retry();
        sessions.withSession((session) => session.onLockChanged(locked: false));
      case ShellEvent.resumed:
        // Sleep released the request, and the old connection is dead.
        _keepAwake.renew();
        link.reconnect();
      case ShellEvent.networkChanged:
        _networkTimer?.cancel();
        _networkTimer = Timer(_networkSettleTime, link.reconnect);
      case ShellEvent.powerSourceChanged:
        unawaited(shell.isOnAcPower().then((onAc) => _keepAwake.setPluggedIn(pluggedIn: onAc)));
      case ShellEvent.systemShutdown:
        unawaited(sessions.end(SessionEndReason.shuttingDown));
    }
  }
}
