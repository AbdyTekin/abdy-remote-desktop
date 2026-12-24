import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

String candidate(String address, {String type = 'host'}) =>
    'candidate:1 1 udp 2122260223 $address 50000 typ $type generation 0';

void main() {
  test('tailnet and private addresses are allowed', () {
    for (final address in [
      '100.64.0.1',
      '100.127.255.254',
      'fd7a:115c:a1e0::1',
      '192.168.1.5',
      '10.0.2.15',
      '172.16.0.1',
      '172.31.255.1',
      'fd00::1',
      'fe80::1',
      '127.0.0.1',
    ]) {
      expect(isAllowedCandidate(candidate(address)), isTrue, reason: address);
    }
    expect(isAllowedCandidate(''), isTrue);
  });

  test('public, reflexive and relayed candidates are dropped (K-04)', () {
    for (final address in ['8.8.8.8', '100.63.0.1', '100.128.0.1', '172.32.0.1', '2a00::1', 'x']) {
      expect(isAllowedCandidate(candidate(address)), isFalse, reason: address);
    }
    for (final type in ['srflx', 'relay', 'prflx']) {
      expect(isAllowedCandidate(candidate('192.168.1.5', type: type)), isFalse, reason: type);
    }
    expect(isAllowedCandidate('garbage'), isFalse);
  });

  test('TCP candidates are dropped, because nobody listens there', () {
    const tcp = 'candidate:1 1 tcp 1518280447 192.168.1.5 9 typ host tcptype active';
    expect(isAllowedCandidate(tcp), isFalse);
    expect(isAllowedCandidate(tcp.replaceFirst('tcp', 'UDP')), isTrue);
  });

  test('VP9 is preferred in the profile that phones decode in hardware', () {
    final sdp = [
      'v=0',
      'm=audio 9 UDP/TLS/RTP/SAVPF 111',
      'm=video 9 UDP/TLS/RTP/SAVPF 96 97 100 98 99',
      'a=rtpmap:96 VP8/90000',
      'a=rtpmap:97 rtx/90000',
      'a=fmtp:97 apt=96',
      'a=rtpmap:100 VP9/90000',
      'a=fmtp:100 profile-id=2',
      'a=rtpmap:98 VP9/90000',
      'a=fmtp:98 profile-id=0',
      'a=rtpmap:99 H264/90000',
      'm=application 9 UDP/DTLS/SCTP webrtc-datachannel',
      '',
    ].join('\r\n');
    final result = preferVp9(sdp);
    expect(result, contains('m=video 9 UDP/TLS/RTP/SAVPF 98 96 97 100 99\r\n'));
    expect(result.length, sdp.length);
    final without = sdp.replaceAll('VP9', 'VP7');
    expect(preferVp9(without), without);
    expect(preferVp9('v=0'), 'v=0');
  });

  test('descriptions lose only the disallowed candidate lines', () {
    final sdp = [
      'v=0',
      'a=fingerprint:sha-256 AA',
      'a=${candidate('8.8.8.8')}',
      'a=${candidate('192.168.1.5')}',
      '',
    ].join('\r\n');
    final filtered = filterSdp(sdp);
    expect(filtered, contains('192.168.1.5'));
    expect(filtered, contains('fingerprint'));
    expect(filtered, isNot(contains('8.8.8.8')));
    expect(filtered, endsWith('\r\n'));
  });

  test('connection kind', () {
    expect(classifyConnection('192.168.1.2', '192.168.1.3'), ConnectionKind.local);
    expect(classifyConnection('192.168.1.2', '100.100.1.1'), ConnectionKind.tailscale);
    expect(classifyConnection(null, ''), ConnectionKind.unknown);
  });

  test('quality only scales down', () {
    final balanced = QualityProfile.of(QualityMode.balanced);
    expect(balanced.scaleDownFor(1280), 1);
    expect(balanced.scaleDownFor(2560), closeTo(1.333, 0.001));
  });

  test('start bitrate is added to video codecs only', () {
    final sdp = [
      'v=0',
      'm=audio 9 UDP/TLS/RTP/SAVPF 111',
      'a=rtpmap:111 opus/48000/2',
      'a=fmtp:111 minptime=10',
      'm=video 9 UDP/TLS/RTP/SAVPF 96 97 98',
      'a=rtpmap:96 VP8/90000',
      'a=rtpmap:97 rtx/90000',
      'a=fmtp:97 apt=96',
      'a=rtpmap:98 VP9/90000',
      'a=fmtp:98 profile-id=0',
      'm=application 9 UDP/DTLS/SCTP webrtc-datachannel',
      '',
    ];
    final lines = withStartBitrate(sdp.join('\r\n')).split('\r\n');
    expect(lines.where((l) => l.contains('x-google-start-bitrate')), [
      'a=fmtp:96 x-google-start-bitrate=4000',
      'a=fmtp:98 profile-id=0;x-google-start-bitrate=4000',
    ]);
    expect(lines, containsAll(['a=fmtp:111 minptime=10', 'a=fmtp:97 apt=96', '']));
    expect(withStartBitrate('v=0'), 'v=0');
  });

  test('a description with other line ends is filtered as well', () {
    const lines = [
      'v=0',
      'm=video 9 UDP/TLS/RTP/SAVPF 96',
      'a=rtpmap:96 VP8/90000',
      'a=candidate:1 1 udp 1 8.8.8.8 9 typ host',
      'a=candidate:2 1 udp 1 192.168.1.2 9 typ host',
      '',
    ];
    const kept = [
      'v=0',
      'm=video 9 UDP/TLS/RTP/SAVPF 96',
      'a=rtpmap:96 VP8/90000',
      'a=candidate:2 1 udp 1 192.168.1.2 9 typ host',
      '',
    ];
    for (final end in ['\n', '\r\n']) {
      expect(filterSdp(lines.join(end)), kept.join('\r\n'));
      expect(withStartBitrate(lines.join(end)), contains('x-google-start-bitrate'));
    }
    expect(filterSdp('a=candidate:1 1 udp 1 8.8.8.8 9 typ host\r\nv=0\nb'), 'v=0\r\nb');
  });

  test('plain http is limited to private addresses', () {
    for (final ok in ['https://a.ts.net', 'http://10.0.2.2:8080', 'http://localhost:8080']) {
      expect(isServerUrlAllowed(Uri.parse(ok)), isTrue, reason: ok);
    }
    for (final bad in ['http://a.ts.net', 'http://8.8.8.8', 'ftp://10.0.0.1']) {
      expect(isServerUrlAllowed(Uri.parse(bad)), isFalse, reason: bad);
    }
  });
}
