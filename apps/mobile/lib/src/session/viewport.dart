import 'dart:math' as math;
import 'dart:ui';

/// Where the remote picture is inside the space it is shown in (FR-11).
///
/// Immutable and free of widgets: positions are logical pixels relative to the top left of
/// the view, remote positions are fractions of the streamed monitor, as in the protocol.
class RemoteViewport {
  const RemoteViewport({
    required this.view,
    required this.content,
    this.zoom = 1,
    this.offset = Offset.zero,
    this.baseScale,
    this.region = fullRegion,
  });

  static const Rect fullRegion = Rect.fromLTRB(0, 0, 1, 1);

  static const double maxZoom = 4;

  /// Size of the area the picture may use.
  final Size view;

  /// Size of the remote monitor in its own pixels.
  final Size content;

  /// 1 shows the whole region (or fills [baseScale]), up to [maxZoom].
  final double zoom;

  /// Top left of the picture when it is larger than the view. Ignored on an axis where the
  /// picture fits, because it is centred there.
  final Offset offset;

  /// Scale to use for zoom 1 instead of fitting the view. While the keyboard is open the
  /// view gets lower, and shrinking the picture with it would make text unreadable.
  final double? baseScale;

  /// Part of the monitor the user has focused on, as fractions. Nothing outside of it can be
  /// seen or reached (FR-26).
  final Rect region;

  bool get isFocused => region != fullRegion;

  /// Size of [region] in remote pixels.
  Size get shownContent => Size(content.width * region.width, content.height * region.height);

  bool get isEmpty => view.isEmpty || content.isEmpty;

  /// Logical pixels per remote pixel at zoom 1.
  double get fitScale {
    if (isEmpty) return 1;
    return baseScale ??
        math.min(view.width / shownContent.width, view.height / shownContent.height);
  }

  double get scale => fitScale * zoom;

  Size get pictureSize => content * scale;

  /// The whole picture in view coordinates; parts of it may lie outside the view.
  Rect get picture {
    final size = pictureSize;
    final part = shownContent * scale;
    // The region is what gets centred and clamped; the rest of the picture hangs around it.
    final hidden = Offset(region.left * size.width, region.top * size.height);
    return Offset(
              _axis(offset.dx + hidden.dx, part.width, view.width),
              _axis(offset.dy + hidden.dy, part.height, view.height),
            ) -
            hidden &
        size;
  }

  /// [region] in view coordinates.
  Rect get shown {
    final rect = picture;
    return Rect.fromLTRB(
      rect.left + region.left * rect.width,
      rect.top + region.top * rect.height,
      rect.left + region.right * rect.width,
      rect.top + region.bottom * rect.height,
    );
  }

  /// The part of the picture that can be seen.
  Rect get visible => shown.intersect(Offset.zero & view);

  bool get isZoomed {
    final part = shownContent * scale;
    return part.width > view.width + 0.5 || part.height > view.height + 0.5;
  }

  static double _axis(double offset, double size, double view) =>
      size <= view ? (view - size) / 2 : offset.clamp(view - size, 0.0);

  Offset toFraction(Offset position) {
    final rect = picture;
    if (rect.isEmpty) return const Offset(0.5, 0.5);
    return Offset(
      ((position.dx - rect.left) / rect.width).clamp(region.left, region.right),
      ((position.dy - rect.top) / rect.height).clamp(region.top, region.bottom),
    );
  }

  Offset toView(Offset fraction) {
    final rect = picture;
    return Offset(rect.left + fraction.dx * rect.width, rect.top + fraction.dy * rect.height);
  }

  RemoteViewport resized({Size? view, Size? content, double? baseScale}) => _with(
    view: view ?? this.view,
    content: content ?? this.content,
    baseScale: baseScale,
    zoom: zoom,
    offset: offset,
  );

  /// Shows only [region] from now on, as large as the view allows.
  RemoteViewport focusedOn(Rect region) =>
      RemoteViewport(view: view, content: content, region: region);

  /// Zooms by [factor] and keeps the remote point under [focal] where it is.
  RemoteViewport zoomedBy(double factor, Offset focal) {
    if (isEmpty) return this;
    final next = (zoom * factor).clamp(1.0, maxZoom);
    final before = picture;
    final ratio = next / zoom;
    return _with(zoom: next, offset: focal - (focal - before.topLeft) * ratio);
  }

  RemoteViewport pannedBy(Offset delta) => _with(offset: picture.topLeft + delta);

  /// Moves just enough to keep [fraction] at least [margin] away from the edges, so that the
  /// cursor never leaves the visible part (FR-11).
  RemoteViewport following(Offset fraction, {double margin = 48}) {
    if (!isZoomed) return this;
    final point = toView(fraction);
    double shift(double position, double extent) {
      final edge = math.min(margin, extent / 3);
      if (position < edge) return edge - position;
      if (position > extent - edge) return extent - edge - position;
      return 0;
    }

    final delta = Offset(shift(point.dx, view.width), shift(point.dy, view.height));
    return delta == Offset.zero ? this : pannedBy(delta);
  }

  RemoteViewport _with({
    Size? view,
    Size? content,
    double? zoom,
    Offset? offset,
    double? baseScale,
  }) {
    final next = RemoteViewport(
      view: view ?? this.view,
      content: content ?? this.content,
      zoom: zoom ?? this.zoom,
      offset: offset ?? this.offset,
      baseScale: view == null ? this.baseScale : baseScale,
      region: region,
    );
    // Stores the clamped position; otherwise dragging past an edge would have to be undone
    // before the picture moves again.
    return RemoteViewport(
      view: next.view,
      content: next.content,
      zoom: next.zoom,
      offset: next.isEmpty ? next.offset : next.picture.topLeft,
      baseScale: next.baseScale,
      region: region,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RemoteViewport &&
      other.view == view &&
      other.content == content &&
      other.zoom == zoom &&
      other.offset == offset &&
      other.baseScale == baseScale &&
      other.region == region;

  @override
  int get hashCode => Object.hash(view, content, zoom, offset, baseScale, region);
}
