import 'package:ard_mobile/src/session/session_layout.dart';
import 'package:ard_mobile/src/session/viewport.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const fitted = RemoteViewport(view: Size(800, 400), content: Size(1600, 1000));

  group('RemoteViewport', () {
    test('centres the whole picture', () {
      expect(fitted.picture, const Rect.fromLTWH(80, 0, 640, 400));
      expect(fitted.isZoomed, isFalse);
    });

    test('positions survive the way to the PC and back', () {
      final view = fitted.zoomedBy(2.5, const Offset(300, 120));
      for (final fraction in const [Offset(0.3, 0.3), Offset(0.42, 0.25), Offset(0.35, 0.31)]) {
        final back = view.toFraction(view.toView(fraction));
        expect(back.dx, closeTo(fraction.dx, 1e-9));
        expect(back.dy, closeTo(fraction.dy, 1e-9));
      }
    });

    test('a touch on the black border is the nearest edge', () {
      expect(fitted.toFraction(const Offset(10, 200)), const Offset(0, 0.5));
      expect(fitted.toFraction(const Offset(790, 900)), const Offset(1, 1));
    });

    test('zooming keeps the point under the fingers', () {
      const focal = Offset(500, 250);
      final before = fitted.toFraction(focal);
      final after = fitted.zoomedBy(2, focal).toFraction(focal);
      expect(after.dx, closeTo(before.dx, 1e-9));
      expect(after.dy, closeTo(before.dy, 1e-9));
    });

    test('zoom stays between 1 and 4', () {
      expect(fitted.zoomedBy(100, Offset.zero).zoom, 4);
      expect(fitted.zoomedBy(3, Offset.zero).zoomedBy(0.01, Offset.zero).picture, fitted.picture);
    });

    test('panning stops at the edges and starts again at once', () {
      final zoomed = fitted.zoomedBy(2, const Offset(400, 200));
      final far = zoomed.pannedBy(const Offset(9999, 9999));
      expect(far.picture.topLeft, Offset.zero);
      expect(far.pannedBy(const Offset(-10, -10)).picture.topLeft, const Offset(-10, -10));
    });

    test('follows the cursor only as far as needed', () {
      final zoomed = fitted.zoomedBy(3, const Offset(400, 200));
      expect(zoomed.following(const Offset(0.5, 0.5)), zoomed);
      final moved = zoomed.following(const Offset(0.95, 0.9));
      final cursor = moved.toView(const Offset(0.95, 0.9));
      expect(const Rect.fromLTWH(0, 0, 800, 400).contains(cursor), isTrue);
      expect(moved.following(const Offset(0.95, 0.9)), moved);
    });

    test('the keyboard lowers the view without shrinking the picture', () {
      final typing = fitted
          .resized(view: const Size(640, 150), baseScale: fitted.fitScale)
          .following(const Offset(0.5, 0.9));
      expect(typing.pictureSize, fitted.pictureSize);
      final cursor = typing.toView(const Offset(0.5, 0.9));
      expect(cursor.dy, inInclusiveRange(0, 150));
      expect(typing.resized(view: const Size(800, 400)).picture, fitted.picture);
    });

    test('a focused region fills the view and nothing around it can be reached', () {
      const region = Rect.fromLTRB(0.5, 0.25, 1, 0.75);
      final focused = const RemoteViewport(
        view: Size(800, 500),
        content: Size(1600, 1000),
      ).focusedOn(region);
      expect(focused.shown, const Rect.fromLTRB(0, 0, 800, 500));
      expect(focused.isZoomed, isFalse);
      expect(focused.toFraction(const Offset(-50, -50)), region.topLeft);
      expect(focused.toFraction(const Offset(900, 900)), region.bottomRight);
      expect(focused.toFraction(const Offset(400, 250)), region.center);
      // Panning can't uncover the rest, zoomed in or not.
      expect(focused.pannedBy(const Offset(300, 300)).shown, focused.shown);
      final zoomed = focused.zoomedBy(2, const Offset(400, 250)).pannedBy(const Offset(9999, 9999));
      expect(zoomed.shown.topLeft, Offset.zero);
      expect(zoomed.toFraction(Offset.zero), region.topLeft);
      expect(zoomed.zoomedBy(0.01, Offset.zero).shown, focused.shown);
    });

    test('an empty view does not divide by zero', () {
      const empty = RemoteViewport(view: Size.zero, content: Size.zero);
      expect(empty.toFraction(const Offset(5, 5)), const Offset(0.5, 0.5));
      expect(empty.zoomedBy(2, Offset.zero), empty);
    });
  });

  group('SessionLayout', () {
    test('a 16:10 desktop on a 20:9 phone leaves room for controls on both sides', () {
      const size = Size(914, 411);
      final layout = SessionLayout.compute(size: size, content: const Size(2560, 1600));
      expect(layout.visibleShare(size), greaterThan(0.70));
      expect(layout.left!.overlaps(layout.picture), isFalse);
      expect(layout.right!.overlaps(layout.picture), isFalse);
      expect(layout.left!.width, greaterThanOrEqualTo(SessionLayout.minRail));
    });

    test('16:9 still has room for one column', () {
      final layout = SessionLayout.compute(
        size: const Size(914, 411),
        content: const Size(1920, 1080),
      );
      expect(layout.left, isNotNull);
      expect(layout.right, isNotNull);
      expect(SessionLayout.columnsFor(layout.left!.width), 1);
    });

    test('a camera cutout moves the picture aside instead of the controls', () {
      final layout = SessionLayout.compute(
        size: const Size(914, 411),
        content: const Size(1920, 1080),
        leftInset: 60,
      );
      expect(layout.left!.left, 60);
      expect(layout.left!.width, greaterThanOrEqualTo(SessionLayout.minRail));
      expect(layout.right!.width, greaterThanOrEqualTo(SessionLayout.minRail));
    });

    test('without a gutter there are no rails', () {
      final layout = SessionLayout.compute(
        size: const Size(914, 411),
        content: const Size(3440, 1440),
      );
      expect(layout.hasGutter, isFalse);
      expect(layout.picture.width, closeTo(914, 0.01));
    });
  });
}
