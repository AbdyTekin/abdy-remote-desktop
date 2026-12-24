import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../app/providers.dart';
import '../../core/host_config.dart';
import '../../pairing/pairing_controller.dart';
import '../widgets/page_frame.dart';
import 'overview_page.dart';

/// The phones that may control this PC, each with a way to take that right back (S6).
class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final devices = ref.watch(configProvider.select((config) => config.devices));
    return PageFrame(
      title: texts.navDevices,
      subtitle: texts.devicesBody,
      action: devices.isEmpty ? null : const PairButton(),
      children: [
        if (devices.isEmpty)
          const _NoDevices()
        else
          Section(children: [for (final device in devices) _DeviceRow(device: device)]),
      ],
    );
  }
}

class _NoDevices extends StatelessWidget {
  const _NoDevices();

  @override
  Widget build(BuildContext context) {
    final texts = L10n.of(context);
    final theme = Theme.of(context);
    return Section(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
          child: Column(
            children: [
              Icon(Icons.phonelink_setup, size: 40, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(texts.devicesEmpty, style: theme.textTheme.titleLarge?.copyWith(fontSize: 18)),
              const SizedBox(height: 4),
              Text(
                texts.devicesEmptyBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              const PairButton(),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeviceRow extends ConsumerWidget {
  const _DeviceRow({required this.device});

  final PairedDevice device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final isConnected = ref.watch(sessionProvider.select((s) => s?.deviceId == device.id));
    final day = DateFormat.yMMMMd(texts.localeName);
    final last = device.lastSessionAt;
    final activity = isConnected
        ? texts.deviceConnected
        : last == null
        ? texts.deviceNeverConnected
        : texts.deviceLastSession(day.add_Hm().format(last));
    final paired = texts.devicePairedAt(
      DateFormat.yMMMMd(texts.localeName).format(device.pairedAt),
    );
    return SectionRow(
      icon: Icons.smartphone,
      title: device.name,
      subtitle: '$activity\n$paired  ·  ${deviceFingerprint(device.publicKey)}',
      trailing: OutlinedButton(
        onPressed: () => unawaited(_confirm(context, ref)),
        child: Text(texts.revoke),
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final runtime = ref.read(runtimeProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final texts = L10n.of(context);
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          title: Text(texts.revokeTitle(device.name)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(texts.revokeBody),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(texts.cancel)),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.tertiary,
                foregroundColor: scheme.onTertiary,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(texts.revoke),
            ),
          ],
        );
      },
    );
    if (confirmed ?? false) await runtime.revoke(device.id);
  }
}
