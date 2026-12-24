import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/session_status.dart';

/// Cause and remedy of a problem, in words the user can act on (FR-04).
class ProblemText {
  const ProblemText(this.icon, this.title, this.text, {this.canRetry = true});

  final IconData icon;
  final String title;
  final String text;
  final bool canRetry;
}

ProblemText describeProblem(L10n l10n, SessionProblem problem) => switch (problem) {
  SessionProblem.serverUnreachable => ProblemText(
    Icons.cloud_off,
    l10n.serverUnreachableTitle,
    l10n.serverUnreachableText,
  ),
  SessionProblem.clockSkew => ProblemText(
    Icons.schedule,
    l10n.problemClockTitle,
    l10n.problemClockText,
  ),
  SessionProblem.hostOffline => ProblemText(
    Icons.power_off_outlined,
    l10n.problemOfflineTitle,
    l10n.problemOfflineText,
  ),
  SessionProblem.notPaired || SessionProblem.revoked => ProblemText(
    Icons.link_off,
    l10n.problemNotPairedTitle,
    l10n.problemNotPairedText,
    canRetry: false,
  ),
  SessionProblem.busy => ProblemText(
    Icons.people_outline,
    l10n.problemBusyTitle,
    l10n.problemBusyText,
  ),
  SessionProblem.captureFailed => ProblemText(
    Icons.desktop_access_disabled,
    l10n.problemCaptureTitle,
    l10n.problemCaptureText,
  ),
  SessionProblem.hostError => ProblemText(
    Icons.error_outline,
    l10n.problemHostTitle,
    l10n.problemHostText,
  ),
  SessionProblem.noAnswer => ProblemText(
    Icons.hourglass_empty,
    l10n.problemNoAnswerTitle,
    l10n.problemNoAnswerText,
  ),
  SessionProblem.noPath => ProblemText(
    Icons.route,
    l10n.problemNoPathTitle,
    l10n.problemNoPathText,
  ),
  SessionProblem.connectionLost => ProblemText(
    Icons.signal_wifi_connected_no_internet_4,
    l10n.problemLostTitle,
    l10n.problemLostText,
  ),
  SessionProblem.endedByHost => ProblemText(
    Icons.stop_circle_outlined,
    l10n.problemEndedTitle,
    l10n.problemEndedText,
  ),
  SessionProblem.replaced => ProblemText(
    Icons.swap_horiz,
    l10n.problemReplacedTitle,
    l10n.problemReplacedText,
  ),
  SessionProblem.hostShutdown => ProblemText(
    Icons.power_settings_new,
    l10n.problemShutdownTitle,
    l10n.problemShutdownText,
  ),
};
