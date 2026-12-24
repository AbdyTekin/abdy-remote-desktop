import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../services/pairing_service.dart';
import '../../widgets/common.dart';
import '../../widgets/laptop_art.dart';

/// Title and advice for each way pairing can fail.
(String, String) pairingProblemText(L10n l10n, PairingProblem problem) => switch (problem) {
  PairingProblem.badLink => (l10n.pairBadLinkTitle, l10n.pairBadLinkText),
  PairingProblem.badCode => (l10n.pairBadCodeTitle, l10n.pairBadCodeText),
  PairingProblem.badServer => (l10n.pairBadServerTitle, l10n.pairBadServerText),
  PairingProblem.insecureServer => (l10n.pairInsecureTitle, l10n.pairInsecureText),
  PairingProblem.unreachable => (l10n.serverUnreachableTitle, l10n.serverUnreachableText),
  PairingProblem.clockSkew => (l10n.problemClockTitle, l10n.problemClockText),
  PairingProblem.notFound => (l10n.pairNotFoundTitle, l10n.pairNotFoundText),
  PairingProblem.expired => (l10n.pairExpiredTitle, l10n.pairExpiredText),
  PairingProblem.declined => (l10n.pairDeclinedTitle, l10n.pairDeclinedText),
  PairingProblem.notTrusted => (l10n.pairNotTrustedTitle, l10n.pairNotTrustedText),
  PairingProblem.rateLimited => (l10n.pairRateTitle, l10n.pairRateText),
  PairingProblem.serverError => (l10n.pairServerErrorTitle, l10n.pairServerErrorText),
};

/// Shown while the PC's owner decides.
class PairingWaitView extends ConsumerWidget {
  const PairingWaitView({required this.step, required this.onCancel, super.key});

  final PairingStep step;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final fingerprint = deviceFingerprint(ref.watch(identityProvider).deviceId);
    final isWaiting = step == PairingStep.waitingForApproval;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LaptopArt(isOn: isWaiting, width: 180),
            const SizedBox(height: 32),
            Semantics(
              liveRegion: true,
              child: Text(
                isWaiting ? l10n.pairApproveTitle : l10n.pairConnectingTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Text(
                isWaiting ? l10n.pairApproveText : l10n.pairConnectingText,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (isWaiting) ...[
              const SizedBox(height: 20),
              Text(l10n.pairFingerprintHint, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text(
                fingerprint,
                // Read letter by letter, the way one compares it.
                semanticsLabel: fingerprint.split('').join(' '),
                style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 1.5),
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(minHeight: 6, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(height: 28),
            TextButton(
              onPressed: onCancel,
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class PairingDoneView extends StatelessWidget {
  const PairingDoneView({
    required this.host,
    required this.onConnect,
    required this.onClose,
    super.key,
  });

  final PairedHost host;
  final VoidCallback onConnect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => MessageView(
    icon: Icons.check,
    title: context.l10n.pairDoneTitle(host.name),
    text: context.l10n.pairDoneText,
    actions: [
      FilledButton(onPressed: onConnect, child: Text(context.l10n.connect)),
      OutlinedButton(onPressed: onClose, child: Text(context.l10n.goToList)),
    ],
  );
}
