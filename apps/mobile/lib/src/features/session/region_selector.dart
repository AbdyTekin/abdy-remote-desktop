import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/viewport.dart';
import 'session_colors.dart';
import 'session_desk.dart';

/// Lets the user draw the part of the desktop to focus on (FR-26). Lies exactly over the
/// view of the picture. Dragging draws a new frame, moves it, or pulls one of its corners.
class RegionSelector extends StatefulWidget {
  const RegionSelector({required this.desk, super.key});

  /// Smallest side of a region, as a share of the monitor. More than 4x4 zoom isn't sharp.
  static const double minSide = 0.1;

  final SessionDesk desk;

  @override
  State<RegionSelector> createState() => _RegionSelectorState();
}

class _RegionSelectorState extends State<RegionSelector> {
  static const double _handleReach = 36;

  late Rect _region = widget.desk.regionBefore == RemoteViewport.fullRegion
      ? const Rect.fromLTRB(0.2, 0.2, 0.8, 0.8)
      : widget.desk.regionBefore;

  /// The corner that stays where it is while another one is dragged.
  Offset? _anchor;
  bool _isMoving = false;

  Rect get _picture => widget.desk.viewport.value.picture;

  Offset _toFraction(Offset position) {
    final picture = _picture;
    if (picture.isEmpty) return Offset.zero;
    return Offset(
      ((position.dx - picture.left) / picture.width).clamp(0.0, 1.0),
      ((position.dy - picture.top) / picture.height).clamp(0.0, 1.0),
    );
  }

  Rect _toView(Rect region) {
    final picture = _picture;
    return Rect.fromLTRB(
      picture.left + region.left * picture.width,
      picture.top + region.top * picture.height,
      picture.left + region.right * picture.width,
      picture.top + region.bottom * picture.height,
    );
  }

  void _onStart(DragStartDetails details) {
    final position = details.localPosition;
    final frame = _toView(_region);
    final corners = {
      frame.topLeft: _region.bottomRight,
      frame.topRight: _region.bottomLeft,
      frame.bottomLeft: _region.topRight,
      frame.bottomRight: _region.topLeft,
    };
    final (corner, opposite) = corners.entries
        .map((entry) => (entry.key, entry.value))
        .reduce((a, b) => (a.$1 - position).distance <= (b.$1 - position).distance ? a : b);
    _isMoving = false;
    if ((corner - position).distance <= _handleReach) {
      _anchor = opposite;
    } else if (frame.contains(position)) {
      _isMoving = true;
    } else {
      _anchor = _toFraction(position);
    }
  }

  void _onUpdate(DragUpdateDetails details) {
    if (_isMoving) {
      final picture = _picture;
      if (picture.isEmpty) return;
      setState(() {
        _region = _region.translate(
          (details.delta.dx / picture.width).clamp(-_region.left, 1 - _region.right),
          (details.delta.dy / picture.height).clamp(-_region.top, 1 - _region.bottom),
        );
      });
      return;
    }
    final anchor = _anchor;
    if (anchor != null)
      setState(() => _region = _between(anchor, _toFraction(details.localPosition)));
  }

  /// Frame between two corners, never smaller than allowed and never off the monitor.
  static Rect _between(Offset anchor, Offset corner) {
    (double, double) side(double a, double b) {
      const least = RegionSelector.minSide;
      if ((b - a).abs() >= least) return (math.min(a, b), math.max(a, b));
      final start = (b < a ? a - least : a).clamp(0.0, 1 - least);
      return (start, start + least);
    }

    final (left, right) = side(anchor.dx, corner.dx);
    final (top, bottom) = side(anchor.dy, corner.dy);
    return Rect.fromLTRB(left, top, right, bottom);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final frame = _toView(_region);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The buttons go where the frame is not.
        final isTop = frame.center.dy > constraints.maxHeight / 2;
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _onStart,
              onPanUpdate: _onUpdate,
              child: Semantics(
                label: l10n.regionHint,
                child: CustomPaint(painter: _FramePainter(frame)),
              ),
            ),
            Align(
              alignment: isTop ? Alignment.topCenter : Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton.tonal(
                        onPressed: widget.desk.finishRegion,
                        child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => widget.desk.finishRegion(_region),
                        child: Text(l10n.regionApply),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.frame);

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRect(frame),
        Paint()..color = Colors.black.withValues(alpha: 0.55),
      )
      ..drawRect(
        frame,
        Paint()
          ..color = SessionColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    for (final corner in [frame.topLeft, frame.topRight, frame.bottomLeft, frame.bottomRight]) {
      canvas
        ..drawCircle(corner, 9, Paint()..color = Colors.black)
        ..drawCircle(corner, 7, Paint()..color = SessionColors.accent);
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => oldDelegate.frame != frame;
}
