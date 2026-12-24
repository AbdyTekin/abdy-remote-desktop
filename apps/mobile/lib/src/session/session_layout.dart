import 'dart:math' as math;
import 'dart:ui';

/// Where the picture and the controls go in landscape (FR-20, NFR-04).
///
/// A 16:10 desktop leaves about a quarter of a 20:9 phone empty. The controls live in those
/// two gutters, so they can stay open without covering a single remote pixel.
class SessionLayout {
  const SessionLayout._({required this.picture, required this.left, required this.right});

  /// [size] is the whole screen. [insets] are the parts taken by a camera cutout.
  factory SessionLayout.compute({
    required Size size,
    required Size content,
    double leftInset = 0,
    double rightInset = 0,
  }) {
    final scale = math.min(size.width / content.width, size.height / content.height);
    final picture = content * scale;
    final free = size.width - picture.width;
    // Centred when possible, moved aside when a cutout would eat into one gutter.
    final needLeft = leftInset + minRail;
    final needRight = rightInset + minRail;
    final double left;
    if (free >= needLeft + needRight) {
      left = (free / 2).clamp(needLeft, free - needRight);
    } else if (free >= math.min(needLeft, needRight)) {
      // Only one gutter fits: use the side without the cutout.
      left = leftInset > rightInset ? 0 : free;
    } else {
      left = free / 2;
    }
    final top = (size.height - picture.height) / 2;
    final rect = Offset(left, top) & picture;
    Rect? gutter(double from, double to) =>
        to - from >= minRail - 0.01 ? Rect.fromLTRB(from, 0, to, size.height) : null;
    // A narrow region leaves a lot of room. The controls stay at the edges, near the thumbs.
    final end = size.width - rightInset;
    return SessionLayout._(
      picture: rect,
      left: gutter(leftInset, math.min(rect.left, leftInset + maxRail)),
      right: gutter(math.max(rect.right, end - maxRail), end),
    );
  }

  /// A 48 dp touch target with 4 dp on both sides.
  static const double minRail = 56;

  /// Three columns of keys.
  static const double maxRail = 168;

  final Rect picture;

  /// Empty space beside the picture, or null when it is too narrow for controls.
  final Rect? left;
  final Rect? right;

  bool get hasGutter => left != null || right != null;

  /// Share of the screen that shows the remote desktop.
  double visibleShare(Size size) => picture.width * picture.height / (size.width * size.height);

  /// Number of 52 dp wide key columns that fit into a gutter.
  static int columnsFor(double width) => math.max(1, ((width - 4) / 52).floor()).clamp(1, 3);
}
