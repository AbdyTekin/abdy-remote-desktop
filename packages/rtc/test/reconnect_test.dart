import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

void main() {
  const connected = RTCPeerConnectionState.RTCPeerConnectionStateConnected;

  test('a restart that did not interrupt the connection ends the search', () {
    expect(stateAfterAnswer(LinkState.reconnecting, connected), LinkState.connected);
  });

  test('a path that is still broken keeps the search going', () {
    for (final state in RTCPeerConnectionState.values.where((state) => state != connected)) {
      expect(stateAfterAnswer(LinkState.reconnecting, state), LinkState.reconnecting);
    }
    expect(stateAfterAnswer(LinkState.reconnecting, null), LinkState.reconnecting);
  });

  test('an offer for new media changes nothing', () {
    for (final state in [LinkState.connecting, LinkState.connected, LinkState.closed]) {
      expect(stateAfterAnswer(state, connected), state);
    }
  });
}
