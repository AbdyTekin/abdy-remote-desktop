import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/restored_record.dart';
import '../../widgets/common.dart';
import 'macro_visuals.dart';
import 'step_texts.dart';

/// Says that something from the backup waits for a decision. Hidden when nothing does.
class RestoredNotice extends ConsumerWidget {
  const RestoredNotice({required this.hostId, super.key});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final count = ref.watch(restoredProvider(hostId)).value?.length ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: NoticeBar(
        icon: Icons.settings_backup_restore,
        title: l10n.restoredNotice(count),
        text: l10n.restoredNoticeText,
        action: TextButton(
          onPressed: () => context.push('/restored/$hostId'),
          child: Text(l10n.review),
        ),
      ),
    );
  }
}

/// Shows every record from the backup with all of its steps and lets the user decide.
///
/// The server could have changed them, so nothing here has any effect yet. The button that
/// accepts everything comes after the last record: whoever reaches it has had each step on
/// the screen.
class RestoredPage extends ConsumerWidget {
  const RestoredPage({required this.hostId, super.key});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final records = ref.watch(restoredProvider(hostId)).value;
    final repository = ref.read(syncedRepositoryProvider);
    // "All" only adds: agreeing to new macros shouldn't remove or change one in use.
    final additions = [
      for (final record in records ?? const <RestoredRecord>[])
        if (!record.isDeletion && !record.replacesLocal) record,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.restoredTitle)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: records == null
            ? const SizedBox.shrink()
            : records.isEmpty
            ? MessageView(
                icon: Icons.check,
                title: l10n.restoredEmptyTitle,
                text: l10n.restoredEmptyText,
                actions: [FilledButton(onPressed: () => context.pop(), child: Text(l10n.done))],
              )
            : ListView(
                padding: pagePadding(context),
                children: [
                  ReadableWidth(child: Text(l10n.restoredIntro)),
                  const SizedBox(height: 16),
                  for (final record in records)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ReadableWidth(
                        child: _RecordCard(
                          key: ValueKey('${record.kind.name} ${record.id}'),
                          record: record,
                          onApprove: () => repository.approve([record]),
                          onDecline: () => repository.decline(record),
                        ),
                      ),
                    ),
                  if (additions.length > 1)
                    ReadableWidth(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => repository.approve(additions),
                            child: Text(l10n.approveAll(additions.length)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _RecordCard extends ConsumerWidget {
  const _RecordCard({
    required this.record,
    required this.onApprove,
    required this.onDecline,
    super.key,
  });

  final RestoredRecord record;
  final VoidCallback onApprove;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final soft = theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final apps = ref.watch(hostProvider(record.hostId))?.apps ?? const [];
    final macro = record.macro;
    final layout = record.layout;
    final local = ref
        .watch(macrosProvider(record.hostId))
        .value
        ?.where((macro) => macro.id == record.id)
        .firstOrNull;
    final title = macro != null
        ? visibleText(macro.name)
        : local != null
        ? visibleText(local.name)
        : l10n.editShortcuts;
    final note = record.isDeletion
        ? l10n.restoredDeletion
        : record.replacesLocal
        ? l10n.restoredReplaces
        : null;
    final (approve, decline) = record.isDeletion
        ? (l10n.delete, l10n.keep)
        : record.replacesLocal
        ? (l10n.replace, l10n.keepMine)
        : (layout != null ? l10n.useIt : l10n.add, l10n.remove);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(
                  macro != null ? iconOf(macro.icon) : Icons.keyboard_outlined,
                  size: 40,
                  background: macro == null ? null : colorOf(macro.color, theme.brightness),
                  color: macro == null ? null : scheme.surface,
                ),
                const SizedBox(width: 14),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
            if (note != null) ...[const SizedBox(height: 10), Text(note, style: soft)],
            if (macro != null) ...[
              const SizedBox(height: 10),
              // Never shortened: a step that isn't shown can't be agreed to.
              for (final (index, step) in macro.steps.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 28, child: Text('${index + 1}.', style: soft)),
                      Expanded(
                        child: Text(
                          '${stepKind(l10n, step)}: ${stepSummary(l10n, step, apps)}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (layout != null) ...[
              const SizedBox(height: 10),
              Text(layout.shortcuts.map((shortcut) => comboLabel(shortcut.keys)).join('   ')),
            ],
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton(onPressed: onDecline, child: Text(decline)),
                FilledButton.tonal(onPressed: onApprove, child: Text(approve)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
