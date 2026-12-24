import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/remote_session.dart';
import '../macros/macro_visuals.dart';

/// Playback and volume (FR-41).
class MediaCard extends StatefulWidget {
  const MediaCard({required this.session, required this.isEnabled, super.key});

  final RemoteSession session;
  final bool isEnabled;

  @override
  State<MediaCard> createState() => _MediaCardState();
}

class _MediaCardState extends State<MediaCard> {
  /// Position of the thumb while it is being moved and until the PC has confirmed it.
  double? _dragged;
  Timer? _settle;
  DateTime _lastSent = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  void _onVolume(double value) {
    setState(() => _dragged = value);
    final now = DateTime.now();
    if (now.difference(_lastSent).inMilliseconds < 80) return;
    _lastSent = now;
    widget.session.send(SetVolume(value));
  }

  void _onVolumeEnd(double value) {
    widget.session.send(SetVolume(value));
    _settle?.cancel();
    // The PC's old value would otherwise make the thumb jump back for a moment.
    _settle = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _dragged = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: widget.session.telemetry,
      builder: (context, history, _) {
        final info = history.lastOrNull;
        final volume = _dragged ?? info?.volume;
        final isMuted = info?.muted ?? false;
        void media(MediaAction action) => widget.session.send(MediaCommand(action));
        Widget button(MediaAction action, IconData icon, {bool isMain = false}) {
          final onPressed = widget.isEnabled ? () => media(action) : null;
          final label = mediaLabel(l10n, action);
          return isMain
              ? IconButton.filled(
                  tooltip: label,
                  iconSize: 32,
                  style: IconButton.styleFrom(minimumSize: const Size(64, 64)),
                  onPressed: onPressed,
                  icon: Icon(icon),
                )
              : IconButton(
                  tooltip: label,
                  iconSize: 30,
                  style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
                  onPressed: onPressed,
                  icon: Icon(icon),
                );
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 12,
                  children: [
                    button(MediaAction.previous, Icons.skip_previous),
                    button(MediaAction.playPause, Icons.play_arrow, isMain: true),
                    button(MediaAction.next, Icons.skip_next),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      tooltip: isMuted ? l10n.unmute : l10n.mute,
                      isSelected: isMuted,
                      color: isMuted ? scheme.tertiary : null,
                      onPressed: widget.isEnabled ? () => media(MediaAction.toggleMute) : null,
                      icon: Icon(isMuted ? Icons.volume_off : Icons.volume_up_outlined),
                    ),
                    Expanded(
                      child: Semantics(
                        label: l10n.volume,
                        child: Slider(
                          value: volume ?? 0,
                          semanticFormatterCallback: (value) => formatPercent(l10n, value),
                          onChanged: widget.isEnabled && volume != null ? _onVolume : null,
                          onChangeEnd: _onVolumeEnd,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        volume == null ? '–' : formatPercent(l10n, volume),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                        softWrap: false,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
