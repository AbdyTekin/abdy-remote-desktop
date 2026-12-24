import 'dart:math' as math;

import 'package:ard_protocol/ard_protocol.dart' show CursorShape;
import 'package:material_ui/material_ui.dart';

import '../../session/remote_cursor.dart';
import '../../widgets/laptop_art.dart';
import 'session_desk.dart';

/// Draws the remote mouse pointer. It isn't part of the video, so it follows the finger
/// without any delay.
class CursorPainter extends CustomPainter {
  CursorPainter({required this.cursor, required this.viewport})
    : super(repaint: Listenable.merge([cursor, viewport]));

  static const double _height = 21;

  final RemoteCursor cursor;
  final ViewportController viewport;

  @override
  void paint(Canvas canvas, Size size) {
    if (!cursor.visible) return;
    final view = viewport.value;
    if (view.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final position = view.toView(cursor.position);
    canvas.translate(position.dx, position.dy);
    _draw(canvas, cursor.shape);
    canvas.restore();
  }

  static void _draw(Canvas canvas, CursorShape shape) {
    switch (shape) {
      case CursorShape.arrow:
        _filled(canvas, arrowPath(_height));
      case CursorShape.text:
        _outlined(canvas, _textPath());
      case CursorShape.hand:
        _filled(canvas, _handPath());
      case CursorShape.wait:
        _wait(canvas);
      case CursorShape.cross:
        _outlined(canvas, _crossPath());
      case CursorShape.resizeH:
        _outlined(canvas, _arrows(0));
      case CursorShape.resizeV:
        _outlined(canvas, _arrows(math.pi / 2));
      case CursorShape.resizeNwse:
        _outlined(canvas, _arrows(math.pi / 4));
      case CursorShape.resizeNesw:
        _outlined(canvas, _arrows(-math.pi / 4));
      case CursorShape.move:
        _outlined(canvas, _arrows(0)..addPath(_arrows(math.pi / 2), Offset.zero));
      case CursorShape.no:
        _outlined(
          canvas,
          Path()
            ..addOval(Rect.fromCircle(center: Offset.zero, radius: 9))
            ..moveTo(-6.4, -6.4)
            ..lineTo(6.4, 6.4),
        );
    }
  }

  // White with a dark edge stays visible on any desktop.

  static void _filled(Canvas canvas, Path path) {
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(path, Paint()..color = Colors.white);
  }

  static void _outlined(Canvas canvas, Path path) {
    Paint pen(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(path, pen(Colors.black, 4))
      ..drawPath(path, pen(Colors.white, 1.8));
  }

  static Path _textPath() => Path()
    ..moveTo(-3.5, -9)
    ..quadraticBezierTo(0, -9, 0, -7)
    ..quadraticBezierTo(0, -9, 3.5, -9)
    ..moveTo(0, -7)
    ..lineTo(0, 7)
    ..moveTo(-3.5, 9)
    ..quadraticBezierTo(0, 9, 0, 7)
    ..quadraticBezierTo(0, 9, 3.5, 9);

  static Path _crossPath() => Path()
    ..moveTo(-9, 0)
    ..lineTo(9, 0)
    ..moveTo(0, -9)
    ..lineTo(0, 9);

  static Path _arrows(double angle) {
    final path = Path()
      ..moveTo(-9, 0)
      ..lineTo(9, 0)
      ..moveTo(-5.5, -3.5)
      ..lineTo(-9, 0)
      ..lineTo(-5.5, 3.5)
      ..moveTo(5.5, -3.5)
      ..lineTo(9, 0)
      ..lineTo(5.5, 3.5);
    return path.transform(Matrix4.rotationZ(angle).storage);
  }

  /// A pointing hand with its fingertip at the origin.
  static Path _handPath() {
    RRect finger(double left, double top, double bottom) =>
        RRect.fromLTRBR(left, top, left + 3.6, bottom, const Radius.circular(1.8));
    final palm = Path()..addRRect(RRect.fromLTRBR(-1.8, 9, 12.6, 20, const Radius.circular(4)));
    var hand = Path.combine(PathOperation.union, palm, Path()..addRRect(finger(-1.8, 0, 14)));
    for (final (left, top) in [(1.8, 6.4), (5.4, 7.0), (9.0, 8.0)]) {
      hand = Path.combine(PathOperation.union, hand, Path()..addRRect(finger(left, top, 14)));
    }
    final thumb = Path()
      ..addPolygon(const [
        Offset(-1.8, 13),
        Offset(-5.4, 10),
        Offset(-7, 11.8),
        Offset(-1.2, 18.6),
      ], true);
    return Path.combine(PathOperation.union, hand, thumb);
  }

  static void _wait(Canvas canvas) {
    canvas
      ..drawCircle(
        Offset.zero,
        8,
        Paint()
          ..color = Colors.black54
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      )
      ..drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 8),
        -math.pi / 2,
        math.pi * 1.4,
        false,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(CursorPainter old) => old.cursor != cursor || old.viewport != viewport;
}
