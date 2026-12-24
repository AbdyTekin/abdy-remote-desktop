import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/database.dart';
import '../../data/host_repository.dart';
import '../../platform/device_files.dart';
import '../../services/transfer_manager.dart';
import '../../widgets/common.dart';
import '../../widgets/laptop_art.dart';
import 'transfers_page.dart';

/// Lets the user choose files and queues them for [hostId] (FR-51).
Future<void> pickAndSend(BuildContext context, WidgetRef ref, String hostId) async {
  final l10n = context.l10n;
  final List<PickedFile> files;
  try {
    files = await ref.read(deviceFilesProvider).pick();
  } on DeviceFileException {
    if (context.mounted) showMessage(context, l10n.pickerFailed);
    return;
  }
  if (files.isEmpty) return;
  if (context.mounted) await queueFiles(context, ref, hostId, files);
}

Future<void> queueFiles(
  BuildContext context,
  WidgetRef ref,
  String hostId,
  List<PickedFile> files,
) async {
  final l10n = context.l10n;
  final problems = {for (final file in files) ?TransferManager.sizeProblem(file.size)};
  final accepted = [
    for (final file in files)
      if (TransferManager.sizeProblem(file.size) == null) file,
  ];
  if (problems.isNotEmpty) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.filesRefusedTitle(files.length - accepted.length)),
        content: Text([for (final code in problems) transferProblemText(l10n, code)].join('\n\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.understood)),
        ],
      ),
    );
    if (!context.mounted || accepted.isEmpty) return;
  }
  final router = GoRouter.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final name = ref.read(hostProvider(hostId))?.displayName ?? '';
  await ref.read(transferManagerProvider).send(hostId, accepted);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.filesQueued(accepted.length, name)),
        persist: false,
        action: SnackBarAction(label: l10n.show, onPressed: () => router.push('/transfers')),
      ),
    );
}

/// Files that came from the share sheet: shows what will be sent and to which PC. Nothing
/// leaves the phone without a tap here.
class ShareSheet extends ConsumerWidget {
  const ShareSheet({required this.files, super.key});

  final List<PickedFile> files;

  static Future<void> show(BuildContext context, List<PickedFile> files) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ShareSheet(files: files),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hosts = (ref.watch(hostsProvider).value ?? const <HostRow>[])
        .where((host) => !host.revoked)
        .toList();
    final directory = ref.watch(directoryStateProvider);
    final size = files.fold(0, (sum, file) => sum + file.size);
    return ReadableWidth(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              hosts.length == 1 ? l10n.shareTitleOne(hosts.first.displayName) : l10n.shareTitle,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text(
              files.length == 1
                  ? '${files.first.name} · ${formatBytes(l10n, size)}'
                  : l10n.shareSummary(files.length, formatBytes(l10n, size)),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            if (hosts.isEmpty)
              Text(l10n.shareNoComputer)
            else
              for (final host in hosts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TapCard(
                    radius: 18,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    onTap: () async {
                      Navigator.pop(context);
                      await queueFiles(context, ref, host.id, files);
                    },
                    child: Row(
                      children: [
                        StatusDot(isOnline: directory.isHostOnline(host)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(host.displayName, style: theme.textTheme.titleMedium)),
                        const Icon(Icons.send),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
