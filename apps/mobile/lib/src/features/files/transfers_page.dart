import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/database.dart';
import '../../data/tables.dart';
import '../../session/session_status.dart';
import '../../widgets/common.dart';
import '../session/problem_texts.dart';

/// Running and finished transfers (FR-51, FR-52).
class TransfersPage extends ConsumerWidget {
  const TransfersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final transfers = ref.watch(transferHistoryProvider).value;
    final hasFinished = transfers?.any((t) => t.finishedAt != null) ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.transfers),
        actions: [
          if (hasFinished)
            IconButton(
              tooltip: l10n.clearList,
              onPressed: () => ref.read(historyRepositoryProvider).clearTransfers(),
              icon: const Icon(Icons.clear_all),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: transfers == null
            ? const SizedBox.shrink()
            : transfers.isEmpty
            ? MessageView(
                icon: Icons.swap_vert,
                title: l10n.transfersEmptyTitle,
                text: l10n.transfersEmptyText,
              )
            : ReadableWidth(
                width: 760,
                child: ListView.builder(
                  padding: pagePadding(context, left: 8, top: 4, right: 8, bottom: 24),
                  itemCount: transfers.length,
                  itemBuilder: (_, index) => _TransferRow(row: transfers[index]),
                ),
              ),
      ),
    );
  }
}

class _TransferRow extends ConsumerWidget {
  const _TransferRow({required this.row});

  final TransferRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final active = ref.watch(
      activeTransfersProvider.select((list) => list.where((t) => t.id == row.id).firstOrNull),
    );
    final uri = row.savedUri;
    final isFailed = row.state == TransferState.failed;
    final status = switch (row.state) {
      TransferState.queued => l10n.transferWaiting,
      TransferState.running when active != null => formatProgress(l10n, active.bytes, active.size),
      TransferState.running => l10n.transferConnecting,
      TransferState.done => [
        formatBytes(l10n, row.size),
        formatDateTime(l10n, DateTime.fromMillisecondsSinceEpoch(row.createdAt)),
      ].join(' · '),
      TransferState.failed => transferProblemText(l10n, row.code ?? ''),
      TransferState.cancelled => l10n.transferCancelled,
    };
    return ListTile(
      leading: IconBadge(
        switch (row.state) {
          TransferState.failed => Icons.priority_high,
          TransferState.cancelled => Icons.close,
          _ when row.direction == TransferDirection.send => Icons.north,
          _ => Icons.south,
        },
        size: 40,
        color: isFailed ? theme.colorScheme.onTertiary : null,
        background: isFailed ? theme.colorScheme.tertiary : null,
      ),
      title: Text(row.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(status),
          if (active != null && active.isRunning)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                value: active.progress,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
      onTap: uri == null
          ? null
          : () async {
              final opened = await ref.read(deviceFilesProvider).open(uri);
              if (!opened && context.mounted) showMessage(context, l10n.noAppForFile);
            },
      trailing: active != null
          ? IconButton(
              tooltip: l10n.cancelTransfer,
              onPressed: () => ref.read(transferManagerProvider).cancel(row.id),
              icon: const Icon(Icons.close),
            )
          : uri != null
          ? IconButton(
              tooltip: l10n.share,
              onPressed: () => ref.read(deviceFilesProvider).share(uri),
              icon: const Icon(Icons.share_outlined),
            )
          : null,
    );
  }
}

/// What a failed transfer means. Codes of the session are explained the same way as when
/// connecting.
String transferProblemText(L10n l10n, String code) {
  final session = SessionProblem.values.where((problem) => problem.name == code).firstOrNull;
  if (session != null) return describeProblem(l10n, session).title;
  return switch (code) {
    'hash_mismatch' => l10n.transferHashMismatch,
    'no_space' => l10n.transferNoSpace,
    'too_large' => l10n.transferTooLarge,
    'size_unknown' => l10n.transferSizeUnknown,
    'bad_name' => l10n.transferBadName,
    'connection_lost' || 'timeout' => l10n.problemLostTitle,
    'declined' => l10n.transferDeclined,
    'denied' || 'io' || 'read_failed' => l10n.transferUnreadable,
    'changed' => l10n.transferChanged,
    'interrupted' => l10n.transferInterrupted,
    'not_found' => l10n.transferNotFound,
    'forbidden' => l10n.transferForbidden,
    'busy' => l10n.transferBusy,
    _ => l10n.transferFailedCode(code),
  };
}
