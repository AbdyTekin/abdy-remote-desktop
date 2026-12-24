import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

/// One display in physical pixels of the virtual desktop. Displays left of or above the
/// primary one have negative coordinates.
@immutable
class DisplayMonitor {
  const DisplayMonitor({
    required this.id,
    required this.number,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.primary,
  });

  /// Capture source ID, also used on the wire.
  final String id;

  /// Position in the list, counted from 1, for display names.
  final int number;
  final int left;
  final int top;
  final int width;
  final int height;
  final bool primary;

  int get right => left + width;
  int get bottom => top + height;

  bool contains(int x, int y) => x >= left && x < right && y >= top && y < bottom;

  /// Pixel below a position given as a fraction of this display. The last pixel belongs
  /// to 1.0, so a tap on the far edge stays on this display.
  Point<int> pixelAt(double fractionX, double fractionY) => Point(
    left + (fractionX.clamp(0.0, 1.0) * (width - 1)).round(),
    top + (fractionY.clamp(0.0, 1.0) * (height - 1)).round(),
  );

  /// Reverse of [pixelAt], clamped to the display.
  Point<double> fractionAt(int x, int y) => Point(
    width <= 1 ? 0 : ((x - left) / (width - 1)).clamp(0.0, 1.0),
    height <= 1 ? 0 : ((y - top) / (height - 1)).clamp(0.0, 1.0),
  );

  MonitorInfo toInfo(String name) =>
      MonitorInfo(id: id, name: name, width: width, height: height, primary: primary);

  @override
  bool operator ==(Object other) =>
      other is DisplayMonitor &&
      other.id == id &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height &&
      other.primary == primary;

  @override
  int get hashCode => Object.hash(id, left, top, width, height, primary);
}

/// Bounding box of all displays, the coordinate system of `SendInput`.
@immutable
class VirtualDesktop {
  const VirtualDesktop({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  factory VirtualDesktop.around(Iterable<DisplayMonitor> monitors) {
    final left = monitors.map((m) => m.left).reduce(min);
    final top = monitors.map((m) => m.top).reduce(min);
    return VirtualDesktop(
      left: left,
      top: top,
      width: monitors.map((m) => m.right).reduce(max) - left,
      height: monitors.map((m) => m.bottom).reduce(max) - top,
    );
  }

  final int left;
  final int top;
  final int width;
  final int height;

  /// Converts a pixel to the 0..65535 range of absolute mouse input. Windows converts
  /// back with `value * size / 65536` rounded down, so rounding up hits the exact pixel.
  Point<int> normalize(Point<int> pixel) =>
      Point(_normalize(pixel.x - left, width), _normalize(pixel.y - top, height));

  static int _normalize(int offset, int size) =>
      ((offset * 65536 + size - 1) ~/ size).clamp(0, 65535);
}

/// Lists the displays that can be streamed.
abstract interface class MonitorSource {
  List<DisplayMonitor> monitors();
}

/// The display to stream: the requested one, else the primary one.
DisplayMonitor? chooseMonitor(List<DisplayMonitor> monitors, String? requestedId) =>
    monitors.where((m) => m.id == requestedId).firstOrNull ??
    monitors.where((m) => m.primary).firstOrNull ??
    monitors.firstOrNull;
