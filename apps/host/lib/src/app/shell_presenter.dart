import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../../l10n/generated/app_localizations.dart';
import '../session/session_controller.dart';
import '../system/native_shell.dart';

enum TrayAction { open, pair, endSession, quit }

/// Shows the state of the host outside its window: tray icon, session bar and
/// notifications (FR-06).
class ShellPresenter {
  ShellPresenter({
    required NativeShell shell,
    required L10n Function() texts,
    required void Function() onIndicatorFailed,
  }) : _shell = shell,
       _texts = texts,
       _onIndicatorFailed = onIndicatorFailed;

  final NativeShell _shell;
  final L10n Function() _texts;

  /// Without a visible indicator there must be no session.
  final void Function() _onIndicatorFailed;

  void showSession(ActiveSession? session) {
    if (session == null) {
      unawaited(_shell.hidePill());
      return;
    }
    final texts = _texts();
    final isScreen = session.mode == SessionMode.screen;
    unawaited(
      _shell
          .showPill(
            text: isScreen
                ? texts.pillScreen(session.deviceName)
                : texts.pillData(session.deviceName),
            button: texts.pillEnd,
            screen: isScreen,
          )
          .catchError((Object _) => _onIndicatorFailed()),
    );
  }

  Future<void> updateTray({required ActiveSession? session, required bool isOnline}) {
    final texts = _texts();
    final status = session != null
        ? TrayStatus.session
        : (isOnline ? TrayStatus.ready : TrayStatus.offline);
    final state = switch (session) {
      ActiveSession(mode: SessionMode.screen, :final deviceName) => texts.pillScreen(deviceName),
      ActiveSession(:final deviceName) => texts.sessionDataTitle(deviceName),
      null => isOnline ? texts.statusReady : texts.statusOffline,
    };
    return _shell.updateTray(status, '${texts.appName}\n$state', [
      TrayMenuEntry(TrayAction.open.name, texts.trayOpen, isDefault: true),
      if (session != null) TrayMenuEntry(TrayAction.endSession.name, texts.endSession),
      TrayMenuEntry(TrayAction.pair.name, texts.pairPhone),
      const TrayMenuEntry.separator(),
      TrayMenuEntry(TrayAction.quit.name, texts.trayQuit),
    ]);
  }

  Future<void> explainTray() => _shell.notify(_texts().closeHintTitle, _texts().closeHintBody);

  Future<void> notifyFiles(List<String> names) => _shell.notify(
    _texts().filesReceivedTitle,
    _texts().filesReceivedBody(names.length - 1, names.first),
  );
}
