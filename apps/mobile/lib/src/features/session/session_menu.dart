import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/app_settings.dart';
import '../clipboard/clipboard_actions.dart';
import 'session_desk.dart';

String qualityName(L10n l10n, QualityMode mode) => switch (mode) {
  QualityMode.smooth => l10n.qualitySmooth,
  QualityMode.balanced => l10n.qualityBalanced,
  QualityMode.sharp => l10n.qualitySharp,
};

String qualityHelp(L10n l10n, QualityMode mode) => switch (mode) {
  QualityMode.smooth => l10n.qualitySmoothHelp,
  QualityMode.balanced => l10n.qualityBalancedHelp,
  QualityMode.sharp => l10n.qualitySharpHelp,
};

/// Everything that is needed now and then: quality, monitor, sound, clipboard, layout.
class SessionMenu extends ConsumerWidget {
  const SessionMenu({required this.desk, super.key});

  final SessionDesk desk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    void change(AppSettings Function(AppSettings s) edit) =>
        ref.read(settingsProvider.notifier).change(edit);
    return ValueListenableBuilder(
      valueListenable: desk.session.hostInfo,
      builder: (context, info, _) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
        children: [
          _Heading(l10n.quality),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SegmentedButton<QualityMode>(
              showSelectedIcon: false,
              segments: [
                for (final mode in QualityMode.values)
                  ButtonSegment(value: mode, label: Text(qualityName(l10n, mode))),
              ],
              selected: {settings.quality},
              onSelectionChanged: (selection) {
                desk.session.send(SetQuality(selection.first));
                change((s) => s.copyWith(quality: selection.first));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              qualityHelp(l10n, settings.quality),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          if (info != null && info.monitors.length > 1) ...[
            _Heading(l10n.monitor),
            RadioGroup<String>(
              groupValue: info.activeMonitorId,
              onChanged: (id) {
                if (id != null) desk.session.send(SelectMonitor(id));
              },
              child: Column(
                children: [
                  for (final monitor in info.monitors)
                    RadioListTile<String>(
                      value: monitor.id,
                      title: Text(monitor.name),
                      subtitle: Text(
                        '${monitor.width}×${monitor.height}'
                        '${monitor.primary ? ' · ${l10n.primaryMonitor}' : ''}',
                      ),
                    ),
                ],
              ),
            ),
          ],
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: Text(l10n.pcSound),
            subtitle: info?.audioAvailable ?? false ? null : Text(l10n.pcSoundUnavailable),
            value: info?.audioEnabled ?? false,
            onChanged: info?.audioAvailable ?? false
                ? (value) {
                    desk.session.send(SetAudio(enabled: value));
                    change((s) => s.copyWith(sound: value));
                  }
                : null,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.query_stats),
            title: Text(l10n.statistics),
            value: settings.showStatistics,
            onChanged: (value) => change((s) => s.copyWith(showStatistics: value)),
          ),
          if (settings.usesOwnKeyboard)
            ListTile(
              leading: const Icon(Icons.opacity),
              title: Text(l10n.keyboardOpacity),
              subtitle: Slider(
                label: l10n.keyboardOpacity,
                min: AppSettings.minKeyboardOpacity,
                max: AppSettings.maxKeyboardOpacity,
                value: settings.keyboardOpacity,
                onChanged: (value) => change((s) => s.copyWith(keyboardOpacity: value)),
              ),
            ),
          SwitchListTile(
            secondary: const Icon(Icons.keyboard_alt_outlined),
            title: Text(l10n.androidKeyboard),
            subtitle: Text(l10n.androidKeyboardHelp),
            value: settings.androidKeyboard,
            onChanged: (value) => change((s) => s.copyWith(androidKeyboard: value)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.short_text),
            title: Text(l10n.textBoxMode),
            subtitle: Text(l10n.textBoxModeHelp),
            value: settings.textBoxTyping,
            onChanged: (value) => change((s) => s.copyWith(textBoxTyping: value)),
          ),
          const Divider(indent: 16, endIndent: 16, height: 17),
          ListTile(
            leading: const Icon(Icons.content_paste_go),
            title: Text(l10n.clipboardSend),
            onTap: () => sendPhoneClipboard(context, ref, desk.session),
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz),
            title: Text(l10n.swapSides),
            onTap: () {
              change(
                (s) => s.copyWith(
                  toolSide: s.toolSide == ToolSide.left ? ToolSide.right : ToolSide.left,
                ),
              );
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.gesture),
            title: Text(l10n.gestureGuide),
            onTap: () {
              Navigator.pop(context);
              context.push('/settings/gestures');
            },
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}
