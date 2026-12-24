import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Line drawing of the PC with the logo's cursor on its screen. The screen is lit while the
/// PC is online, so the state can be seen before anything is read.
class LaptopArt extends StatelessWidget {
  const LaptopArt({required this.isOn, this.width = 120, super.key});

  final bool isOn;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isOn ? 1 : 0),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        builder: (_, light, _) => CustomPaint(
          size: Size(width, width * 0.68),
          painter: _LaptopPainter(
            light: light,
            line: Color.lerp(scheme.outline, scheme.primary, light)!,
            screen: Color.lerp(scheme.surfaceContainerHigh, scheme.primary, light)!,
            cursor: Color.lerp(scheme.outline, scheme.onPrimary, light)!,
          ),
        ),
      ),
    );
  }
}

class _LaptopPainter extends CustomPainter {
  const _LaptopPainter({
    required this.light,
    required this.line,
    required this.screen,
    required this.cursor,
  });

  final double light;
  final Color line;
  final Color screen;
  final Color cursor;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 120;
    final lid = RRect.fromRectAndRadius(
      Rect.fromLTWH(14 * unit, 2 * unit, 92 * unit, 62 * unit),
      Radius.circular(8 * unit),
    );
    canvas.drawRRect(lid, Paint()..color = screen);
    final base = Path()
      ..moveTo(4 * unit, 70 * unit)
      ..lineTo(116 * unit, 70 * unit)
      ..quadraticBezierTo(114 * unit, 78 * unit, 104 * unit, 78 * unit)
      ..lineTo(16 * unit, 78 * unit)
      ..quadraticBezierTo(6 * unit, 78 * unit, 4 * unit, 70 * unit)
      ..close();
    canvas.drawPath(base, Paint()..color = line);
    // Windows on the desktop, drawn as quiet blocks.
    final block = Paint()..color = cursor.withValues(alpha: 0.18 + 0.1 * light);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(22 * unit, 11 * unit, 40 * unit, 26 * unit),
          Radius.circular(3 * unit),
        ),
        block,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(22 * unit, 55 * unit, 76 * unit, 3 * unit),
          Radius.circular(1.5 * unit),
        ),
        block,
      );
    final origin = Offset(66 * unit, 22 * unit);
    canvas.drawPath(arrowPath(24 * unit).shift(origin), Paint()..color = cursor);
  }

  @override
  bool shouldRepaint(_LaptopPainter old) =>
      old.light != light || old.line != line || old.screen != screen || old.cursor != cursor;
}

/// The classic arrow with its tip at the origin.
Path arrowPath(double height) {
  final u = height / 19;
  return Path()
    ..moveTo(0, 0)
    ..lineTo(0, 16.5 * u)
    ..lineTo(3.9 * u, 12.9 * u)
    ..lineTo(6.3 * u, 18.6 * u)
    ..lineTo(9 * u, 17.4 * u)
    ..lineTo(6.6 * u, 11.9 * u)
    ..lineTo(12 * u, 11.9 * u)
    ..close();
}

/// Dot that pulses softly while the PC is online.
class StatusDot extends StatefulWidget {
  const StatusDot({required this.isOnline, this.size = 10, super.key});

  /// Null while unknown.
  final bool? isOnline;
  final double size;

  @override
  State<StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<StatusDot> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(StatusDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  void _update() {
    final animate = widget.isOnline == true && !MediaQuery.disableAnimationsOf(context);
    if (animate == _pulse.isAnimating) return;
    animate ? _pulse.repeat() : _pulse.reset();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final online = widget.isOnline == true;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size * 1.8),
          painter: _DotPainter(
            pulse: _pulse,
            radius: widget.size / 2,
            color: online ? scheme.primary : scheme.outline,
            isFilled: online,
          ),
        ),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter({
    required this.pulse,
    required this.radius,
    required this.color,
    required this.isFilled,
  }) : super(repaint: pulse);

  final Animation<double> pulse;
  final double radius;
  final Color color;

  /// Offline is a ring: the state must not depend on seeing the colour.
  final bool isFilled;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    if (pulse.value > 0) {
      canvas.drawCircle(
        center,
        radius * (1 + 0.8 * math.min(1, pulse.value * 1.6)),
        Paint()..color = color.withValues(alpha: 0.35 * math.max(0, 1 - pulse.value * 1.6)),
      );
    }
    canvas.drawCircle(
      center,
      isFilled ? radius : radius - 1,
      Paint()
        ..color = color
        ..style = isFilled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.color != color || old.isFilled != isFilled;
}
