import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/macro.dart';
import '../../widgets/common.dart';
import 'macro_runner.dart';
import 'macro_visuals.dart';

/// Runs [macro] and tells the user if it didn't work.
Future<void> runMacro(BuildContext context, WidgetRef ref, Macro macro) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final problem = await ref.read(macroRunsProvider.notifier).run(macro, l10n);
  if (problem == null) return;
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text('${macro.name}: $problem')));
}

/// Button for one macro. It turns into a spinner and then into a tick, so the answer is
/// where the finger is.
class MacroTile extends ConsumerWidget {
  const MacroTile({required this.macro, this.onLongPress, super.key});

  static const double height = 112;

  final Macro macro;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phase = ref.watch(macroRunsProvider.select((runs) => runs[macro.id]));
    final accent = colorOf(macro.color, theme.brightness);
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(Corners.tile),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => runMacro(context, ref, macro),
        onLongPress: onLongPress,
        child: Semantics(
          button: true,
          label: context.l10n.runMacro(macro.name),
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: switch (phase) {
                    MacroRunPhase.running => SizedBox.square(
                      key: const ValueKey('running'),
                      dimension: 38,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: CircularProgressIndicator(strokeWidth: 3, color: accent),
                      ),
                    ),
                    MacroRunPhase.done => _badge(Icons.check, accent, 'done', theme),
                    MacroRunPhase.failed => _badge(
                      Icons.priority_high,
                      scheme.tertiary,
                      'failed',
                      theme,
                    ),
                    null => _badge(iconOf(macro.icon), accent, 'idle', theme),
                  },
                ),
                Text(
                  macro.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(height: 1.15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(IconData icon, Color color, String key, ThemeData theme) => IconBadge(
    icon,
    key: ValueKey(key),
    size: 38,
    background: color,
    color: theme.colorScheme.surface,
  );
}

/// Grid whose columns depend on the width and on the text size.
class MacroGrid extends ConsumerWidget {
  const MacroGrid({required this.hostId, this.limit, this.onEdit, super.key});

  final String hostId;
  final int? limit;
  final void Function(Macro macro)? onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final macros = ref.watch(macrosProvider(hostId)).value ?? const <Macro>[];
    final shown = limit == null ? macros : macros.take(limit!).toList();
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 130 * scale,
        mainAxisExtent: MacroTile.height + (scale - 1) * 48,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: shown.length,
      itemBuilder: (_, index) => MacroTile(
        key: ValueKey(shown[index].id),
        macro: shown[index],
        onLongPress: onEdit == null ? null : () => onEdit!(shown[index]),
      ),
    );
  }
}
