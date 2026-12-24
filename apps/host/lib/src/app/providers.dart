import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/host_config.dart';
import '../core/server_link.dart';
import '../pairing/pairing_controller.dart';
import '../session/session_controller.dart';
import '../system/app_launcher.dart';
import '../system/app_windows.dart';
import 'host_runtime.dart';

/// The running host. Set in `main` and in the widget tests.
final runtimeProvider = Provider<HostRuntime>(
  (ref) => throw StateError('runtimeProvider needs an override'),
);

/// Installed programs worth offering for the allow list.
final suggestedAppsProvider = Provider<List<ApprovedApp>>(
  (ref) => suggestedApps(
    environment: Platform.environment,
    hasClaude: const Win32AppWindows().hasClaude,
    exists: (path) => File(path).existsSync(),
  ),
);

final configProvider = _mirror<HostConfig>((runtime) => runtime.config);
final serverLinkProvider = _mirror<ServerLinkState>((runtime) => runtime.link);
final pairingProvider = _mirror<PairingState>((runtime) => runtime.pairing);
final sessionProvider = _mirror<ActiveSession?>((runtime) => runtime.sessions);

/// The runtime lives longer than any widget and doesn't know Riverpod; this makes one of
/// its values watchable.
NotifierProvider<_Mirror<T>, T> _mirror<T>(ValueListenable<T> Function(HostRuntime) select) =>
    NotifierProvider<_Mirror<T>, T>(() => _Mirror<T>(select));

class _Mirror<T> extends Notifier<T> {
  _Mirror(this._select);

  final ValueListenable<T> Function(HostRuntime runtime) _select;

  @override
  T build() {
    final source = _select(ref.watch(runtimeProvider));
    void update() => state = source.value;
    source.addListener(update);
    ref.onDispose(() => source.removeListener(update));
    return source.value;
  }
}
