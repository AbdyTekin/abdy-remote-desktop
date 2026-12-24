import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../core/host_config.dart';
import '../input/input_controller.dart';
import '../system/app_launcher.dart';

/// Runs macros from the phone (FR-42).
///
/// Everything is checked before the first step runs, so a macro with one forbidden step
/// has no effect at all. Apps are looked up in the allow list by ID; there is no step
/// that takes a path or a command.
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
      if (step is MacroOpenApp && !apps.containsKey(step.appId)) return 'app_not_allowed';
    }
    final cancelled = _cancelled = Completer<void>();
    try {
      for (final step in steps) {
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
            if (!await _launcher.launch(apps[appId]!)) return 'launch_failed';
        }
        await _wait(stepPause, cancelled);
      }
      return cancelled.isCompleted ? 'cancelled' : ActionResult.okCode;
    } finally {
      _cancelled = null;
    }
  }

  /// Stops before the next step, also in the middle of a delay.
  void cancel() {
    final cancelled = _cancelled;
    if (cancelled != null && !cancelled.isCompleted) cancelled.complete();
  }

  static Future<void> _wait(Duration time, Completer<void> cancelled) =>
      Future.any([Future<void>.delayed(time), cancelled.future]);
}
