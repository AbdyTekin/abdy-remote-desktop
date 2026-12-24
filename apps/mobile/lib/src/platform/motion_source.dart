import 'package:sensors_plus/sensors_plus.dart';

class RotationSample {
  const RotationSample({required this.x, required this.z, required this.micros});

  /// Rotation rates in rad/s around the phone's short axis and the axis through its screen.
  final double x;
  final double z;
  final int micros;
}

/// The gyroscope (FR-30). The stream reports an error on phones without one.
abstract interface class MotionSource {
  Stream<RotationSample> get rotations;
}

class GyroscopeMotionSource implements MotionSource {
  const GyroscopeMotionSource();

  @override
  Stream<RotationSample> get rotations =>
      gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval).map(
        (event) =>
            RotationSample(x: event.x, z: event.z, micros: event.timestamp.microsecondsSinceEpoch),
      );
}
