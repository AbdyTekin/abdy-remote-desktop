import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../system/native_shell.dart';

/// Sends the state of the PC every two seconds while a phone is connected (FR-40).
class TelemetryReporter {
  TelemetryReporter({
    required Future<SystemSnapshot> Function() read,
    required bool Function(Telemetry telemetry) send,
    DateTime Function()? clock,
  }) : _read = read,
       _send = send,
       _clock = clock ?? DateTime.now;

  static const Duration interval = Duration(seconds: 2);

  final Future<SystemSnapshot> Function() _read;
  final bool Function(Telemetry telemetry) _send;
  final DateTime Function() _clock;
  Timer? _timer;
  SystemSnapshot? _previous;
  DateTime? _previousTime;
  bool _stopped = false;

  /// Takes the first sample. Load and data rates are differences between two samples, so
  /// this runs while the connection is still being set up.
  Future<void> prepare() async {
    _previous = await _read();
    _previousTime = _clock();
  }

  Future<void> start() async {
    if (_stopped) return;
    _timer ??= Timer.periodic(interval, (_) => unawaited(report()));
    await report();
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
  }

  Future<void> report() async {
    final now = await _read();
    final time = _clock();
    if (_stopped) return;
    _send(describe(now, _previous, time.difference(_previousTime ?? time)));
    _previous = now;
    _previousTime = time;
  }

  static Telemetry describe(SystemSnapshot now, SystemSnapshot? before, Duration elapsed) {
    final total = before == null ? 0 : now.cpuTotal - before.cpuTotal;
    final idle = before == null ? 0 : now.cpuIdle - before.cpuIdle;
    // Counters of another adapter can't be compared.
    final comparable = before != null && before.networkId == now.networkId;
    int rate(int current, int previous) {
      final milliseconds = elapsed.inMilliseconds;
      if (!comparable || milliseconds <= 0 || current < previous) return 0;
      return (current - previous) * 1000 ~/ milliseconds;
    }

    return Telemetry(
      cpu: total <= 0 ? 0 : (1 - idle / total).clamp(0.0, 1.0),
      memoryUsed: now.memoryTotal - now.memoryFree,
      memoryTotal: now.memoryTotal,
      network: now.network,
      receiveRate: rate(now.bytesReceived, before?.bytesReceived ?? 0),
      sendRate: rate(now.bytesSent, before?.bytesSent ?? 0),
      uptimeSeconds: now.uptime.inSeconds,
      batteryLevel: now.batteryLevel,
      charging: now.batteryLevel != null && now.onAcPower,
      volume: now.volume,
      muted: now.muted,
      diskFree: now.diskFree,
      diskTotal: now.diskTotal,
    );
  }
}
