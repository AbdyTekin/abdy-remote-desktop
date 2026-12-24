import 'package:ard_mobile/src/session/peer_link.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Stands in for the video stream: a drawn Windows-like desktop with an editor that shows
/// what is typed. Nothing in it is a real screen, so screenshots can be published.
class DesktopVideo extends ChangeNotifier implements RemoteVideo {
  DesktopVideo(this._monitor);

  MonitorInfo _monitor;
  final ValueNotifier<Size?> _size = ValueNotifier(null);
  String _text = 'Toplantı notları\n\n• Sunum çarşamba günü\n• Rapor taslağı hazır\n• ';

  MonitorInfo get monitor => _monitor;

  set monitor(MonitorInfo monitor) {
    _monitor = monitor;
    _size.value = Size(monitor.width.toDouble(), monitor.height.toDouble());
    notifyListeners();
  }

  String get text => _text;

  void start() => _size.value = Size(_monitor.width.toDouble(), _monitor.height.toDouble());

  /// Types into the editor, so that the keyboard can be tried without a PC.
  void onMessage(ControlMessage message) {
    switch (message) {
      case TextInput(text: final typed):
        _text += typed;
      case KeyCombo(keys: [RemoteKey.enter]):
        _text += '\n';
      case KeyCombo(keys: [RemoteKey.backspace]) when _text.isNotEmpty:
        _text = _text.characters.skipLast(1).toString();
      default:
        return;
    }
    notifyListeners();
  }

  @override
  ValueListenable<Size?> get size => _size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _DesktopPainter(this), child: const SizedBox.expand());
}

class _DesktopPainter extends CustomPainter {
  _DesktopPainter(this.video) : super(repaint: video);

  final DesktopVideo video;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn for a height of 1000 and scaled, like a real picture.
    final unit = size.height / 1000;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(unit);
    final width = size.width / unit;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, 1000),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D4E6B), Color(0xFF2F7F8A), Color(0xFFE2B07A)],
        ).createShader(Rect.fromLTWH(0, 0, width, 1000)),
    );
    canvas
      ..drawCircle(Offset(width * 0.8, 300), 120, Paint()..color = const Color(0x55FFF1D6))
      ..drawPath(
        Path()
          ..moveTo(0, 820)
          ..quadraticBezierTo(width * 0.25, 640, width * 0.5, 780)
          ..quadraticBezierTo(width * 0.75, 900, width, 700)
          ..lineTo(width, 1000)
          ..lineTo(0, 1000)
          ..close(),
        Paint()..color = const Color(0xAA15394B),
      );
    _icons(canvas);
    _files(canvas, Rect.fromLTWH(width * 0.5, 120, width * 0.44, 520));
    _editor(canvas, Rect.fromLTWH(width * 0.12, 210, width * 0.5, 610));
    _taskbar(canvas, width);
    canvas.restore();
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double size = 24,
    Color color = const Color(0xFF1E1E1E),
    double maxWidth = 900,
    FontWeight weight = FontWeight.w400,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, color: color, height: 1.45, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    painter
      ..paint(canvas, at)
      ..dispose();
  }

  void _icons(Canvas canvas) {
    for (final (index, (label, color)) in const [
      ('Bu bilgisayar', Color(0xFF9CC3F5)),
      ('Projeler', Color(0xFFF3C35B)),
      ('Geri dönüşüm', Color(0xFFD8E4E0)),
    ].indexed) {
      final top = 40.0 + index * 140;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(48, top, 64, 56), const Radius.circular(8)),
        Paint()..color = color,
      );
      _text(canvas, label, Offset(24, top + 62), size: 19, color: Colors.white);
    }
  }

  void _window(Canvas canvas, Rect rect, String title, Color bar) {
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    canvas
      ..drawShadow(Path()..addRRect(shape), Colors.black, 18, false)
      ..drawRRect(shape, Paint()..color = const Color(0xFFFBFBFA))
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(rect.left, rect.top, rect.width, 48),
          topLeft: const Radius.circular(12),
          topRight: const Radius.circular(12),
        ),
        Paint()..color = bar,
      );
    _text(canvas, title, rect.topLeft + const Offset(18, 6), size: 21);
    final pen = Paint()
      ..color = const Color(0xFF333333)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final x = rect.right - 32;
    final y = rect.top + 24;
    canvas
      ..drawLine(Offset(x - 7, y - 7), Offset(x + 7, y + 7), pen)
      ..drawLine(Offset(x + 7, y - 7), Offset(x - 7, y + 7), pen)
      ..drawRect(Rect.fromCenter(center: Offset(x - 50, y), width: 14, height: 14), pen)
      ..drawLine(Offset(x - 107, y), Offset(x - 93, y), pen);
  }

  void _files(Canvas canvas, Rect rect) {
    _window(canvas, rect, 'Projeler', const Color(0xFFE9EDF2));
    for (var i = 0; i < 8; i++) {
      final x = rect.left + 40 + (i % 4) * ((rect.width - 60) / 4);
      final y = rect.top + 90 + (i ~/ 4) * 190;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 90, 74), const Radius.circular(8)),
        Paint()..color = i < 3 ? const Color(0xFFF3C35B) : const Color(0xFFC9D6E8),
      );
      _text(
        canvas,
        const [
          'Rapor',
          'Sunum',
          'Görseller',
          'plan.xlsx',
          'notlar.txt',
          'özet.pdf',
          'bütçe.xlsx',
          'taslak.docx',
        ][i],
        Offset(x, y + 82),
        size: 19,
      );
    }
  }

  void _editor(Canvas canvas, Rect rect) {
    _window(canvas, rect, 'notlar.txt - Not Defteri', const Color(0xFFDDEAE5));
    _text(canvas, 'Dosya     Düzen     Görünüm', rect.topLeft + const Offset(18, 54), size: 19);
    canvas.drawLine(
      rect.topLeft + const Offset(0, 92),
      rect.topRight + const Offset(0, 92),
      Paint()..color = const Color(0xFFDDDDDD),
    );
    canvas
      ..save()
      ..clipRect(rect.deflate(8));
    _text(
      canvas,
      '${video.text}▏',
      rect.topLeft + const Offset(24, 108),
      size: 26,
      maxWidth: rect.width - 48,
    );
    canvas.restore();
  }

  void _taskbar(Canvas canvas, double width) {
    canvas.drawRect(Rect.fromLTWH(0, 944, width, 56), Paint()..color = const Color(0xF2F1F4F6));
    const colors = [
      Color(0xFF2B7CD3),
      Color(0xFF43524E),
      Color(0xFFF3C35B),
      Color(0xFF0F5E52),
      Color(0xFFC8401B),
    ];
    for (final (index, color) in colors.indexed) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(width / 2 - 140 + index * 58, 955, 34, 34),
          const Radius.circular(8),
        ),
        Paint()..color = color,
      );
    }
    _text(canvas, '14:32', Offset(width - 90, 954), size: 22);
  }

  @override
  bool shouldRepaint(_DesktopPainter oldDelegate) => oldDelegate.video != video;
}
