import 'dart:typed_data';

import 'json.dart';

/// Absolute pointer position on the unreliable `pointer` channel, 9 bytes.
///
/// Positions are fractions of the streamed monitor scaled to 0..65535. They are absolute
/// even in trackpad mode, so a lost or reordered packet never shifts the cursor.
class PointerMove {
  const PointerMove({required this.seq, required this.x, required this.y});

  factory PointerMove.fromFraction({required int seq, required double x, required double y}) =>
      PointerMove(seq: seq & 0xFFFFFFFF, x: toWire(x), y: toWire(y));

  factory PointerMove.decode(Uint8List bytes) {
    if (bytes.length != byteLength || bytes[0] != _moveTag) {
      throw const ProtocolException('bad_pointer');
    }
    final data = ByteData.sublistView(bytes);
    return PointerMove(seq: data.getUint32(1), x: data.getUint16(5), y: data.getUint16(7));
  }

  static const int byteLength = 9;
  static const int _moveTag = 1;
  static const int maxCoordinate = 65535;

  static int toWire(double fraction) => (fraction.clamp(0.0, 1.0) * maxCoordinate).round();

  final int seq;
  final int x;
  final int y;

  double get fractionX => x / maxCoordinate;
  double get fractionY => y / maxCoordinate;

  Uint8List encode() {
    final data = ByteData(byteLength)
      ..setUint8(0, _moveTag)
      ..setUint32(1, seq)
      ..setUint16(5, x)
      ..setUint16(7, y);
    return data.buffer.asUint8List();
  }
}

/// Drops packets that arrive after a newer one. Survives 32-bit wraparound.
class SequenceFilter {
  int? _last;

  bool accept(int seq) {
    final last = _last;
    if (last != null) {
      final distance = (seq - last) & 0xFFFFFFFF;
      if (distance == 0 || distance > 0x7FFFFFFF) return false;
    }
    _last = seq;
    return true;
  }

  void reset() => _last = null;
}
