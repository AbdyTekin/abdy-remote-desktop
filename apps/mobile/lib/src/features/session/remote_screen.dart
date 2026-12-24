import 'package:ard_protocol/ard_protocol.dart' show MouseButton;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../session/gesture_engine.dart';
import 'cursor_painter.dart';
import 'session_desk.dart';

/// The remote picture with the cursor on top. The parent decides about the size and has
/// already told it to [SessionDesk.viewport].
class RemoteScreen extends StatelessWidget {
  const RemoteScreen({required this.desk, super.key});

  final SessionDesk desk;

  @override
  Widget build(BuildContext context) {
    final video = desk.session.video;
    return Semantics(
      label: context.l10n.remoteScreen,
      child: ClipRect(
        clipper: _ShownClipper(desk.viewport),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (video != null)
              AnimatedBuilder(
                animation: desk.viewport,
                builder: (context, child) => CustomSingleChildLayout(
                  delegate: _PictureLayout(desk.viewport.value.picture),
                  child: child,
                ),
                child: RepaintBoundary(child: video.build(context)),
              ),
            RepaintBoundary(
              child: CustomPaint(
                painter: CursorPainter(cursor: desk.session.cursor, viewport: desk.viewport),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hides what lies outside the region the user has focused on.
class _ShownClipper extends CustomClipper<Rect> {
  _ShownClipper(this.viewport) : super(reclip: viewport);

  final ViewportController viewport;

  @override
  Rect getClip(Size size) => viewport.value.isFocused ? viewport.value.visible : Offset.zero & size;

  @override
  bool shouldReclip(_ShownClipper oldClipper) => oldClipper.viewport != viewport;
}

class _PictureLayout extends SingleChildLayoutDelegate {
  const _PictureLayout(this.picture);

  final Rect picture;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(picture.size);

  @override
  Offset getPositionForChild(Size size, Size childSize) => picture.topLeft;

  @override
  bool shouldRelayout(_PictureLayout oldDelegate) => oldDelegate.picture != picture;
}

/// Feeds touches and a connected mouse into the session (FR-21, FR-25).
class GestureSurface extends StatefulWidget {
  const GestureSurface({
    required this.desk,
    required this.child,
    this.pictureOffset = Offset.zero,
    this.isDetached = false,
    super.key,
  });

  final SessionDesk desk;
  final Widget child;

  /// Position of the picture's view inside this surface.
  final Offset pictureOffset;

  /// True for the trackpad below the picture. Its positions mean nothing on the picture, so
  /// a pinch there zooms around the cursor.
  final bool isDetached;

  @override
  State<GestureSurface> createState() => _GestureSurfaceState();
}

class _GestureSurfaceState extends State<GestureSurface> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _tick());

  /// Continues the clock of the last touch event, whose origin Flutter doesn't document.
  final Stopwatch _sinceEvent = Stopwatch()..start();
  int _eventTime = 0;
  int _mouseButtons = 0;

  SessionDesk get _desk => widget.desk;

  @override
  void dispose() {
    _desk.run(_desk.engine.cancel());
    _ticker.dispose();
    super.dispose();
  }

  int _timeOf(PointerEvent event) {
    _sinceEvent.reset();
    return _eventTime = event.timeStamp.inMilliseconds;
  }

  void _tick() {
    final deadline = _desk.engine.nextDeadline;
    final now = _eventTime + _sinceEvent.elapsedMilliseconds;
    if (deadline != null && now >= deadline) _run(_desk.engine.tick(now));
    _updateTicker();
  }

  void _updateTicker() {
    final isNeeded = _desk.engine.nextDeadline != null;
    if (isNeeded == _ticker.isActive) return;
    isNeeded ? _ticker.start() : _ticker.stop();
  }

  void _run(List<GestureAction> actions) {
    if (!widget.isDetached) return _desk.run(actions);
    final focal = _desk.viewport.value.toView(_desk.session.cursor.position);
    _desk.run([
      for (final action in actions)
        action is ZoomView
            ? ZoomView(factor: action.factor, focal: focal, pan: action.pan)
            : action,
    ]);
  }

  Offset _positionOf(PointerEvent event) => event.localPosition - widget.pictureOffset;

  static bool _isMouse(PointerEvent event) =>
      event.kind == PointerDeviceKind.mouse || event.kind == PointerDeviceKind.trackpad;

  void _onDown(PointerDownEvent event) {
    if (_isMouse(event)) return _onMouse(event);
    _run(_desk.engine.down(event.pointer, _positionOf(event), _timeOf(event)));
    _updateTicker();
  }

  void _onMove(PointerMoveEvent event) {
    if (_isMouse(event)) return _onMouse(event);
    _run(_desk.engine.move(event.pointer, _positionOf(event), _timeOf(event)));
  }

  void _onUp(PointerUpEvent event) {
    if (_isMouse(event)) return _onMouse(event);
    _run(_desk.engine.up(event.pointer, _positionOf(event), _timeOf(event)));
    _updateTicker();
  }

  /// A real mouse is exact, so it goes past the gesture engine.
  void _onMouse(PointerEvent event) {
    final session = _desk.session;
    session.moveCursorTo(_desk.viewport.value.toFraction(_positionOf(event)));
    final buttons = event is PointerUpEvent || event is PointerCancelEvent ? 0 : event.buttons;
    final changed = buttons ^ _mouseButtons;
    _mouseButtons = buttons;
    for (final (bit, button) in const [
      (kPrimaryMouseButton, MouseButton.left),
      (kSecondaryMouseButton, MouseButton.right),
      (kMiddleMouseButton, MouseButton.middle),
    ]) {
      if (changed & bit != 0) session.button(button, down: buttons & bit != 0);
    }
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    const pixelsPerNotch = 64;
    _desk.session.scroll(
      event.scrollDelta.dx / pixelsPerNotch,
      -event.scrollDelta.dy / pixelsPerNotch,
    );
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    // The remote cursor is drawn already; a second one would trail behind it.
    cursor: SystemMouseCursors.none,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: (event) {
        if (_isMouse(event)) return _onMouse(event);
        _run(_desk.engine.cancel());
        _updateTicker();
      },
      onPointerHover: _onMouse,
      onPointerSignal: _onSignal,
      child: widget.child,
    ),
  );
}
