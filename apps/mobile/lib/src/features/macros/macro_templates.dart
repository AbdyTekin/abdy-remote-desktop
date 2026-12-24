import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/macro.dart';
import '../../widgets/common.dart';
import 'macro_visuals.dart';

/// Macros most people want first, as a starting point.
List<Macro> macroTemplates(L10n l10n, String hostId) => [
  Macro(
    id: newId(),
    hostId: hostId,
    name: l10n.templateNextSlide,
    icon: MacroIcon.next,
    steps: const [
      MacroKeys([RemoteKey.pageDown]),
    ],
  ),
  Macro(
    id: newId(),
    hostId: hostId,
    name: l10n.templatePreviousSlide,
    icon: MacroIcon.previous,
    steps: const [
      MacroKeys([RemoteKey.pageUp]),
    ],
  ),
  Macro(
    id: newId(),
    hostId: hostId,
    name: l10n.templateShowDesktop,
    icon: MacroIcon.desktop,
    color: MacroColor.blue,
    steps: const [
      MacroKeys([RemoteKey.win, RemoteKey.d]),
    ],
  ),
  Macro(
    id: newId(),
    hostId: hostId,
    name: l10n.templateScreenshot,
    icon: MacroIcon.screenshot,
    color: MacroColor.violet,
    steps: const [
      MacroKeys([RemoteKey.win, RemoteKey.printScreen]),
    ],
  ),
  Macro(
    id: newId(),
    hostId: hostId,
    name: l10n.templateTaskView,
    icon: MacroIcon.star,
    color: MacroColor.green,
    steps: const [
      MacroKeys([RemoteKey.win, RemoteKey.tab]),
    ],
  ),
  Macro(
    id: newId(),
    hostId: hostId,
    name: l10n.templateMute,
    icon: MacroIcon.volume,
    color: MacroColor.orange,
    steps: const [MacroMedia(MediaAction.toggleMute)],
  ),
];

/// Offer shown while a PC has no macros. Adding them is a choice, because macros restored
/// from the server may still be on their way.
class MacroTemplates extends ConsumerWidget {
  const MacroTemplates({required this.hostId, super.key});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final templates = macroTemplates(l10n, hostId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.macrosEmptyTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.macrosEmptyText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final macro in templates)
                  IconBadge(
                    iconOf(macro.icon),
                    size: 36,
                    background: colorOf(macro.color, theme.brightness),
                    color: theme.colorScheme.surface,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final records = ref.read(syncedRepositoryProvider);
                for (final (index, macro) in templates.indexed) {
                  await records.saveMacro(macro.copyWith(position: index));
                }
              },
              child: Text(l10n.addTemplates),
            ),
          ],
        ),
      ),
    );
  }
}
