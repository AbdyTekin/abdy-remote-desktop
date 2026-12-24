import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/host_repository.dart';
import '../features/files/send_files.dart';
import '../features/lock/lock_controller.dart';
import '../features/macros/macro_tile.dart';
import '../platform/system_bridge.dart';
import '../widgets/common.dart';
import 'lifecycle.dart';
import 'providers.dart';
import 'router.dart';
import 'texts.dart';

/// Reacts to what happens outside of the app's pages: a changed network, files from the
/// share sheet, taps on the widget, and going to the background.
class AppCoordinator extends ConsumerStatefulWidget {
  const AppCoordinator({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppCoordinator> createState() => _AppCoordinatorState();
}

class _AppCoordinatorState extends ConsumerState<AppCoordinator> with WidgetsBindingObserver {
  final List<StreamSubscription<void>> _subscriptions = [];
  late final SystemBridge _system = ref.read(systemBridgeProvider);

  /// Android doesn't freeze an app that was away for less than this.
  static const Duration _healthyAbsence = Duration(seconds: 8);

  Duration? _leftAt;

  /// Taken out of Android's inbox, but not carried out yet.
  final Queue<ExternalRequest> _requests = Queue();
  Timer? _widgetTimer;
  String? _lastWidget;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscriptions
      ..add(_system.networkChanges.listen((_) => _onNetworkChanged()))
      ..add(_system.requestsAdded.listen((_) => _handleRequests()));
    // Opens the connections and starts the backup; neither belongs to a page.
    ref.read(syncServiceProvider);
    unawaited(_system.hideFromRecents(hidden: ref.read(settingsProvider).lockEnabled));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleRequests();
      _scheduleWidget();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetTimer?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = ref.read(elapsedTimeProvider)();
    if (state == AppLifecycleState.paused) _leftAt = now;
    if (state != AppLifecycleState.resumed) return;
    final left = _leftAt;
    _leftAt = null;
    final directory = ref.read(serverDirectoryProvider);
    if (left != null && now - left >= _healthyAbsence) {
      unawaited(directory.reconnect());
    } else {
      // Glancing at a notification is no reason to drop a working connection.
      directory.retry();
    }
    unawaited(_handleRequests());
  }

  /// Swallows every page that Android asks for. The app has no links from outside, and a page
  /// opened by another app would replace a running session, even below the lock.
  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async => true;

  void _onNetworkChanged() {
    unawaited(ref.read(serverDirectoryProvider).reconnect());
    ref.read(sessionManagerProvider).onNetworkChanged();
  }

  /// Whether something may be done in the user's name: the app is in front of them and
  /// unlocked (FR-05). This observer hears of a return before the lock does, so the lock is
  /// told first.
  bool _mayAct() {
    if (!mounted || !isAppResumed) return false;
    ref.read(lockProvider.notifier).onReturn();
    return ref.read(lockProvider) == LockPhase.unlocked;
  }

  /// Requests wait until the app is in front and unlocked. That is checked again for each
  /// one, because the one before may have taken long enough for the app to lock.
  Future<void> _handleRequests() async {
    if (!_mayAct()) return;
    _requests.addAll(await _system.takeRequests());
    if (_requests.isEmpty) return;
    // Right after the start the first page may not be there yet.
    await WidgetsBinding.instance.endOfFrame;
    while (_requests.isNotEmpty && _mayAct()) {
      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      await _handle(context, _requests.removeFirst());
    }
  }

  Future<void> _handle(BuildContext context, ExternalRequest request) async {
    switch (request) {
      case ShareFilesRequest(:final uris):
        final files = await ref.read(deviceFilesProvider).describe(uris);
        if (!context.mounted) return;
        if (files.isEmpty) {
          showMessage(context, context.l10n.pickerFailed);
        } else {
          await ShareSheet.show(context, files);
        }
      case OpenHostRequest(:final hostId):
        final host = await ref.read(hostRepositoryProvider).byId(hostId);
        if (host != null && context.mounted) _showPanel(context, hostId);
      case RunMacroRequest(:final hostId, :final macroId):
        final macros = await ref.read(syncedRepositoryProvider).macros(hostId);
        final macro = macros.where((macro) => macro.id == macroId).firstOrNull;
        if (macro == null || !context.mounted) return;
        // The database may have answered after the app was left.
        if (!_mayAct()) return _requests.addFirst(request);
        _showPanel(context, hostId);
        await runMacro(context, ref, macro);
    }
  }

  /// A running screen session stays where it is; its own panel has the same content.
  void _showPanel(BuildContext context, String hostId) {
    final router = GoRouter.of(context);
    if (router.state.uri.path == '/session/$hostId') return;
    router.go('/');
    unawaited(router.push('/panel/$hostId'));
  }

  /// Writes the widget's content whenever something it shows has changed.
  void _scheduleWidget() {
    _widgetTimer?.cancel();
    _widgetTimer = Timer(const Duration(milliseconds: 600), () => unawaited(_updateWidget()));
  }

  Future<void> _updateWidget() async {
    if (!mounted) return;
    final settings = ref.read(settingsProvider);
    final hosts = (await ref.read(hostRepositoryProvider).all()).where((host) => !host.revoked);
    final host =
        hosts.where((host) => host.id == settings.widgetHostId).firstOrNull ?? hosts.firstOrNull;
    if (!mounted) return;
    if (host == null) {
      await _system.updateWidget(null);
      return;
    }
    final l10n = l10nFor(settings.language);
    final isOnline = ref.read(directoryStateProvider).isHostOnline(host) ?? false;
    final macros = await ref.read(syncedRepositoryProvider).macros(host.id);
    // Only changes count: the time in the text must not cause an update of its own.
    final state = jsonEncode([
      host.id,
      host.displayName,
      isOnline,
      l10n.localeName,
      for (final macro in macros.take(2)) macro.name,
    ]);
    if (state == _lastWidget) return;
    _lastWidget = state;
    final time = DateFormat.Hm(l10n.localeName).format(DateTime.now());
    await _system.updateWidget(
      jsonEncode({
        'hostId': host.id,
        'title': host.displayName,
        'online': isOnline,
        'status': isOnline ? l10n.widgetOnline(time) : l10n.widgetOffline(time),
        'macros': [
          for (final macro in macros.take(2)) {'id': macro.id, 'name': macro.name},
        ],
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(lockProvider, (_, phase) {
        if (phase == LockPhase.unlocked) unawaited(_handleRequests());
      })
      ..listen(settingsProvider, (before, after) {
        if (before?.lockEnabled != after.lockEnabled) {
          unawaited(_system.hideFromRecents(hidden: after.lockEnabled));
        }
        _scheduleWidget();
      })
      ..listen(directoryStateProvider, (_, _) => _scheduleWidget())
      ..listen(hostsProvider, (_, _) => _scheduleWidget())
      ..listen(allMacrosProvider, (_, _) => _scheduleWidget());
    return widget.child;
  }
}
