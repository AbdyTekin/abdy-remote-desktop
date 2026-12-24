import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Tile with one number, its meter and, where it helps, the last minutes as a line.
///
/// The accent only marks the data. When a value is critical the tile adds a symbol and a
/// word, so nothing depends on telling two colours apart.
class GaugeTile extends StatelessWidget {
  const GaugeTile({
    required this.label,
    required this.value,
    required this.fraction,
    this.detail,
    this.history,
    this.icon,
    this.warning,
    this.semantics,
    super.key,
  });

  final String label;
  final String value;

  /// Null for values without an upper limit.
  final double? fraction;
  final String? detail;

  /// Values between 0 and 1, oldest first.
  final List<double>? history;
  final IconData? icon;

  /// Set when the value needs attention, for example "Low battery".
  final String? warning;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = warning == null ? scheme.primary : scheme.tertiary;
    final soft = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    return Semantics(
      label: semantics ?? '$label $value ${detail ?? ''} ${warning ?? ''}',
      excludeSemantics: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(Corners.tile),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: theme.textTheme.headlineSmall),
            ),
            if (history != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                width: double.infinity,
                child: CustomPaint(
                  painter: SparklinePainter(
                    values: history!,
                    line: accent,
                    grid: scheme.outlineVariant,
                  ),
                ),
              ),
            ] else if (fraction != null) ...[
              const SizedBox(height: 10),
              Meter(value: fraction!, color: accent),
            ],
            if (detail != null || warning != null) ...[
              const SizedBox(height: 8),
              if (warning != null)
                Row(
                  children: [
                    Icon(Icons.warning_amber, size: 16, color: scheme.tertiary),
                    const SizedBox(width: 4),
                    Expanded(child: Text(warning!, style: soft)),
                  ],
                )
              else
                Text(detail!, style: soft, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
      ),
    );
  }
}

/// Thin bar on a track; glides to a new value instead of jumping.
class Meter extends StatelessWidget {
  const Meter({required this.value, required this.color, this.height = 8, super.key});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.clamp(0, 1)),
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeOutCubic,
    builder: (context, shown, _) => ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: shown,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Course of the last minutes. The scale is fixed to 0..1, so a quiet PC looks quiet.
class SparklinePainter extends CustomPainter {
  const SparklinePainter({required this.values, required this.line, required this.grid});

  /// Points that fill the width; fewer are drawn from the right, where "now" is.
  static const int capacity = 60;

  final List<double> values;
  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()..color = grid,
    );
    if (values.isEmpty) return;
    const inset = 4.0;
    final step = (size.width - inset) / (capacity - 1);
    final height = size.height - inset * 2;
    final points = [
      for (final (index, value) in values.indexed)
        Offset(
          size.width - inset - (values.length - 1 - index) * step,
          inset + height * (1 - value.clamp(0.0, 1.0)),
        ),
    ];
    if (points.length > 1) {
      final path = Path()..addPolygon(points, false);
      final area = Path.from(path)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      canvas
        ..drawPath(area, Paint()..color = line.withValues(alpha: 0.12))
        ..drawPath(
          path,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        );
    }
    canvas.drawCircle(points.last, 3.5, Paint()..color = line);
  }

  @override
  bool shouldRepaint(SparklinePainter old) =>
      old.values != values || old.line != line || old.grid != grid;
}

/// Scales rates to their own recent maximum, but never so far that noise looks like load.
List<double> normalizeRates(List<int> rates, {int floor = 256 * 1024}) {
  final top = rates.fold(floor, math.max);
  return [for (final rate in rates) rate / top];
}
