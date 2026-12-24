import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

void main() {
  test('received bytes come from the transport, whatever type the platform uses', () {
    expect(
      LinkStatsReader.receivedBytes([
        StatsReport('t', 'transport', 0, {'bytesReceived': 1200}),
        StatsReport('v', 'inbound-rtp', 0, {'bytesReceived': 900}),
      ]),
      1200,
    );
    expect(
      LinkStatsReader.receivedBytes([
        StatsReport('t', 'transport', 0, {'bytesReceived': '1200'}),
      ]),
      1200,
    );
    expect(LinkStatsReader.receivedBytes([StatsReport('t', 'transport', 0, {})]), isNull);
    expect(LinkStatsReader.receivedBytes(const []), isNull);
  });
}
