import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/remote_session.dart';
import 'session_colors.dart';

/// Says why the picture stands still, before the connection counts as broken. Small, lets
/// touches through, and gone with the next picture.
class StallHint extends StatelessWidget {
  const StallHint({required this.session, super.key});

  final RemoteSession session;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder(
      valueListenable: session.isStalled,
      builder: (context, isStalled, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: isStalled ? const _Pill() : const SizedBox.shrink(),
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill();

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SessionColors.background.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 14, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox.square(
                dimension: 12,
                child: CircularProgressIndicator(strokeWidth: 2, color: SessionColors.warm),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  context.l10n.connectionWaiting,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                  style: const TextStyle(color: SessionColors.text, fontSize: 13, height: 1.2),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
