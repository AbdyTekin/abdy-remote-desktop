import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../data/host_repository.dart';
import '../../session/remote_session.dart';
import '../../session/session_manager.dart';
import '../../session/session_status.dart';
import '../../widgets/common.dart';
import '../../widgets/laptop_art.dart';
import '../clipboard/clipboard_actions.dart';
import '../files/send_files.dart';
import '../files/transfer_strip.dart';
import '../macros/macro_templates.dart';
import '../macros/macro_tile.dart';
import '../macros/restored_page.dart';
import '../session/problem_texts.dart';
import 'media_card.dart';
import 'telemetry_grid.dart';

/// The PC at a glance, without streaming its screen (FR-40 to FR-44).
class PanelPage extends ConsumerWidget {
  const PanelPage({required this.hostId, super.key});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(hostProvider(hostId));
    return Scaffold(
      appBar: AppBar(
        title: Text(host?.displayName ?? context.l10n.computer),
        actions: [
          IconButton(
            tooltip: context.l10n.connect,
            onPressed: () => context.push('/session/$hostId'),
            icon: const Icon(Icons.desktop_windows_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(top: false, bottom: false, child: PanelContent(hostId: hostId)),
    );
  }
}

/// The panel itself. Inside a screen session it uses that session, so nothing connects a
/// second time.
class PanelContent extends ConsumerStatefulWidget {
  const PanelContent({required this.hostId, this.isInSession = false, super.key});

  final String hostId;
  final bool isInSession;

  @override
  ConsumerState<PanelContent> createState() => _PanelContentState();
}

class _PanelContentState extends ConsumerState<PanelContent> with WidgetsBindingObserver {
  late final SessionLease _lease = ref
      .read(sessionManagerProvider)
      .acquire(widget.hostId, SessionMode.data);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lease; // Connects now and not when the first widget asks.
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lease.release();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final problem = _lease.current.value?.status.value.problem;
    if (problem == SessionProblem.connectionLost) _lease.retry();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _lease.current,
    builder: (context, session, _) => session == null
        ? const SizedBox.shrink()
        : ValueListenableBuilder(
            valueListenable: session.status,
            builder: (context, status, _) {
              final list = _PanelList(
                hostId: widget.hostId,
                session: session,
                status: status,
                onRetry: _lease.retry,
              );
              return widget.isInSession ? list : ClipboardLink(session: session, child: list);
            },
          ),
  );
}

class _PanelList extends ConsumerWidget {
  const _PanelList({
    required this.hostId,
    required this.session,
    required this.status,
    required this.onRetry,
  });

  final String hostId;
  final RemoteSession session;
  final SessionStatus status;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isUsable = status.isUsable;
    final problem = status.problem == null ? null : describeProblem(l10n, status.problem!);
    final left = [
      TelemetryGrid(hostId: hostId, session: session),
      const SizedBox(height: 16),
      MediaCard(session: session, isEnabled: isUsable),
    ];
    final right = [
      _Macros(hostId: hostId),
      const SizedBox(height: 8),
      const TransferStrip(),
      _Tools(hostId: hostId, session: session, isEnabled: isUsable),
      const SizedBox(height: 20),
      _Power(session: session, isEnabled: isUsable),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        return ListView(
          padding: pagePadding(context, left: 20, top: 4, right: 20, bottom: 32),
          children: [
            _StatusLine(status: status),
            const SizedBox(height: 12),
            if (problem != null) ...[
              NoticeBar(
                icon: problem.icon,
                title: problem.title,
                text: problem.text,
                action: problem.canRetry
                    ? TextButton(onPressed: onRetry, child: Text(l10n.retry))
                    : null,
              ),
              const SizedBox(height: 16),
            ],
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right),
                  ),
                ],
              )
            else ...[
              ...left,
              const SizedBox(height: 8),
              ...right,
            ],
          ],
        );
      },
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.status});

  final SessionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final text = switch (status.phase) {
      SessionPhase.live || SessionPhase.waitingForPicture => l10n.panelLive,
      SessionPhase.reconnecting => l10n.reconnectingTitle,
      SessionPhase.ended => l10n.panelNotConnected,
      _ => l10n.panelConnecting,
    };
    return Row(
      children: [
        StatusDot(isOnline: status.isUsable),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _Macros extends ConsumerWidget {
  const _Macros({required this.hostId});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final macros = ref.watch(macrosProvider(hostId)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          l10n.macros,
          action: TextButton(
            onPressed: () => context.push('/macros/$hostId'),
            child: Text(l10n.edit),
          ),
        ),
        RestoredNotice(hostId: hostId),
        if (macros != null && macros.isEmpty)
          MacroTemplates(hostId: hostId)
        else
          MacroGrid(hostId: hostId, onEdit: (macro) => context.push('/macros/$hostId/${macro.id}')),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Tools extends ConsumerWidget {
  const _Tools({required this.hostId, required this.session, required this.isEnabled});

  final String hostId;
  final RemoteSession session;
  final bool isEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.filesAndClipboard),
        _ActionTile(
          icon: Icons.upload_file_outlined,
          title: l10n.sendFile,
          onTap: () => pickAndSend(context, ref, hostId),
        ),
        ValueListenableBuilder(
          valueListenable: session.hostInfo,
          builder: (context, info, _) => _ActionTile(
            icon: Icons.folder_open_outlined,
            title: l10n.browseFiles,
            subtitle: info != null && !info.fileBrowsing ? l10n.browseFilesOff : null,
            onTap: isEnabled && (info?.fileBrowsing ?? false)
                ? () => context.push('/files/$hostId')
                : null,
          ),
        ),
        _ActionTile(
          icon: Icons.content_paste_go,
          title: l10n.clipboardSend,
          onTap: isEnabled ? () => sendPhoneClipboard(context, ref, session) : null,
        ),
        _ActionTile(
          icon: Icons.screen_rotation_alt_outlined,
          title: l10n.airMouseTitle,
          subtitle: l10n.airMouseHelp,
          onTap: () => context.push('/session/$hostId?view=air'),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, this.subtitle, this.onTap});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: onTap != null,
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: Opacity(opacity: onTap == null ? 0.45 : 1, child: IconBadge(icon, size: 40)),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    onTap: onTap,
  );
}

class _Power extends StatelessWidget {
  const _Power({required this.session, required this.isEnabled});

  final RemoteSession session;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.power),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isEnabled ? () => _run(context, PowerAction.sleep) : null,
                icon: const Icon(Icons.bedtime_outlined),
                label: Text(l10n.sleep),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isEnabled ? () => _run(context, PowerAction.lock) : null,
                icon: const Icon(Icons.lock_outline),
                label: Text(l10n.lock),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _run(BuildContext context, PowerAction action) async {
    final l10n = context.l10n;
    final isLock = action == PowerAction.lock;
    final confirmed = await confirm(
      context,
      title: isLock ? l10n.lockTitle : l10n.sleepTitle,
      // The host runs with the user's rights and can't get past the lock screen (K-01).
      text: isLock ? l10n.lockText : l10n.sleepText,
      action: isLock ? l10n.lock : l10n.sleep,
    );
    if (!confirmed || !context.mounted) return;
    try {
      final answer = await session.ask((ref) => PowerCommand(ref: ref, action: action));
      if (!context.mounted) return;
      final isOk = answer is ActionResult && answer.isOk;
      showMessage(context, isOk ? (isLock ? l10n.lockDone : l10n.sleepDone) : l10n.powerFailed);
    } on SessionException {
      if (context.mounted) showMessage(context, l10n.problemLostTitle);
    }
  }
}
