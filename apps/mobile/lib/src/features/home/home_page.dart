import 'dart:async';

import 'package:ard_ui/ard_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/database.dart';
import '../../widgets/common.dart';
import '../files/transfer_strip.dart';
import 'host_card.dart';
import 'quick_actions.dart';
import 'setup_steps.dart';

/// The app's only main screen: the paired computers (FR-02, FR-03).
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hosts = ref.watch(hostsProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(ref.read(systemBridgeProvider).moveToBack());
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ArdLogo(size: 32),
              const SizedBox(width: 12),
              Flexible(child: Text(l10n.appName, overflow: TextOverflow.ellipsis)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: l10n.history,
              onPressed: () => context.push('/history'),
              icon: const Icon(Icons.history),
            ),
            IconButton(
              tooltip: l10n.settings,
              onPressed: () => context.push('/settings'),
              icon: const Icon(Icons.tune),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: switch (hosts) {
            AsyncData(value: final list) when list.isEmpty => const SetupSteps(),
            AsyncData(value: final list) => _HostList(hosts: list),
            AsyncError() => MessageView(
              icon: Icons.storage,
              title: l10n.databaseErrorTitle,
              text: l10n.databaseErrorText,
              isError: true,
            ),
            // Takes a few milliseconds; a spinner would only flash.
            _ => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

class _HostList extends ConsumerWidget {
  const _HostList({required this.hosts});

  final List<HostRow> hosts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final recent = hosts.where((host) => !host.revoked).firstOrNull;
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(serverDirectoryProvider).reconnect();
        // Keeps the indicator long enough to be seen as an answer to the gesture.
        await Future<void>.delayed(const Duration(milliseconds: 600));
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;
          final cards = [
            for (final host in hosts)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: HostCard(key: ValueKey(host.id), host: host),
              ),
          ];
          final side = [
            const TransferStrip(),
            if (recent != null) QuickActions(host: recent),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => context.push('/pair'),
              icon: const Icon(Icons.add),
              label: Text(l10n.addComputer),
            ),
          ];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: pagePadding(context, left: 20, top: 8, right: 20, bottom: 32),
            children: [
              const ServerNotice(),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(children: cards)),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side),
                    ),
                  ],
                )
              else ...[
                ...cards,
                ...side,
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Says that the server can't be reached, without hiding the list. Waits a little, because
/// connecting takes a moment every time the app is opened.
class ServerNotice extends ConsumerStatefulWidget {
  const ServerNotice({super.key});

  static const Duration patience = Duration(seconds: 4);

  @override
  ConsumerState<ServerNotice> createState() => _ServerNoticeState();
}

class _ServerNoticeState extends ConsumerState<ServerNotice> {
  Timer? _timer;
  bool _isLate = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final servers = ref.watch(directoryStateProvider.select((state) => state.servers));
    final isOnline = servers.isEmpty || servers.values.every((s) => s.name == 'online');
    if (isOnline) {
      _timer?.cancel();
      _timer = null;
      _isLate = false;
    } else {
      _timer ??= Timer(ServerNotice.patience, () {
        if (mounted) setState(() => _isLate = true);
      });
    }
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: !_isLate
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: NoticeBar(
                icon: Icons.cloud_off,
                title: l10n.serverUnreachableTitle,
                text: l10n.serverUnreachableText,
                action: TextButton(
                  onPressed: () => ref.read(serverDirectoryProvider).retry(),
                  child: Text(l10n.retry),
                ),
              ),
            ),
    );
  }
}
