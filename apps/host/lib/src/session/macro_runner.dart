import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../core/host_config.dart';
import '../input/input_controller.dart';
import '../system/app_launcher.dart';

/// Runs macros from the phone (FR-42).
///
/// Everything is checked before the first step runs, so a macro with one forbidden step
/// has no effect at all. Apps are looked up in the allow list by ID; there is no step
/// that takes a path or a command. After an app was opened the macro waits until its window
/// is in front, so that the following keys can't end up in another program.
class MacroRunner {
  MacroRunner({
    required InputController input,
    required AppLauncher launcher,
    required List<ApprovedApp> Function() allowedApps,
  }) : _input = input,
       _launcher = launcher,
       _allowedApps = allowedApps;

  /// Programs need a moment to notice each step.
  static const Duration stepPause = Duration(milliseconds: 40);

  /// How long an app may take to show its window. A browser with many tabs is slow.
  static const Duration windowTimeout = Duration(seconds: 15);
  static const Duration _windowPoll = Duration(milliseconds: 100);

  /// A window is in front before its text field is ready.
  static const Duration _settleTime = Duration(milliseconds: 400);

  /// Claude first opens the new session and fills in the text.
  static const Duration _claudeTime = Duration(milliseconds: 2500);

  final InputController _input;
  final AppLauncher _launcher;
  final List<ApprovedApp> Function() _allowedApps;
  Completer<void>? _cancelled;

  bool get isRunning => _cancelled != null;

  /// Returns the code for the [ActionResult].
  Future<String> run(List<MacroStep> steps) async {
    if (isRunning) return 'busy';
    final apps = {for (final app in _allowedApps()) app.id: app};
    for (final step in steps) {
      final isAllowed = switch (step) {
        MacroOpenApp(:final appId) => apps.containsKey(appId),
        MacroOpenLink(:final appId, :final url) =>
          apps[appId]?.kind == AppKind.browser && parseWebLink(url) != null,
        MacroClaudeChat(:final appId) => apps[appId]?.kind == AppKind.claude,
        _ => true,
      };
      if (!isAllowed) return 'app_not_allowed';
    }
    final cancelled = _cancelled = Completer<void>();
    try {
      for (final (index, step) in steps.indexed) {
        if (cancelled.isCompleted) return 'cancelled';
        switch (step) {
          case MacroKeys(:final keys):
            _input.combo(keys);
          case MacroText(:final text):
            _input.text(text);
          case MacroMedia(:final action):
            _input.media(action);
          case MacroDelay(:final milliseconds):
            await _wait(Duration(milliseconds: milliseconds), cancelled);
          case MacroOpenApp(:final appId):
            final app = apps[appId]!;
            if (!await _launcher.open(app)) return 'launch_failed';
            if (!await _waitForWindow(app, cancelled) && _hasInput(steps.skip(index + 1))) {
              return cancelled.isCompleted ? 'cancelled' : 'app_not_in_front';
            }
          case MacroOpenLink(:final appId, :final url):
            final app = apps[appId]!;
            if (!await _launcher.open(app, link: parseWebLink(url))) return 'launch_failed';
            if (!await _waitForWindow(app, cancelled) && _hasInput(steps.skip(index + 1))) {
              return cancelled.isCompleted ? 'cancelled' : 'app_not_in_front';
            }
          case MacroClaudeChat(:final appId, :final prompt, :final send):
            final app = apps[appId]!;
            if (!await _launcher.open(app, link: claudeChatLink(prompt))) return 'launch_failed';
            final isInFront = await _waitForWindow(app, cancelled);
            if (!isInFront && (send || _hasInput(steps.skip(index + 1)))) {
              return cancelled.isCompleted ? 'cancelled' : 'app_not_in_front';
            }
            if (!send || prompt.isEmpty) break;
            await _wait(_claudeTime, cancelled);
            if (cancelled.isCompleted) return 'cancelled';
            if (!_launcher.isInFront(app)) return 'app_not_in_front';
            _input.combo(const [RemoteKey.enter]);
        }
        await _wait(stepPause, cancelled);
      }
      return cancelled.isCompleted ? 'cancelled' : ActionResult.okCode;
    } finally {
      _cancelled = null;
    }
  }

  static bool _hasInput(Iterable<MacroStep> steps) =>
      steps.any((step) => step is MacroKeys || step is MacroText);

  /// False when the window didn't come to the front in time.
  Future<bool> _waitForWindow(ApprovedApp app, Completer<void> cancelled) async {
    final polls = windowTimeout.inMilliseconds ~/ _windowPoll.inMilliseconds;
    for (var i = 1; !_launcher.isInFront(app); i++) {
      if (cancelled.isCompleted || i > polls) return false;
      await _wait(_windowPoll, cancelled);
      // Most programs come to the front by themselves.
      if (i % 10 == 0) _launcher.bringToFront(app);
    }
    await _wait(_settleTime, cancelled);
    return !cancelled.isCompleted;
  }

  /// Stops before the next step, also in the middle of a delay.
  void cancel() {
    final cancelled = _cancelled;
    if (cancelled != null && !cancelled.isCompleted) cancelled.complete();
  }

  static Future<void> _wait(Duration time, Completer<void> cancelled) =>
      Future.any([Future<void>.delayed(time), cancelled.future]);
}
