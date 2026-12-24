import 'dart:math' as math;
import 'dart:ui' show Offset;

/// Turns gyroscope samples into cursor movement (FR-30).
///
/// The phone is held like a remote control, screen up and pointing at the PC. Turning it
/// around its z axis moves the cursor sideways, tilting it around x moves it up and down.
class AirMouseFilter {
  AirMouseFilter({this.sensitivity = 1});

  /// Below this (rad/s) a hand is only trembling.
  static const double deadZone = 0.025;

  /// Between [deadZone] and this the output fades in, so slow aiming doesn't stutter.
  static const double softZone = 0.09;

  /// Screen widths per radian at sensitivity 1: about 35 degrees cross the whole screen.
  static const double _gain = 1.65;
  static const double _smoothing = 0.55;

  /// Samples slower than this are treated as "the phone is lying still".
  static const double _stillLimit = 0.04;
  static const double _biasRate = 0.02;

  double sensitivity;
  Offset _bias = Offset.zero;
  Offset _smoothed = Offset.zero;
  int? _lastTime;
  bool _held = false;

  bool get isHeld => _held;

  /// Starts moving. Smoothing starts from zero, so nothing from before the press leaks in.
  void press() {
    _held = true;
    _smoothed = Offset.zero;
    _lastTime = null;
  }

  /// Stops at once: whatever the filter still holds is thrown away.
  void release() {
    _held = false;
    _smoothed = Offset.zero;
    _lastTime = null;
  }

  /// [x] and [z] are rotation rates in rad/s, [micros] the sensor's time stamp. Returns the
  /// movement as a fraction of the screen's width in both directions.
  Offset add({required double x, required double z, required int micros}) {
    final last = _lastTime;
    _lastTime = micros;
    if (!x.isFinite || !z.isFinite) return Offset.zero;
    final raw = Offset(-z, -x);
    if (!_held) {
      // Cheap gyroscopes report a small rotation while they rest. It is learned whenever
      // the button is up and the phone is still, never while the user is aiming.
      if ((raw - _bias).distance < _stillLimit) _bias += (raw - _bias) * _biasRate;
      return Offset.zero;
    }
    if (last == null) return Offset.zero;
    // A gap means that samples were lost; assuming constant motion would make a jump.
    final seconds = ((micros - last) / 1e6).clamp(0.0, 0.05);
    final corrected = raw - _bias;
    _smoothed = _smoothed * _smoothing + corrected * (1 - _smoothing);
    final speed = _smoothed.distance;
    if (speed <= deadZone) return Offset.zero;
    final fade = math.min(1, (speed - deadZone) / (softZone - deadZone));
    return _smoothed * (seconds * fade * _gain * sensitivity);
  }
}
