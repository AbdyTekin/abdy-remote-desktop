import 'package:ard_protocol/ard_protocol.dart' show QualityMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/app_settings.dart';
import '../../data/database.dart';
import '../../data/host_repository.dart';
import '../../session/gesture_engine.dart' show PointerMode;
import '../../widgets/common.dart';
import '../lock/lock_controller.dart';
import '../session/session_menu.dart';
import '../session/session_tools.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);
    final hosts = ref.watch(hostsProvider).value ?? const <HostRow>[];
    void change(AppSettings Function(AppSettings s) edit) =>
        ref.read(settingsProvider.notifier).change(edit);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: pagePadding(context, left: 16, top: 4, right: 16, bottom: 32),
          children: [
            _Group(
              title: l10n.settingsLook,
              children: [
                _Choice<AppLanguage>(
                  icon: Icons.translate,
                  title: l10n.language,
                  value: settings.language,
                  options: [
                    (AppLanguage.system, l10n.followPhone),
                    (AppLanguage.tr, 'Türkçe'),
                    (AppLanguage.en, 'English'),
                  ],
                  onChanged: (value) => change((s) => s.copyWith(language: value)),
                ),
                _Choice<ThemeMode>(
                  icon: Icons.contrast,
                  title: l10n.theme,
                  value: settings.theme,
                  options: [
                    (ThemeMode.system, l10n.followPhone),
                    (ThemeMode.light, l10n.themeLight),
                    (ThemeMode.dark, l10n.themeDark),
                  ],
                  onChanged: (value) => change((s) => s.copyWith(theme: value)),
                ),
              ],
            ),
            _Group(
              title: l10n.settingsSecurity,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint),
                  title: Text(l10n.appLock),
                  subtitle: Text(l10n.appLockHelp),
                  value: settings.lockEnabled,
                  onChanged: (value) => _setLock(context, ref, value: value),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.content_paste),
                  title: Text(l10n.clipboardSync),
                  subtitle: Text(l10n.clipboardSyncHelp),
                  value: settings.clipboardSync,
                  onChanged: (value) => change((s) => s.copyWith(clipboardSync: value)),
                ),
              ],
            ),
            _Group(
              title: l10n.settingsControl,
              children: [
                _Choice<PointerMode>(
                  icon: Icons.mouse_outlined,
                  title: l10n.pointerMode,
                  value: settings.pointerMode,
                  options: [for (final mode in PointerMode.values) (mode, modeName(l10n, mode))],
                  onChanged: (value) => change((s) => s.copyWith(pointerMode: value)),
                ),
                ListTile(
                  leading: const Icon(Icons.gesture),
                  title: Text(l10n.gestureGuide),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/gestures'),
                ),
                _Factor(
                  icon: Icons.speed,
                  title: l10n.pointerSensitivity,
                  value: settings.pointerSensitivity,
                  onChanged: (value) => change((s) => s.copyWith(pointerSensitivity: value)),
                ),
                _Factor(
                  icon: Icons.swap_vert,
                  title: l10n.scrollSensitivity,
                  value: settings.scrollSensitivity,
                  onChanged: (value) => change((s) => s.copyWith(scrollSensitivity: value)),
                ),
                _Factor(
                  icon: Icons.screen_rotation_alt_outlined,
                  title: l10n.airMouseSensitivity,
                  value: settings.airMouseSensitivity,
                  onChanged: (value) => change((s) => s.copyWith(airMouseSensitivity: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.swipe_vertical_outlined),
                  title: Text(l10n.naturalScroll),
                  subtitle: Text(l10n.naturalScrollHelp),
                  value: settings.naturalScroll,
                  onChanged: (value) => change((s) => s.copyWith(naturalScroll: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration),
                  title: Text(l10n.haptics),
                  value: settings.haptics,
                  onChanged: (value) => change((s) => s.copyWith(haptics: value)),
                ),
              ],
            ),
            _Group(
              title: l10n.settingsPicture,
              children: [
                _Choice<QualityMode>(
                  icon: Icons.high_quality_outlined,
                  title: l10n.defaultQuality,
                  value: settings.quality,
                  options: [
                    for (final mode in QualityMode.values)
                      (mode, '${qualityName(l10n, mode)} · ${qualityHelp(l10n, mode)}'),
                  ],
                  shownValue: qualityName(l10n, settings.quality),
                  onChanged: (value) => change((s) => s.copyWith(quality: value)),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.query_stats),
                  title: Text(l10n.statistics),
                  subtitle: Text(l10n.statisticsHelp),
                  value: settings.showStatistics,
                  onChanged: (value) => change((s) => s.copyWith(showStatistics: value)),
                ),
              ],
            ),
            if (hosts.isNotEmpty)
              _Group(
                title: l10n.settingsWidget,
                children: [
                  ListTile(
                    leading: const Icon(Icons.widgets_outlined),
                    title: Text(l10n.widgetAdd),
                    subtitle: Text(l10n.widgetAddHelp),
                    onTap: () async {
                      final isPossible = await ref.read(systemBridgeProvider).pinWidget();
                      if (!isPossible && context.mounted) {
                        showMessage(context, l10n.widgetAddByHand);
                      }
                    },
                  ),
                  if (hosts.length > 1)
                    _Choice<String>(
                      icon: Icons.desktop_windows_outlined,
                      title: l10n.widgetComputer,
                      value: settings.widgetHostId ?? hosts.first.id,
                      options: [for (final host in hosts) (host.id, host.displayName)],
                      onChanged: (value) => change((s) => s.copyWith(widgetHostId: value)),
                    ),
                ],
              ),
            _Group(
              title: l10n.about,
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.aboutApp),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/about'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setLock(BuildContext context, WidgetRef ref, {required bool value}) async {
    final l10n = context.l10n;
    final changed = await ref
        .read(lockProvider.notifier)
        .setEnabled(enabled: value, reason: l10n.unlockReason, title: l10n.appName);
    if (changed || !context.mounted) return;
    final hasLock = await ref.read(systemBridgeProvider).hasScreenLock();
    if (context.mounted && !hasLock) showMessage(context, l10n.noScreenLockTitle);
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ReadableWidth(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: SectionTitle(title)),
        // Material, so that the ripple of the rows is drawn on the card.
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(Corners.card),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
        const SizedBox(height: 12),
      ],
    ),
  );
}

class _Choice<T extends Object> extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
    this.shownValue,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? shownValue;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(
      shownValue ?? options.where((option) => option.$1 == value).firstOrNull?.$2 ?? '',
    ),
    onTap: () async {
      final chosen = await showDialog<T>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(title),
          children: [
            RadioGroup<T>(
              groupValue: value,
              onChanged: (next) => Navigator.pop(context, next),
              child: Column(
                children: [
                  for (final (option, label) in options)
                    RadioListTile<T>(value: option, title: Text(label)),
                ],
              ),
            ),
          ],
        ),
      );
      if (chosen != null) onChanged(chosen);
    },
  );
}

class _Factor extends StatelessWidget {
  const _Factor({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Row(
      children: [
        Expanded(child: Text(title)),
        Text(
          formatFactor(context.l10n, value),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    ),
    subtitle: Semantics(
      label: title,
      child: Slider(
        padding: const EdgeInsets.symmetric(vertical: 14),
        min: AppSettings.minSensitivity,
        max: AppSettings.maxSensitivity,
        value: value,
        semanticFormatterCallback: (value) => formatFactor(context.l10n, value),
        onChanged: onChanged,
      ),
    ),
  );
}
