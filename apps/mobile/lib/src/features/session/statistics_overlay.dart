import 'package:ard_protocol/ard_protocol.dart' show ConnectionKind;
import 'package:ard_rtc/ard_rtc.dart' show LinkStats;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/remote_session.dart';

String connectionName(L10n l10n, ConnectionKind kind) => switch (kind) {
  ConnectionKind.local => l10n.connectionLocal,
  ConnectionKind.tailscale => 'Tailscale',
  ConnectionKind.unknown => l10n.connectionUnknown,
};

/// Numbers of the running stream (FR-12). Off by default; lets touches through.
class StatisticsOverlay extends StatelessWidget {
  const StatisticsOverlay({required this.session, super.key});

  final RemoteSession session;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: ValueListenableBuilder(
          valueListenable: session.stats,
          builder: (context, stats, _) => Text(
            _format(context.l10n, stats),
            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              height: 1.35,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    ),
  );

  static String _format(L10n l10n, LinkStats stats) {
    final decimal = NumberFormat.decimalPatternDigits(locale: l10n.localeName, decimalDigits: 1);
    final bitrate = stats.bitrate;
    return [
      '${stats.fps?.round() ?? '–'} fps · ${stats.rttMs ?? '–'} ms',
      '${stats.width ?? '–'}×${stats.height ?? '–'}'
          '${bitrate == null ? '' : ' · ${decimal.format(bitrate / 1e6)} Mbit/s'}',
      connectionName(l10n, stats.connection),
    ].join('\n');
  }
}
