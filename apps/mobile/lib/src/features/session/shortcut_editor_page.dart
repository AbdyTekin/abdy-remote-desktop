import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/shortcut_layout.dart';
import '../../widgets/common.dart';
import '../macros/key_picker.dart';
import '../macros/macro_visuals.dart';
import '../macros/restored_page.dart';

/// Add, remove and reorder the shortcuts of a PC (FR-23). Every change is stored at once.
class ShortcutEditorPage extends ConsumerWidget {
  const ShortcutEditorPage({required this.hostId, super.key});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final layout = ref.watch(shortcutLayoutProvider(hostId)).value ?? ShortcutLayout.standard;
    final shortcuts = layout.shortcuts;
    void save(List<Shortcut> next) =>
        ref.read(syncedRepositoryProvider).saveLayout(hostId, ShortcutLayout(next));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editShortcuts),
        actions: [
          TextButton(
            onPressed: () => save(ShortcutLayout.standard.shortcuts),
            child: Text(l10n.resetToDefault),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: shortcuts.length >= ShortcutLayout.maxShortcuts
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final keys = await pickKeys(context, allowModifierAlone: true);
                if (keys == null || !context.mounted) return;
                final shortcut = Shortcut(keys);
                if (shortcuts.contains(shortcut)) {
                  showMessage(context, l10n.shortcutExists);
                } else {
                  save([...shortcuts, shortcut]);
                }
              },
              icon: const Icon(Icons.add),
              label: Text(l10n.addShortcut),
            ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ReadableWidth(
          child: ReorderableListView.builder(
            padding: pagePadding(context, left: 16, top: 4, right: 16, bottom: 96),
            buildDefaultDragHandles: false,
            proxyDecorator: liftedRow,
            header: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RestoredNotice(hostId: hostId),
                  Text(l10n.editShortcutsHelp),
                ],
              ),
            ),
            itemCount: shortcuts.length,
            onReorderItem: (from, to) {
              final next = [...shortcuts];
              next.insert(to, next.removeAt(from));
              save(next);
            },
            itemBuilder: (context, index) => _Row(
              key: ValueKey(comboLabel(shortcuts[index].keys)),
              shortcut: shortcuts[index],
              index: index,
              onRemove: () => save([...shortcuts]..removeAt(index)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.shortcut, required this.index, required this.onRemove, super.key});

  final Shortcut shortcut;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 72, minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(Corners.key),
            ),
            child: Text(
              comboLabel(shortcut.keys),
              semanticsLabel: keySemantics(l10n, shortcut.keys),
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              shortcutMeaning(l10n, shortcut) ?? '',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.removeShortcut(comboLabel(shortcut.keys)),
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 20),
          ),
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: l10n.reorder,
              child: const SizedBox.square(dimension: 48, child: Icon(Icons.drag_handle)),
            ),
          ),
        ],
      ),
    );
  }
}

/// What a well-known combination does in Windows.
String? shortcutMeaning(L10n l10n, Shortcut shortcut) {
  if (shortcut.isModifier) return l10n.stickyKey;
  return switch (comboLabel(shortcut.keys)) {
    'Ctrl+C' => l10n.meaningCopy,
    'Ctrl+V' => l10n.meaningPaste,
    'Ctrl+X' => l10n.meaningCut,
    'Ctrl+Z' => l10n.meaningUndo,
    'Ctrl+S' => l10n.meaningSave,
    'Alt+Tab' => l10n.meaningSwitchWindow,
    'Win+D' => l10n.meaningShowDesktop,
    'Ctrl+Shift+Esc' => l10n.meaningTaskManager,
    'F5' => l10n.meaningRefresh,
    _ => null,
  };
}
