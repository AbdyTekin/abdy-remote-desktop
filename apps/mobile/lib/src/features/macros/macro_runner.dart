import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/macro.dart';
import '../../session/remote_session.dart';
import '../session/problem_texts.dart';

enum MacroRunPhase { running, done, failed }

/// What the tiles show, by macro ID. A finished run disappears again after a moment.
final macroRunsProvider = NotifierProvider<MacroRunner, Map<String, MacroRunPhase>>(
  MacroRunner.new,
);

/// Runs macros on the PC (FR-42). Uses the open session if there is one, otherwise a short
/// one without a screen stream.
class MacroRunner extends Notifier<Map<String, MacroRunPhase>> {
  static const Duration _resultTime = Duration(milliseconds: 1600);

  @override
  Map<String, MacroRunPhase> build() => const {};

  /// Returns null on success, or the text that explains what went wrong.
  Future<String?> run(Macro macro, L10n l10n) async {
    if (state[macro.id] == MacroRunPhase.running) return null;
    _set(macro.id, MacroRunPhase.running);
    final lease = ref.read(sessionManagerProvider).acquire(macro.hostId, SessionMode.data);
    String? problem;
    try {
      final session = await lease.usable();
      final answer = await session.ask(
        (id) => RunMacro(ref: id, steps: macro.steps),
        timeout: _timeoutOf(macro),
      );
      if (answer is ActionResult && !answer.isOk) problem = _textFor(answer.code, l10n);
    } on SessionException catch (error) {
      problem = describeProblem(l10n, error.problem).title;
    } finally {
      lease.release();
    }
    if (!ref.mounted) return problem;
    _set(macro.id, problem == null ? MacroRunPhase.done : MacroRunPhase.failed);
    Timer(_resultTime, () {
      if (ref.mounted) state = {...state}..remove(macro.id);
    });
    return problem;
  }

  void _set(String id, MacroRunPhase phase) => state = {...state, id: phase};

  static Duration _timeoutOf(Macro macro) {
    final pauses = macro.steps.whereType<MacroDelay>().fold(0, (sum, s) => sum + s.milliseconds);
    // The PC waits up to 15 seconds for the window of each app.
    final windows = macro.steps
        .where((s) => s is MacroOpenApp || s is MacroOpenLink || s is MacroClaudeChat)
        .length;
    return Duration(seconds: 20 + 18 * windows, milliseconds: pauses);
  }

  static String _textFor(String code, L10n l10n) => switch (code) {
    'app_not_allowed' => l10n.macroAppNotAllowed,
    'app_failed' || 'launch_failed' => l10n.macroAppFailed,
    'app_not_in_front' => l10n.macroAppNotInFront,
    'input_blocked' => l10n.noticeInputBlocked,
    'busy' => l10n.macroBusy,
    'cancelled' => l10n.macroCancelled,
    _ => l10n.macroFailed(code),
  };
}
