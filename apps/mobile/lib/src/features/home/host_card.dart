import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/database.dart';
import '../../data/host_repository.dart';
import '../../services/api_client.dart';
import '../../widgets/common.dart';
import '../../widgets/laptop_art.dart';
import '../files/send_files.dart';

enum _HostMenu { rename, wake, history, remove }

/// One computer. The whole card connects; everything else is a separate, smaller target.
class HostCard extends ConsumerWidget {
  const HostCard({required this.host, super.key});

  final HostRow host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final directory = ref.watch(directoryStateProvider);
    final isOnline = host.revoked ? false : directory.isHostOnline(host);
    final status = _statusText(l10n, isOnline);
    final lit = isOnline == true;
    final background = lit ? scheme.primaryContainer : scheme.surfaceContainerLow;
    final foreground = lit ? scheme.onPrimaryContainer : scheme.onSurface;
    final soft = lit ? foreground.withValues(alpha: 0.82) : scheme.onSurfaceVariant;
    final info = _infoText(l10n);

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: host.revoked ? () => context.push('/pair') : () => _connect(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusDot(isOnline: isOnline),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(status, style: theme.textTheme.labelLarge?.copyWith(color: soft)),
                  ),
                  _menu(context, ref, foreground),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                host.displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineMedium?.copyWith(color: foreground),
                              ),
                              if (info != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  info,
                                  style: theme.textTheme.bodyMedium?.copyWith(color: soft),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (MediaQuery.textScalerOf(context).scale(1) < 1.5)
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: LaptopArt(isOn: lit, width: 108),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (host.revoked)
                      _RevokedActions(host: host)
                    else
                      _Actions(host: host, isLit: lit, onConnect: () => _connect(context)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _connect(BuildContext context) => context.push('/session/${host.id}');

  String _statusText(L10n l10n, bool? isOnline) {
    if (host.revoked) return l10n.statusRevoked;
    if (isOnline == true) return l10n.statusOnline;
    final seen = host.lastSeenAt;
    final ago = seen == null ? null : formatAgo(l10n, seen);
    if (isOnline == null) {
      return ago == null ? l10n.statusUnknown : l10n.statusUnknownSeen(ago);
    }
    return ago == null ? l10n.statusOffline : l10n.statusOfflineSeen(ago);
  }

  /// The last known numbers, always with their age: they are not live here.
  String? _infoText(L10n l10n) {
    final info = host.lastInfo;
    final at = host.lastInfoAt;
    if (info == null || at == null) return null;
    final battery = info.batteryLevel;
    return [
      if (battery != null)
        info.charging
            ? l10n.batteryCharging(formatPercent(l10n, battery))
            : l10n.batteryLevel(formatPercent(l10n, battery)),
      l10n.cpuLevel(formatPercent(l10n, info.cpu)),
      formatAgo(l10n, DateTime.fromMillisecondsSinceEpoch(at)),
    ].join(' · ');
  }

  Widget _menu(BuildContext context, WidgetRef ref, Color color) {
    final l10n = context.l10n;
    final canWake = host.canWake && ref.read(directoryStateProvider).isHostOnline(host) == false;
    return PopupMenuButton<_HostMenu>(
      tooltip: l10n.moreActionsFor(host.displayName),
      iconColor: color,
      onSelected: (item) => _onMenu(context, ref, item),
      itemBuilder: (_) => [
        PopupMenuItem(value: _HostMenu.rename, child: _row(Icons.edit_outlined, l10n.rename)),
        PopupMenuItem(
          value: _HostMenu.wake,
          child: Opacity(
            opacity: canWake ? 1 : 0.5,
            child: _row(Icons.power_settings_new, l10n.wake),
          ),
        ),
        PopupMenuItem(value: _HostMenu.history, child: _row(Icons.history, l10n.history)),
        PopupMenuItem(value: _HostMenu.remove, child: _row(Icons.link_off, l10n.removeComputer)),
      ],
    );
  }

  static Widget _row(IconData icon, String text) => Row(
    children: [
      Icon(icon),
      const SizedBox(width: 14),
      Flexible(child: Text(text)),
    ],
  );

  Future<void> _onMenu(BuildContext context, WidgetRef ref, _HostMenu item) async {
    switch (item) {
      case _HostMenu.rename:
        await _rename(context, ref);
      case _HostMenu.wake:
        await _wake(context, ref);
      case _HostMenu.history:
        await context.push('/history?host=${host.id}');
      case _HostMenu.remove:
        await _remove(context, ref);
    }
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: host.displayName, original: host.name),
    );
    if (name != null) await ref.read(hostRepositoryProvider).rename(host.id, name);
  }

  /// Always answers. An item that is only greyed out would leave the user guessing (FR-08).
  Future<void> _wake(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final isOnline = ref.read(directoryStateProvider).isHostOnline(host);
    if (isOnline == true) return showMessage(context, l10n.wakeAlreadyOn);
    if (!host.canWake) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.wakeUnavailableTitle),
          content: Text(l10n.wakeUnavailableText),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.understood)),
          ],
        ),
      );
      return;
    }
    try {
      await ref.read(serverApiProvider)(host.serverUrl).wake(host.id);
      if (context.mounted) showMessage(context, l10n.wakeSent);
    } on ApiException catch (error) {
      if (!context.mounted) return;
      showMessage(context, switch (error.code) {
        'wake_disabled' || 'no_mac' => l10n.wakeUnavailableText,
        'unreachable' => l10n.serverUnreachableTitle,
        _ => l10n.wakeFailed,
      });
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await confirm(
      context,
      title: l10n.removeTitle(host.displayName),
      text: l10n.removeText,
      action: l10n.remove,
    );
    if (!confirmed) return;
    final api = ref.read(serverApiProvider)(host.serverUrl);
    final hosts = ref.read(hostRepositoryProvider);
    var isServerInformed = host.revoked;
    if (!host.revoked) {
      try {
        await api.removePairing(host.id);
        isServerInformed = true;
      } on ApiException {
        // Removed here anyway; the message below says what is left to do.
      }
    }
    // Taken before the card disappears together with its context.
    if (context.mounted && !isServerInformed) showMessage(context, l10n.removedOnlyHere);
    await hosts.remove(host.id);
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.host, required this.isLit, required this.onConnect});

  final HostRow host;
  final bool isLit;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final quiet = IconButton.styleFrom(
      minimumSize: const Size(56, 52),
      backgroundColor: isLit
          ? scheme.onPrimaryContainer.withValues(alpha: 0.12)
          : scheme.surfaceContainerHigh,
      foregroundColor: isLit ? scheme.onPrimaryContainer : scheme.onSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Corners.tile)),
    );
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            style: isLit
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: scheme.surfaceContainerHighest,
                    foregroundColor: scheme.onSurface,
                  ),
            onPressed: onConnect,
            icon: const Icon(Icons.desktop_windows_outlined),
            label: Text(l10n.connect, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          style: quiet,
          tooltip: l10n.panel,
          onPressed: () => context.push('/panel/${host.id}'),
          icon: const Icon(Icons.speed),
        ),
        const SizedBox(width: 8),
        Consumer(
          builder: (context, ref, _) => IconButton(
            style: quiet,
            tooltip: l10n.sendFile,
            onPressed: () => pickAndSend(context, ref, host.id),
            icon: const Icon(Icons.upload_file_outlined),
          ),
        ),
      ],
    );
  }
}

class _RevokedActions extends StatelessWidget {
  const _RevokedActions({required this.host});

  final HostRow host;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(context.l10n.revokedText),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => context.push('/pair'),
        icon: const Icon(Icons.qr_code_scanner),
        label: Text(context.l10n.pairAgain),
      ),
    ],
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial, required this.original});

  final String initial;
  final String original;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.rename),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 40,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: context.l10n.name,
        helperText: context.l10n.renameHelp(widget.original),
        helperMaxLines: 3,
      ),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _name.text),
        child: Text(context.l10n.save),
      ),
    ],
  );
}
