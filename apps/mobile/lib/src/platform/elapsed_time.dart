import 'dart:ffi';

/// Time since the phone was started, including deep sleep.
///
/// The app lock measures with it. The wall clock can be set back by whoever holds the phone,
/// and Dart's [Stopwatch] stands still while the phone sleeps.
Duration elapsedSinceBoot() {
  final time = Struct.create<_TimeSpec>();
  final result = _clockGetTime(_clockBootTime, time.address);
  if (result != 0) throw StateError('clock_gettime failed');
  return Duration(seconds: time.seconds, microseconds: time.nanoseconds ~/ 1000);
}

/// CLOCK_BOOTTIME of Linux, the source of Android's SystemClock.elapsedRealtime().
const int _clockBootTime = 7;

final class _TimeSpec extends Struct {
  @Long()
  external int seconds;
  @Long()
  external int nanoseconds;
}

@Native<Int Function(Int, Pointer<_TimeSpec>)>(symbol: 'clock_gettime', isLeaf: true)
external int _clockGetTime(int clock, Pointer<_TimeSpec> time);
