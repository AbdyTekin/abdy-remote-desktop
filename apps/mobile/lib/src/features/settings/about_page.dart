import 'package:ard_ui/ard_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../services/pairing_service.dart' show deviceFingerprint;
import '../../services/signaling_port.dart' show kAppVersion;
import '../../widgets/common.dart';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final id = ref.watch(identityProvider).deviceId;
    // The same short form the PC shows when it asks for approval.
    final fingerprint = deviceFingerprint(id);
    final soft = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.about)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: pagePadding(context, left: 24, top: 16, right: 24, bottom: 32),
          children: [
            ReadableWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: ArdLogo(size: 72)),
                  const SizedBox(height: 16),
                  Text('Abdy Remote Desktop', style: theme.textTheme.headlineSmall),
                  Text(l10n.version(kAppVersion), style: soft),
                  const SizedBox(height: 16),
                  Text(l10n.aboutText, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 24),
                  Text(l10n.privacyTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(l10n.privacyText, style: soft),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.key_outlined),
                    title: Text(l10n.deviceFingerprint),
                    subtitle: Text(fingerprint),
                    trailing: Icon(Icons.copy, size: 20, semanticLabel: l10n.copy),
                    onTap: () => Clipboard.setData(ClipboardData(text: fingerprint)),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.article_outlined),
                    title: Text(l10n.licenses),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Abdy Remote Desktop',
                      applicationVersion: kAppVersion,
                      applicationIcon: const Padding(
                        padding: EdgeInsets.all(12),
                        child: ArdLogo(size: 64),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
