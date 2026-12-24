import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:ard_ui/ard_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../app/providers.dart';
import '../../app/version.dart';
import '../../core/host_config.dart';
import '../../pairing/pairing_controller.dart';
import '../widgets/edit_row.dart';
import '../widgets/page_frame.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final config = ref.watch(configProvider);
    final controller = ref.watch(runtimeProvider).config;
    return PageFrame(
      title: texts.navSettings,
      subtitle: texts.settingsBody,
      children: [
        Section(
          title: texts.settingsConnection,
          children: [
            EditRow(
              label: texts.serverLabel,
              helper: texts.serverHelp,
              hint: texts.serverHint,
              value: config.server?.toString() ?? '',
              validate: (text) => _checkServer(texts, text),
              onSaved: (text) =>
                  unawaited(controller.update((c) => c.copyWith(server: parseServerUrl(text)))),
            ),
            EditRow(
              label: texts.nameLabel,
              helper: texts.nameHelp,
              value: config.deviceName,
              validate: (text) => text.isEmpty || text.length > 64 ? texts.nameInvalid : null,
              onSaved: (text) => unawaited(controller.update((c) => c.copyWith(deviceName: text))),
            ),
          ],
        ),
        Section(
          title: texts.settingsBehavior,
          children: [
            SwitchRow(
              icon: Icons.bolt,
              title: texts.keepAwakeTitle,
              subtitle: texts.keepAwakeBody,
              value: config.keepAwake,
              onChanged: (value) =>
                  unawaited(controller.update((c) => c.copyWith(keepAwake: value))),
            ),
            const _AutostartRow(),
          ],
        ),
        Section(
          title: texts.settingsAppearance,
          children: [
            _ChoiceRow<LanguageChoice>(
              icon: Icons.translate,
              label: texts.languageLabel,
              value: config.language,
              options: {
                LanguageChoice.system: texts.languageSystem,
                LanguageChoice.tr: 'Türkçe',
                LanguageChoice.en: 'English',
              },
              onChanged: (value) =>
                  unawaited(controller.update((c) => c.copyWith(language: value))),
            ),
            _ChoiceRow<AppearanceChoice>(
              icon: Icons.contrast,
              label: texts.appearanceLabel,
              value: config.appearance,
              options: {
                AppearanceChoice.system: texts.appearanceSystem,
                AppearanceChoice.light: texts.appearanceLight,
                AppearanceChoice.dark: texts.appearanceDark,
              },
              onChanged: (value) =>
                  unawaited(controller.update((c) => c.copyWith(appearance: value))),
            ),
          ],
        ),
        const _About(),
      ],
    );
  }

  static String? _checkServer(L10n texts, String text) {
    try {
      return isServerUrlAllowed(parseServerUrl(text)) ? null : texts.serverInsecure;
    } on ProtocolException {
      return texts.serverInvalid;
    }
  }
}

/// The registry entry is the setting, so it is read again whenever the page opens.
class _AutostartRow extends ConsumerStatefulWidget {
  const _AutostartRow();

  @override
  ConsumerState<_AutostartRow> createState() => _AutostartRowState();
}

class _AutostartRowState extends ConsumerState<_AutostartRow> {
  late bool _enabled = ref.read(runtimeProvider).autostart.isEnabled;

  @override
  Widget build(BuildContext context) {
    final texts = L10n.of(context);
    return SwitchRow(
      icon: Icons.power_settings_new,
      title: texts.autostartTitle,
      subtitle: texts.autostartBody,
      value: _enabled,
      onChanged: (value) {
        final autostart = ref.read(runtimeProvider).autostart;
        if (!autostart.setEnabled(enabled: value)) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(texts.autostartFailed)));
        }
        setState(() => _enabled = autostart.isEnabled);
      },
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SectionRow(
    icon: icon,
    title: label,
    trailing: SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final MapEntry(:key, value: name) in options.entries)
          ButtonSegment(value: key, label: Text(name)),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    ),
  );
}

class _About extends ConsumerWidget {
  const _About();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final runtime = ref.watch(runtimeProvider);
    return Section(
      title: texts.settingsAbout,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const ArdLogo(size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${texts.appName}  ·  ${texts.aboutVersion(kAppVersion)}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      texts.aboutBody,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionRow(
          title: texts.aboutFingerprint,
          trailing: SelectableText(deviceFingerprint(runtime.identity.publicKey)),
        ),
        SectionRow(
          title: texts.aboutLog,
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: () =>
              unawaited(showDialog<void>(context: context, builder: (_) => const _LogDialog())),
        ),
        SectionRow(
          title: texts.aboutLicenses,
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: () => showLicensePage(
            context: context,
            applicationName: texts.appName,
            applicationVersion: kAppVersion,
          ),
        ),
      ],
    );
  }
}

class _LogDialog extends ConsumerWidget {
  const _LogDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final time = DateFormat.Hms(texts.localeName);
    final entries = ref.watch(runtimeProvider).log.entries.reversed.toList();
    return AlertDialog(
      title: Text(texts.aboutLog),
      content: SizedBox(
        width: 460,
        height: 340,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(texts.aboutLogBody, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            Expanded(
              child: SelectionArea(
                child: SingleChildScrollView(
                  child: Text(
                    entries.isEmpty
                        ? texts.aboutLogEmpty
                        : [for (final e in entries) '${time.format(e.time)}   ${e.area}  ${e.code}']
                              .join('\n'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(texts.close))],
    );
  }
}
