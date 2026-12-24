import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../session/remote_session.dart';
import 'gauges.dart';

/// Processor, memory, disk, battery and network (FR-40). Before the first message arrives
/// it shows the last known values, marked with their age.
class TelemetryGrid extends ConsumerWidget {
  const TelemetryGrid({required this.hostId, required this.session, super.key});

  final String hostId;
  final RemoteSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(hostProvider(hostId));
    return ValueListenableBuilder(
      valueListenable: session.telemetry,
      builder: (context, live, _) {
        final last = live.lastOrNull ?? host?.lastInfo;
        final isOld = live.isEmpty && last != null;
        final at = host?.lastInfoAt;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isOld && at != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  context.l10n.lastKnownValues(
                    formatAgo(context.l10n, DateTime.fromMillisecondsSinceEpoch(at)),
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: isOld ? 0.6 : 1,
              child: _Grid(info: last, history: live),
            ),
          ],
        );
      },
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.info, required this.history});

  final Telemetry? info;
  final List<Telemetry> history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final info = this.info;
    const none = '–';
    String percent(double? value) => value == null ? none : formatPercent(l10n, value);

    final memory = info == null || info.memoryTotal == 0
        ? null
        : info.memoryUsed / info.memoryTotal;
    final diskTotal = info?.diskTotal;
    final diskFree = info?.diskFree;
    final disk = diskTotal == null || diskFree == null || diskTotal == 0
        ? null
        : 1 - diskFree / diskTotal;
    final battery = info?.batteryLevel;
    final isLow = battery != null && battery < 0.2 && !info!.charging;

    final tiles = [
      GaugeTile(
        icon: Icons.memory,
        label: l10n.cpu,
        value: percent(info?.cpu),
        fraction: info?.cpu ?? 0,
        history: [for (final item in history) item.cpu],
        detail: info == null
            ? null
            : l10n.uptime(formatDuration(l10n, Duration(seconds: info.uptimeSeconds))),
      ),
      GaugeTile(
        icon: Icons.developer_board,
        label: l10n.ram,
        value: percent(memory),
        fraction: memory ?? 0,
        history: [
          for (final item in history)
            if (item.memoryTotal > 0) item.memoryUsed / item.memoryTotal,
        ],
        detail: info == null ? null : formatProgress(l10n, info.memoryUsed, info.memoryTotal),
      ),
      if (info == null || battery != null)
        GaugeTile(
          icon: info?.charging ?? false ? Icons.battery_charging_full : Icons.battery_5_bar,
          label: l10n.battery,
          value: percent(battery),
          fraction: battery ?? 0,
          detail: info == null ? null : (info.charging ? l10n.charging : l10n.onBattery),
          warning: isLow ? l10n.batteryLow : null,
        ),
      if (info == null || disk != null)
        GaugeTile(
          icon: Icons.storage,
          label: l10n.disk,
          value: percent(disk),
          fraction: disk ?? 0,
          detail: diskFree == null ? null : l10n.diskFree(formatBytes(l10n, diskFree)),
          warning: disk != null && disk > 0.95 ? l10n.diskFull : null,
        ),
      GaugeTile(
        icon: Icons.south,
        label: l10n.download,
        value: info == null ? none : '${formatBytes(l10n, info.receiveRate)}/s',
        fraction: null,
        history: normalizeRates([for (final item in history) item.receiveRate]),
        detail: info == null ? null : networkName(l10n, info.network),
      ),
      GaugeTile(
        icon: Icons.north,
        label: l10n.upload,
        value: info == null ? none : '${formatBytes(l10n, info.sendRate)}/s',
        fraction: null,
        history: normalizeRates([for (final item in history) item.sendRate]),
        detail: info == null ? null : networkName(l10n, info.network),
      ),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns = scale > 1.6 ? 1 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Column(
          children: [
            for (var i = 0; i < tiles.length; i += columns)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: gap,
                    children: [
                      for (final tile in tiles.skip(i).take(columns))
                        SizedBox(width: width, child: tile),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

String networkName(L10n l10n, NetworkKind kind) => switch (kind) {
  NetworkKind.ethernet => l10n.networkEthernet,
  NetworkKind.wifi => 'Wi-Fi',
  NetworkKind.other => l10n.networkOther,
  NetworkKind.none => l10n.networkNone,
};
