import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../app/providers.dart';
import '../../core/server_link.dart';
import '../../session/session_controller.dart';
import '../app_shell.dart';
import '../widgets/page_frame.dart';
import '../widgets/status_dot.dart';

/// Answers the first question of the owner: can my phone connect, and is somebody
/// connected right now?
class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final config = ref.watch(configProvider);
    final session = ref.watch(sessionProvider);
    final runtime = ref.watch(runtimeProvider);
    final isSetUp = config.server != null && config.devices.isNotEmpty;
    return PageFrame(
      title: config.deviceName,
      children: [
        if (session != null) _SessionPanel(session: session) else const _StatusPanel(),
        const SizedBox(height: 28),
        if (isSetUp)
          Section(
            children: [
              SectionRow(
                icon: Icons.add_to_home_screen,
                title: texts.pairPhone,
                subtitle: texts.pairPhoneBody,
                trailing: const PairButton(),
              ),
              SectionRow(
                icon: Icons.smartphone_outlined,
                title: texts.navDevices,
                subtitle: texts.pairedPhones(config.devices.length),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => ref.read(currentPageProvider.notifier).show(HostPage.devices),
              ),
              SectionRow(
                icon: Icons.download_outlined,
                title: texts.receivedFiles,
                subtitle: runtime.receiveFolder,
                trailing: OutlinedButton(
                  onPressed: () => unawaited(runtime.openReceiveFolder()),
                  child: Text(texts.openFolder),
                ),
              ),
            ],
          )
        else
          const _SetupSteps(),
      ],
    );
  }
}

/// Starts pairing. Disabled without a server, because the code would lead nowhere.
class PairButton extends ConsumerWidget {
  const PairButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(serverLinkProvider.select((link) => link.isOnline));
    final texts = L10n.of(context);
    final button = FilledButton(
      onPressed: isOnline ? () => unawaited(ref.read(runtimeProvider).pairing.start()) : null,
      child: Text(texts.pairPhone),
    );
    return isOnline ? button : Tooltip(message: texts.pairFailedOffline, child: button);
  }
}

class _StatusPanel extends ConsumerWidget {
  const _StatusPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final link = ref.watch(serverLinkProvider);
    final hasDevices = ref.watch(configProvider.select((config) => config.devices.isNotEmpty));
    final (tone, title, body) = switch (link.status) {
      _ when !link.isConfigured => (
        StatusTone.idle,
        texts.statusNotConfigured,
        texts.statusNotConfiguredBody,
      ),
      SignalingStatus.online => (
        StatusTone.good,
        texts.statusReady,
        hasDevices ? texts.statusReadyBody : texts.statusReadyNoDevices,
      ),
      SignalingStatus.connecting when link.error == null => (
        StatusTone.busy,
        texts.statusConnecting,
        null,
      ),
      _ => (StatusTone.bad, texts.statusOffline, explainLinkError(texts, link)),
    };
    final scheme = Theme.of(context).colorScheme;
    return _Panel(
      color: scheme.surfaceContainerLow,
      foreground: scheme.onSurface,
      leading: StatusDot(tone: tone, size: 12),
      title: title,
      body: body,
      action: tone == StatusTone.bad
          ? OutlinedButton(
              onPressed: ref.read(runtimeProvider).link.retryNow,
              child: Text(texts.retryNow),
            )
          : null,
    );
  }
}

/// Reason and remedy for a failed connection.
String explainLinkError(L10n texts, ServerLinkState link) => switch (link.error) {
  null || 'unreachable' || 'auth_timeout' => texts.errorUnreachable,
  'disconnected' => texts.errorDisconnected,
  'clock_skew' => texts.errorClockSkew,
  'unavailable' => texts.errorUnavailable,
  final code => texts.errorOther(code),
};

class _SessionPanel extends ConsumerWidget {
  const _SessionPanel({required this.session});

  final ActiveSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isScreen = session.mode == SessionMode.screen;
    final state = switch (session.state) {
      LinkState.connecting => texts.sessionConnecting,
      LinkState.connected => texts.sessionConnected,
      LinkState.reconnecting || LinkState.closed => texts.sessionReconnecting,
    };
    final since = DateFormat.Hm(texts.localeName).format(session.startedAt);
    return _Panel(
      color: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
      leading: Icon(
        isScreen ? Icons.screen_share_outlined : Icons.sync_alt,
        size: 24,
        color: scheme.onPrimaryContainer,
      ),
      title: isScreen
          ? texts.sessionScreenTitle(session.deviceName)
          : texts.sessionDataTitle(session.deviceName),
      body: isScreen ? texts.sessionScreenBody : texts.sessionDataBody,
      footer: '$state  ·  ${texts.sessionSince(since)}',
      action: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.tertiary,
          foregroundColor: scheme.onTertiary,
        ),
        onPressed: () =>
            unawaited(ref.read(runtimeProvider).sessions.end(SessionEndReason.hostEnded)),
        child: Text(texts.endSession),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.color,
    required this.foreground,
    required this.leading,
    required this.title,
    this.body,
    this.footer,
    this.action,
  });

  final Color color;
  final Color foreground;
  final Widget leading;
  final String title;
  final String? body;
  final String? footer;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              SizedBox(width: 28, child: Center(child: leading)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleLarge?.copyWith(color: foreground, fontSize: 20)),
                    if (body case final value?) ...[
                      const SizedBox(height: 4),
                      Text(value, style: text.bodyMedium?.copyWith(color: foreground)),
                    ],
                    if (footer case final value?) ...[
                      const SizedBox(height: 10),
                      Text(
                        value,
                        style: text.bodySmall?.copyWith(color: foreground.withValues(alpha: 0.8)),
                      ),
                    ],
                  ],
                ),
              ),
              if (action case final widget?) ...[const SizedBox(width: 24), widget],
            ],
          ),
        ),
      ),
    );
  }
}

/// Only shown until the first phone is paired (compare U1 in the CRD analysis).
class _SetupSteps extends ConsumerWidget {
  const _SetupSteps();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = L10n.of(context);
    final hasServer = ref.watch(configProvider.select((config) => config.server != null));
    return Section(
      title: texts.setupTitle,
      children: [
        _Step(
          number: 1,
          done: hasServer,
          title: texts.setupServer,
          body: texts.setupServerBody,
          action: hasServer
              ? null
              : FilledButton(
                  onPressed: () => ref.read(currentPageProvider.notifier).show(HostPage.settings),
                  child: Text(texts.setupEnterServer),
                ),
        ),
        _Step(number: 2, title: texts.setupPhoneApp, body: texts.setupPhoneAppBody),
        _Step(
          number: 3,
          title: texts.setupPair,
          body: texts.setupPairBody,
          action: hasServer ? const PairButton() : null,
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.body,
    this.done = false,
    this.action,
  });

  final int number;
  final String title;
  final String body;
  final bool done;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: done ? scheme.primary : scheme.primaryContainer,
            foregroundColor: done ? scheme.onPrimary : scheme.onPrimaryContainer,
            child: done
                ? const Icon(Icons.check, size: 16)
                : Text(
                    '$number',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (action case final widget?) ...[const SizedBox(width: 20), widget],
        ],
      ),
    );
  }
}
