import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';

import 'address_filter.dart';

/// Encoder limits of a [QualityMode] (FR-12).
class QualityProfile {
  const QualityProfile({required this.maxWidth, required this.maxFps, required this.maxBitrate});

  factory QualityProfile.of(QualityMode mode) => switch (mode) {
    QualityMode.smooth => const QualityProfile(maxWidth: 1280, maxFps: 60, maxBitrate: 5000000),
    QualityMode.balanced => const QualityProfile(maxWidth: 1920, maxFps: 30, maxBitrate: 10000000),
    QualityMode.sharp => const QualityProfile(maxWidth: 3840, maxFps: 20, maxBitrate: 20000000),
  };

  /// Frame rate the screen is captured at; modes only lower it.
  static const int captureFps = 60;

  final int maxWidth;
  final int maxFps;
  final int maxBitrate;

  double scaleDownFor(int width) => max(1, width / maxWidth);
}

/// Makes the encoder begin at [kilobits] instead of 300 kbit/s. Without it the first ten
/// seconds are too blurry to read text. Congestion control still lowers it when needed.
String withStartBitrate(String sdp, {int kilobits = 4000}) {
  final lines = sdpLines(sdp);
  final video = lines.indexWhere((line) => line.startsWith('m=video '));
  if (video < 0) return sdp;
  var end = lines.indexWhere((line) => line.startsWith('m='), video + 1);
  if (end < 0) end = lines.length;
  final codec = RegExp(r'^a=rtpmap:(\d+) (VP8|VP9|H264|AV1)/', caseSensitive: false);
  final result = <String>[...lines.take(video)];
  final section = lines.sublist(video, end);
  for (final line in section) {
    final payload = codec.firstMatch(line)?.group(1);
    final fmtp = RegExp(r'^a=fmtp:(\d+) ').firstMatch(line)?.group(1);
    final isVideoCodec = section.any((l) => codec.firstMatch(l)?.group(1) == fmtp);
    if (fmtp != null && isVideoCodec) {
      result.add('$line;x-google-start-bitrate=$kilobits');
    } else {
      result.add(line);
      if (payload != null && !section.any((l) => l.startsWith('a=fmtp:$payload '))) {
        result.add('a=fmtp:$payload x-google-start-bitrate=$kilobits');
      }
    }
  }
  return [...result, ...lines.skip(end)].join('\r\n');
}
