import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../app/providers.dart';
import '../pairing/pairing_controller.dart';
import 'widgets/qr_view.dart';
import 'widgets/session_notice.dart';

/// The whole pairing process in one dialog: code, approval and result (FR-01).
class PairingDialog extends ConsumerWidget {
  const PairingDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The last state stays on screen while the dialog fades out.
    final state = ref.watch(pairingProvider);
    ref.listen(pairingProvider, (_, next) {
      if (next is PairingIdle) Navigator.pop(context);
    });
    return PopScope(
      canPop: false,
      // Escape. For an open request this is a refusal, never an approval.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(ref.read(runtimeProvider).pairing.cancel());
      },
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: switch (state) {
              PairingWaiting() => _CodeView(state: state),
              PairingApproval() => _ApprovalView(state: state),
              PairingDone(:final name) => _DoneView(name: name),
              PairingFailed(:final failure) => _FailedView(failure: failure),
              PairingIdle() => const SizedBox(width: 200, height: 80),
            },
          ),
        ),
      ),
    );
  }
}

class _CodeView extends ConsumerWidget {
  const _CodeView({required this.state});

  final PairingWaiting state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(texts.pairTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            QrView(data: state.link.encode(), label: texts.pairQrLabel, size: 232),
            const SizedBox(width: 32),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, step) in [
                    texts.pairStep1,
                    texts.pairStep2,
                    texts.pairStep3,
                  ].indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 22, child: Text('${index + 1}.')),
                          Expanded(child: Text(step)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Text(
                    texts.pairManual,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    state.code.display,
                    style: theme.textTheme.titleLarge?.copyWith(letterSpacing: 1, fontSize: 21),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    texts.pairServer(state.link.server.toString()),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Countdown(until: state.expiresAt)),
            const SizedBox(width: 24),
            OutlinedButton(
              onPressed: () => unawaited(ref.read(runtimeProvider).pairing.cancel()),
              child: Text(texts.cancel),
            ),
          ],
        ),
      ],
    );
  }
}

class _ApprovalView extends ConsumerWidget {
  const _ApprovalView({required this.state});

  final PairingApproval state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pairing = ref.read(runtimeProvider).pairing;
    final isBlocked = ref.watch(sessionProvider.select((session) => session != null));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.phonelink_lock, size: 32, color: scheme.tertiary),
            const SizedBox(width: 16),
            Expanded(
              child: Text(texts.pairApproveTitle(state.name), style: theme.textTheme.titleLarge),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(texts.pairApproveBody),
        if (state.alreadyPaired) ...[
          const SizedBox(height: 8),
          Text(texts.pairAlreadyPaired, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(child: Text(texts.pairFingerprint)),
                Text(
                  state.fingerprint,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 17, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
        if (isBlocked) ...[
          const SizedBox(height: 16),
          SessionNotice(body: texts.pairApproveBlocked),
        ],
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(child: Countdown(until: state.expiresAt)),
            const SizedBox(width: 24),
            // Refusing has the focus: pressing Enter by accident must not let anybody in.
            OutlinedButton(
              autofocus: true,
              onPressed: () => unawaited(pairing.decline()),
              child: Text(texts.pairDecline),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: isBlocked ? null : () => unawaited(pairing.approve()),
              child: Text(texts.pairApprove),
            ),
          ],
        ),
      ],
    );
  }
}

class _DoneView extends ConsumerWidget {
  const _DoneView({required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    return _ResultView(
      icon: Icons.check_circle_outline,
      color: Theme.of(context).colorScheme.primary,
      title: texts.pairDone(name),
      body: texts.pairDoneBody,
      actions: [
        FilledButton(
          autofocus: true,
          onPressed: () => unawaited(ref.read(runtimeProvider).pairing.cancel()),
          child: Text(texts.done),
        ),
      ],
    );
  }
}

class _FailedView extends ConsumerWidget {
  const _FailedView({required this.failure});

  final PairingFailure failure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final pairing = ref.read(runtimeProvider).pairing;
    return _ResultView(
      icon: Icons.error_outline,
      color: Theme.of(context).colorScheme.tertiary,
      title: texts.pairFailedTitle,
      body: switch (failure) {
        PairingFailure.offline => texts.pairFailedOffline,
        PairingFailure.expired => texts.pairFailedExpired,
        PairingFailure.badProof => texts.pairFailedProof,
        PairingFailure.phoneLeft => texts.pairFailedLeft,
        PairingFailure.sessionRunning => texts.pairFailedSession,
      },
      actions: [
        OutlinedButton(onPressed: () => unawaited(pairing.cancel()), child: Text(texts.close)),
        if (failure == PairingFailure.sessionRunning)
          EndSessionButton(onEnded: pairing.start)
        else
          FilledButton(
            autofocus: true,
            onPressed: () => unawaited(pairing.start()),
            child: Text(texts.pairNewCode),
          ),
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.actions,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 48, color: color),
      const SizedBox(height: 16),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(body, textAlign: TextAlign.center),
      const SizedBox(height: 28),
      Wrap(spacing: 12, children: actions),
    ],
  );
}

/// Remaining time as a bar and a number.
class Countdown extends StatefulWidget {
  const Countdown({required this.until, super.key});

  final DateTime until;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer _timer;
  late Duration _total = _left;

  Duration get _left {
    final left = widget.until.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void didUpdateWidget(Countdown old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _total = _left;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _left;
    final scheme = Theme.of(context).colorScheme;
    final share = left.inMilliseconds / max(1, _total.inMilliseconds);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          L10n.of(context).pairExpiresIn((left.inMilliseconds / 1000).ceil()),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: share.clamp(0.0, 1.0),
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
            color: left.inSeconds < 20 ? scheme.tertiary : scheme.primary,
            backgroundColor: scheme.surfaceContainerHigh,
          ),
        ),
      ],
    );
  }
}
