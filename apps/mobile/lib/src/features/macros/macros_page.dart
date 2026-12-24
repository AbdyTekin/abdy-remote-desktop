import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/macro.dart';
import '../../widgets/common.dart';
import 'macro_templates.dart';
import 'macro_visuals.dart';
import 'quick_macro.dart';
import 'restored_page.dart';
import 'step_texts.dart';

/// All macros of a PC: order, edit, delete (FR-42).
class MacrosPage extends ConsumerWidget {
  const MacrosPage({required this.hostId, super.key});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final macros = ref.watch(macrosProvider(hostId)).value ?? const <Macro>[];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.macros)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => startNewMacro(context, hostId),
        icon: const Icon(Icons.add),
        label: Text(l10n.newMacro),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: macros.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ReadableWidth(child: RestoredNotice(hostId: hostId)),
                  ReadableWidth(child: MacroTemplates(hostId: hostId)),
                ],
              )
            : ReadableWidth(
                child: ReorderableListView.builder(
                  padding: pagePadding(context, left: 12, top: 4, right: 12, bottom: 96),
                  buildDefaultDragHandles: false,
                  proxyDecorator: liftedRow,
                  header: RestoredNotice(hostId: hostId),
                  itemCount: macros.length,
                  onReorderItem: (from, to) {
                    final next = [...macros];
                    next.insert(to, next.removeAt(from));
                    ref.read(syncedRepositoryProvider).reorderMacros(next);
                  },
                  itemBuilder: (context, index) => _MacroRow(
                    key: ValueKey(macros[index].id),
                    macro: macros[index],
                    index: index,
                  ),
                ),
              ),
      ),
    );
  }
}

class _MacroRow extends ConsumerWidget {
  const _MacroRow({required this.macro, required this.index, super.key});

  final Macro macro;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final apps = ref.watch(hostProvider(macro.hostId))?.apps ?? const [];
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(12, 0, 0, 0),
      leading: IconBadge(
        iconOf(macro.icon),
        size: 42,
        background: colorOf(macro.color, theme.brightness),
        color: theme.colorScheme.surface,
      ),
      title: Text(macro.name),
      subtitle: Text(
        macro.steps.map((step) => stepSummary(l10n, step, apps)).join(' → '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => context.push('/macros/${macro.hostId}/${macro.id}'),
      trailing: ReorderableDragStartListener(
        index: index,
        child: Semantics(
          label: l10n.reorder,
          child: const SizedBox.square(dimension: 48, child: Icon(Icons.drag_handle)),
        ),
      ),
    );
  }
}
