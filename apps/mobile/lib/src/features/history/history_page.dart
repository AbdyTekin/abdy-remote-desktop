import 'package:ard_protocol/ard_protocol.dart' show SessionMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/database.dart';
import '../../data/host_repository.dart';
import '../../widgets/common.dart';
import '../session/statistics_overlay.dart' show connectionName;

/// Totals of a list of sessions, for the header.
class HistorySummary {
  const HistorySummary({required this.count, required this.total, this.rttMs, this.firstFrameMs});

  factory HistorySummary.of(List<SessionLogRow> rows) {
    int? median(Iterable<int?> values) {
      final sorted = values.nonNulls.toList()..sort();
      return sorted.isEmpty ? null : sorted[sorted.length ~/ 2];
    }

    return HistorySummary(
      count: rows.length,
      total: Duration(seconds: rows.fold(0, (sum, row) => sum + row.durationSeconds)),
      // NFR-01 is defined as a median, so a single bad connection doesn't decide.
      rttMs: median(rows.map((row) => row.averageRttMs)),
      firstFrameMs: median(rows.map((row) => row.firstFrameMs)),
    );
  }

  final int count;
  final Duration total;
  final int? rttMs;
  final int? firstFrameMs;
}

/// Past sessions with duration, path and delay (FR-63).
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({this.hostId, super.key});

  /// PC to show at first; null shows all.
  final String? hostId;

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  late String? _hostId = widget.hostId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hosts = ref.watch(hostsProvider).value ?? const <HostRow>[];
    final rows = ref.watch(sessionHistoryProvider(_hostId)).value;
    final names = {for (final host in hosts) host.id: host.displayName};
    return Scaffold(
      appBar: AppBar(title: Text(l10n.history)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: rows == null
            ? const SizedBox.shrink()
            : ReadableWidth(
                width: 760,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hosts.length > 1)
                      SizedBox(
                        height: 52,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          children: [
                            for (final (id, name) in [
                              (null, l10n.allComputers),
                              for (final host in hosts) (host.id, host.displayName),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(name),
                                  selected: _hostId == id,
                                  onSelected: (_) => setState(() => _hostId = id),
                                ),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: rows.isEmpty
                          ? MessageView(
                              icon: Icons.history,
                              title: l10n.historyEmptyTitle,
                              text: l10n.historyEmptyText,
                            )
                          : ListView.builder(
                              padding: pagePadding(
                                context,
                                left: 20,
                                top: 8,
                                right: 20,
                                bottom: 24,
                              ),
                              itemCount: rows.length + 1,
                              itemBuilder: (_, index) => index == 0
                                  ? _Summary(summary: HistorySummary.of(rows))
                                  : _SessionTile(
                                      row: rows[index - 1],
                                      name: names[rows[index - 1].hostId] ?? l10n.computer,
                                    ),
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.summary});

  final HistorySummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rtt = summary.rttMs;
    final first = summary.firstFrameMs;
    final values = [
      (l10n.sessionCount, '${summary.count}'),
      (l10n.totalTime, formatDuration(l10n, summary.total)),
      (l10n.typicalDelay, rtt == null ? '–' : l10n.milliseconds(rtt)),
      (l10n.typicalFirstFrame, first == null ? '–' : l10n.milliseconds(first)),
    ];
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(Corners.card),
      ),
      child: Wrap(
        spacing: 28,
        runSpacing: 14,
        children: [
          for (final (label, value) in values)
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.row, required this.name});

  final SessionLogRow row;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isScreen = row.mode == SessionMode.screen;
    final rtt = row.averageRttMs;
    final first = row.firstFrameMs;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: IconBadge(isScreen ? Icons.desktop_windows_outlined : Icons.speed, size: 40),
      title: Text('$name · ${formatDuration(l10n, Duration(seconds: row.durationSeconds))}'),
      subtitle: Text(
        [
          formatDateTime(l10n, DateTime.fromMillisecondsSinceEpoch(row.startedAt)),
          connectionName(l10n, row.connection),
          if (rtt != null) l10n.milliseconds(rtt),
          if (first != null) l10n.firstFrame(l10n.milliseconds(first)),
        ].join(' · '),
      ),
    );
  }
}
