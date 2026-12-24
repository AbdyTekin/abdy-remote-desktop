import 'package:ard_ui/ard_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// QR code in dark on light, also in the dark theme, because many cameras can't read an
/// inverted code.
class QrView extends StatefulWidget {
  const QrView({required this.data, required this.label, required this.size, super.key});

  final String data;
  final String label;
  final double size;

  @override
  State<QrView> createState() => _QrViewState();
}

class _QrViewState extends State<QrView> {
  late QrImage _image = _encode();

  QrImage _encode() =>
      QrImage(QrCode.fromData(data: widget.data, errorCorrectLevel: QrErrorCorrectLevel.M));

  @override
  void didUpdateWidget(QrView old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) _image = _encode();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    image: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        // The quiet zone around the code that the standard asks for.
        padding: const EdgeInsets.all(16),
        child: CustomPaint(size: Size.square(widget.size - 32), painter: _QrPainter(_image)),
      ),
    ),
  );
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / image.moduleCount;
    final path = Path();
    for (var row = 0; row < image.moduleCount; row++) {
      for (var column = 0; column < image.moduleCount; column++) {
        if (image.isDark(row, column)) {
          path.addRect(Rect.fromLTWH(column * cell, row * cell, cell, cell));
        }
      }
    }
    // One path, so that no hairlines show between neighboring cells.
    canvas.drawPath(path, Paint()..color = ArdColors.ink);
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}
