import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/macro.dart';
import '../../data/restored_record.dart';
import '../../widgets/common.dart';
import 'macro_visuals.dart';
import 'step_dialogs.dart';
import 'step_texts.dart';

/// Asks what a new macro should do. The two most common wishes are one form each; everything
/// else is built step by step.
Future<void> startNewMacro(BuildContext context, String hostId) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) => _KindSheet(hostId: hostId, page: context),
);

class _KindSheet extends ConsumerWidget {
  const _KindSheet({required this.hostId, required this.page});

  final String hostId;

  /// Context of the page below, which is still there when this sheet has closed.
  final BuildContext page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final apps = ref.watch(hostProvider(hostId))?.apps ?? const <AllowedApp>[];
    final claude = apps.where((app) => app.kind == AppKind.claude).firstOrNull;
    final browsers = [
      for (final app in apps)
        if (app.kind == AppKind.browser) app,
    ];

    Future<void> add(Future<Macro?> Function() ask) async {
      final records = ref.read(syncedRepositoryProvider);
      final others = ref.read(macrosProvider(hostId)).value ?? const <Macro>[];
      Navigator.pop(context);
      final macro = await ask();
      if (macro == null) return;
      try {
        await records.saveMacro(macro);
        // In front, because only the first ones are one tap away on the home screen.
        await records.reorderMacros([macro, ...others]);
      } on RecordTooLargeException {
        if (page.mounted) showMessage(page, l10n.macroTooLong);
      }
    }

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        ListTile(
          leading: Icon(iconOf(MacroIcon.code)),
          title: Text(l10n.stepClaude),
          subtitle: Text(claude == null ? l10n.noClaude : l10n.claudeMacroHelp),
          enabled: claude != null,
          onTap: () => add(() async {
            final step = await showDialog<MacroClaudeChat>(
              context: page,
              builder: (_) => ClaudeStepDialog(initial: MacroClaudeChat(appId: claude!.id)),
            );
            if (step == null) return null;
            return Macro(
              id: newId(),
              hostId: hostId,
              name: _short(step.prompt.isEmpty ? claude!.name : 'Claude: ${step.prompt}'),
              icon: MacroIcon.code,
              color: MacroColor.orange,
              steps: [step],
            );
          }),
        ),
        ListTile(
          leading: Icon(iconOf(MacroIcon.web)),
          title: Text(l10n.stepLink),
          subtitle: Text(browsers.isEmpty ? l10n.noBrowser : l10n.siteMacroHelp),
          enabled: browsers.isNotEmpty,
          onTap: () => add(() async {
            final site = await showDialog<SiteChoice>(
              context: page,
              builder: (_) => SiteStepDialog(browsers: browsers, asksForKeys: true),
            );
            if (site == null) return null;
            return Macro(
              id: newId(),
              hostId: hostId,
              name: _short(siteName(site.step.url)),
              icon: MacroIcon.web,
              color: MacroColor.blue,
              steps: siteSteps(site),
            );
          }),
        ),
        ListTile(
          leading: Icon(iconOf(MacroIcon.bolt)),
          title: Text(l10n.emptyMacro),
          subtitle: Text(l10n.emptyMacroHelp),
          onTap: () {
            Navigator.pop(context);
            page.push('/macros/$hostId/new');
          },
        ),
      ],
    );
  }

  static String _short(String name) {
    final line = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    return line.characters.length <= Macro.maxNameLength
        ? line
        : '${line.characters.take(Macro.maxNameLength - 1)}…';
  }
}

/// The keys only mean something to a browser that is already in front.
List<MacroStep> siteSteps(SiteChoice site) => [
  if (site.keys.isNotEmpty) ...[
    MacroOpenApp(site.step.appId),
    MacroKeys(site.keys),
    // Zen slides to the other Space first.
    const MacroDelay(500),
  ],
  site.step,
];
