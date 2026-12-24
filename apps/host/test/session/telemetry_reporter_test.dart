import 'package:ard_host/src/session/telemetry_reporter.dart';
import 'package:ard_host/src/system/native_shell.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const before = SystemSnapshot(
    cpuIdle: 1000,
    cpuTotal: 2000,
    networkId: 1,
    bytesReceived: 5000,
    bytesSent: 100,
  );

  test('computes load and rates from two samples', () {
    final telemetry = TelemetryReporter.describe(
      const SystemSnapshot(
        cpuIdle: 1750,
        cpuTotal: 3000,
        memoryFree: 6,
        memoryTotal: 16,
        networkId: 1,
        bytesReceived: 9000,
        bytesSent: 300,
        batteryLevel: 0.8,
        onAcPower: true,
      ),
      before,
      const Duration(seconds: 2),
    );
    expect(telemetry.cpu, closeTo(0.25, 1e-9));
    expect(telemetry.memoryUsed, 10);
    expect((telemetry.receiveRate, telemetry.sendRate), (2000, 100));
    expect(telemetry.charging, isTrue);
  });

  test('gives no rate when the network changed or a counter started over', () {
    for (final now in const [
      SystemSnapshot(networkId: 2, bytesReceived: 9000, bytesSent: 900),
      SystemSnapshot(networkId: 1, bytesReceived: 10, bytesSent: 10),
    ]) {
      final telemetry = TelemetryReporter.describe(now, before, const Duration(seconds: 1));
      expect((telemetry.receiveRate, telemetry.sendRate), (0, 0));
      expect(telemetry.cpu, 0);
    }
  });
}
