import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/session_status.dart';
import '../../widgets/common.dart';
import 'problem_texts.dart';
import 'session_colors.dart';

/// Steps from the tap to the first picture (FR-04). Naming the step that takes long tells
/// the user where to look.
class ConnectingView extends StatelessWidget {
  const ConnectingView({
    required this.hostName,
    required this.phase,
    required this.onCancel,
    super.key,
  });

  final String hostName;
  final SessionPhase phase;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final steps = [l10n.stepServer, l10n.stepHost, l10n.stepPath, l10n.stepPicture];
    final current = switch (phase) {
      SessionPhase.reachingServer => 0,
      SessionPhase.askingHost => 1,
      SessionPhase.findingPath => 2,
      _ => 3,
    };
    return ColoredBox(
      color: SessionColors.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.connectingTo(hostName),
                    style: theme.textTheme.headlineSmall?.copyWith(color: SessionColors.text),
                  ),
                  const SizedBox(height: 24),
                  for (final (index, step) in steps.indexed)
                    _StepRow(
                      text: step,
                      state: index < current
                          ? _StepState.done
                          : index == current
                          ? _StepState.current
                          : _StepState.waiting,
                    ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: onCancel,
                    child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _StepState { done, current, waiting }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.text, required this.state});

  final String text;
  final _StepState state;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: state == _StepState.current,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 22,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: switch (state) {
                _StepState.done => const Icon(
                  key: ValueKey('done'),
                  Icons.check_circle,
                  size: 22,
                  color: SessionColors.accent,
                ),
                _StepState.current => const Padding(
                  padding: EdgeInsets.all(2),
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: SessionColors.accent),
                ),
                _StepState.waiting => const Icon(
                  key: ValueKey('waiting'),
                  Icons.circle_outlined,
                  size: 22,
                  color: SessionColors.line,
                ),
              },
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                color: state == _StepState.waiting ? SessionColors.soft : SessionColors.text,
                fontWeight: state == _StepState.current ? FontWeight.w600 : FontWeight.w400,
              ),
              child: Text(text),
            ),
          ),
        ],
      ),
    ),
  );
}

class SessionProblemView extends StatelessWidget {
  const SessionProblemView({
    required this.problem,
    required this.onRetry,
    required this.onClose,
    super.key,
  });

  final SessionProblem problem;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = describeProblem(l10n, problem);
    return ColoredBox(
      color: SessionColors.background,
      child: SafeArea(
        child: MessageView(
          icon: text.icon,
          title: text.title,
          text: text.text,
          isError: true,
          actions: [
            if (text.canRetry) FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
            OutlinedButton(onPressed: onClose, child: Text(l10n.goToList)),
          ],
        ),
      ),
    );
  }
}

/// Covers the frozen picture while the path is rebuilt. Zoom, modifiers and the open
/// keyboard stay as they are (FR-07).
class ReconnectingOverlay extends StatelessWidget {
  const ReconnectingOverlay({required this.onEnd, super.key});

  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => _Overlay(
    leading: const SizedBox.square(
      dimension: 24,
      child: CircularProgressIndicator(strokeWidth: 3, color: SessionColors.accent),
    ),
    title: context.l10n.reconnectingTitle,
    text: context.l10n.reconnectingText,
    onEnd: onEnd,
  );
}

/// Shown until the PC reports that somebody has unlocked it.
class PcLockedOverlay extends StatelessWidget {
  const PcLockedOverlay({required this.onEnd, super.key});

  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => _Overlay(
    leading: const Icon(Icons.lock_outline, color: SessionColors.warm),
    title: context.l10n.noticeLockedTitle,
    text: context.l10n.noticeLocked,
    onEnd: onEnd,
  );
}

class _Overlay extends StatelessWidget {
  const _Overlay({
    required this.leading,
    required this.title,
    required this.text,
    required this.onEnd,
  });

  final Widget leading;
  final String title;
  final String text;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: SessionColors.background.withValues(alpha: 0.78),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
          constraints: const BoxConstraints(maxWidth: 480),
          decoration: BoxDecoration(
            color: SessionColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: 18),
              Flexible(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      Text(
                        text,
                        style: theme.textTheme.bodyMedium?.copyWith(color: SessionColors.soft),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: onEnd, child: Text(context.l10n.toolEnd)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reads [text] to users of a screen reader without moving their focus.
void announce(BuildContext context, String text) =>
    SemanticsService.sendAnnouncement(View.of(context), text, Directionality.of(context));
