import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/tables.dart';
import '../../widgets/common.dart';

/// The running transfer, on every screen where files matter. Hidden when there is none.
class TransferStrip extends ConsumerWidget {
  const TransferStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final active = ref.watch(activeTransfersProvider);
    final first = active.firstOrNull;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      alignment: Alignment.topCenter,
      child: first == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TapCard(
                radius: Corners.tile,
                padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
                onTap: () => context.push('/transfers'),
                child: Row(
                  children: [
                    Icon(
                      first.direction == TransferDirection.send
                          ? Icons.upload_outlined
                          : Icons.download_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            active.length == 1
                                ? first.name
                                : l10n.transferNotificationMore(first.name, active.length - 1),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: first.isRunning ? first.progress : null,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            first.isRunning
                                ? formatProgress(l10n, first.bytes, first.size)
                                : l10n.transferConnecting,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.cancelTransfer,
                      onPressed: () => ref.read(transferManagerProvider).cancel(first.id),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
