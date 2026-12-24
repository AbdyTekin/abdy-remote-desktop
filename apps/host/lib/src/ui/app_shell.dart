import 'dart:async';

import 'package:ard_rtc/ard_rtc.dart';
import 'package:ard_ui/ard_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../app/providers.dart';
import '../pairing/pairing_controller.dart';
import 'pages/devices_page.dart';
import 'pages/overview_page.dart';
import 'pages/permissions_page.dart';
import 'pages/settings_page.dart';
import 'pairing_dialog.dart';
import 'widgets/status_dot.dart';

enum HostPage { overview, devices, permissions, settings }

final currentPageProvider = NotifierProvider<CurrentPage, HostPage>(CurrentPage.new);

class CurrentPage extends Notifier<HostPage> {
  @override
  HostPage build() => HostPage.overview;

  void show(HostPage page) => state = page;
}

/// Frame of the window: navigation on the left, the current page on the right.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Pairing can also be started from the tray, so the dialog follows the state instead
    // of the button that was pressed.
    ref.listen(pairingProvider, (previous, next) {
      final wasOpen = previous != null && previous is! PairingIdle;
      if (!wasOpen && next is! PairingIdle) {
        unawaited(
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const PairingDialog(),
          ),
        );
      }
    });
    final page = ref.watch(currentPageProvider);
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(width: 232, child: _Navigation()),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(16)),
              ),
              child: switch (page) {
                HostPage.overview => const OverviewPage(),
                HostPage.devices => const DevicesPage(),
                HostPage.permissions => const PermissionsPage(),
                HostPage.settings => const SettingsPage(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Navigation extends ConsumerWidget {
  const _Navigation();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final current = ref.watch(currentPageProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
            child: Row(
              children: [
                const ArdLogo(size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Abdy Remote\nDesktop',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontSize: 15, height: 1.2),
                  ),
                ),
              ],
            ),
          ),
          for (final (page, icon, selectedIcon, label) in [
            (HostPage.overview, Icons.home_outlined, Icons.home, texts.navOverview),
            (HostPage.devices, Icons.smartphone_outlined, Icons.smartphone, texts.navDevices),
            (HostPage.permissions, Icons.shield_outlined, Icons.shield, texts.navPermissions),
            (HostPage.settings, Icons.settings_outlined, Icons.settings, texts.navSettings),
          ])
            _NavigationItem(
              icon: page == current ? selectedIcon : icon,
              label: label,
              selected: page == current,
              onPressed: () => ref.read(currentPageProvider.notifier).show(page),
            ),
          const Spacer(),
          const _ConnectionStatus(),
        ],
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Always visible, because everything else depends on this connection.
class _ConnectionStatus extends ConsumerWidget {
  const _ConnectionStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final link = ref.watch(serverLinkProvider);
    final (tone, label) = switch (link.status) {
      _ when !link.isConfigured => (StatusTone.idle, texts.statusNotConfigured),
      SignalingStatus.online => (StatusTone.good, texts.statusReady),
      SignalingStatus.connecting when link.error == null => (
        StatusTone.busy,
        texts.statusConnecting,
      ),
      _ => (StatusTone.bad, texts.statusOffline),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          StatusDot(tone: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
