import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../session/gesture_engine.dart';
import '../../widgets/common.dart';
import 'session_tools.dart';

/// Fingers of a gesture, drawn from above.
enum GestureSketch { tap, doubleTapDrag, longPress, drag, twoTap, twoDrag, pinch, threeTap }

/// What each gesture does in the two modes (U9 in the analysis).
class GestureGuide extends ConsumerStatefulWidget {
  const GestureGuide({super.key});

  @override
  ConsumerState<GestureGuide> createState() => _GestureGuideState();
}

class _GestureGuideState extends ConsumerState<GestureGuide> {
  late PointerMode _mode = ref.read(settingsProvider).pointerMode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isTrackpad = _mode == PointerMode.trackpad;
    final rows = [
      (GestureSketch.tap, l10n.gestureTap, l10n.leftClick),
      if (isTrackpad)
        (GestureSketch.drag, l10n.gestureDrag, l10n.gestureMovesCursor)
      else
        (GestureSketch.drag, l10n.gestureDrag, l10n.gestureScrollsOrPans),
      (GestureSketch.twoTap, l10n.gestureTwoTap, l10n.rightClick),
      if (!isTrackpad) (GestureSketch.longPress, l10n.gestureLongPress, l10n.rightClick),
      (GestureSketch.doubleTapDrag, l10n.gestureTapDrag, l10n.gestureSelects),
      (GestureSketch.twoDrag, l10n.gestureTwoDrag, l10n.gestureScrolls),
      (GestureSketch.pinch, l10n.gesturePinch, l10n.gestureZooms),
      (GestureSketch.threeTap, l10n.gestureThreeTap, l10n.middleClick),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<PointerMode>(
          showSelectedIcon: false,
          segments: [
            for (final mode in PointerMode.values)
              ButtonSegment(
                value: mode,
                icon: Icon(toolIcon(SessionTool.mode, mode)),
                label: Text(modeName(l10n, mode)),
              ),
          ],
          selected: {_mode},
          onSelectionChanged: (selection) => setState(() => _mode = selection.first),
        ),
        const SizedBox(height: 12),
        Text(
          isTrackpad ? l10n.modeTrackpadHelp : l10n.modeTouchHelp,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        for (final (sketch, gesture, effect) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: CustomPaint(
                    size: const Size(56, 48),
                    painter: _SketchPainter(sketch, theme.colorScheme),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(effect, style: theme.textTheme.titleSmall),
                      Text(
                        gesture,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter(this.sketch, this.scheme);

  final GestureSketch sketch;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()..color = scheme.surfaceContainerHigh,
    );
    final centre = size.center(Offset.zero);
    final finger = Paint()..color = scheme.primary;
    final ring = Paint()
      ..color = scheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final trail = Paint()
      ..color = scheme.primary.withValues(alpha: 0.45)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const r = 5.0;
    void dot(double dx, double dy) => canvas.drawCircle(centre + Offset(dx, dy), r, finger);
    void line(Offset from, Offset to) => canvas.drawLine(centre + from, centre + to, trail);
    switch (sketch) {
      case GestureSketch.tap:
        dot(0, 0);
      case GestureSketch.longPress:
        dot(0, 0);
        canvas.drawCircle(centre, 11, ring);
      case GestureSketch.drag:
        line(const Offset(-14, 6), const Offset(10, -5));
        dot(12, -6);
      case GestureSketch.doubleTapDrag:
        canvas.drawCircle(centre + const Offset(-14, 0), 10, ring);
        line(const Offset(-14, 0), const Offset(12, 0));
        dot(-14, 0);
        dot(14, 0);
      case GestureSketch.twoTap:
        dot(-8, 0);
        dot(8, 0);
      case GestureSketch.twoDrag:
        line(const Offset(-8, 10), const Offset(-8, -8));
        line(const Offset(8, 10), const Offset(8, -8));
        dot(-8, -8);
        dot(8, -8);
      case GestureSketch.pinch:
        line(const Offset(-3, 3), const Offset(-13, 11));
        line(const Offset(3, -3), const Offset(13, -11));
        dot(-14, 12);
        dot(14, -12);
      case GestureSketch.threeTap:
        dot(-14, 2);
        dot(0, -3);
        dot(14, 2);
    }
  }

  @override
  bool shouldRepaint(_SketchPainter old) => old.sketch != sketch || old.scheme != scheme;
}

class GestureGuidePage extends StatelessWidget {
  const GestureGuidePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.gestureGuide)),
    body: SafeArea(
      top: false,
      bottom: false,
      child: ListView(
        padding: pagePadding(context, left: 20, top: 8, right: 20, bottom: 32),
        children: const [ReadableWidth(child: GestureGuide())],
      ),
    ),
  );
}

/// Shown once, at the first session.
class GestureGuideSheet extends StatelessWidget {
  const GestureGuideSheet({super.key});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: pagePadding(context, left: 20, top: 0, right: 20, bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.gestureGuide, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        const GestureGuide(),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.understood)),
      ],
    ),
  );
}
