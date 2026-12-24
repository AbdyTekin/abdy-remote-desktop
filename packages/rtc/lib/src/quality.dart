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

/// Puts VP9 first in an answer; the sender uses the first codec both sides have. A phone
/// without VP9 keeps its own order, which begins with VP8.
///
/// VP8 leaves a faint copy of a closed window on a dark, still background for good, and
/// H.264 and AV1 leave blurred text there. VP9 doesn't, is sharper and needs less CPU for a
/// screen (docs/olcumler.md, T-051).
String preferVp9(String sdp) {
  final lines = sdpLines(sdp);
  final video = lines.indexWhere((line) => line.startsWith('m=video '));
  if (video < 0) return sdp;
  final end = lines.indexWhere((line) => line.startsWith('m='), video + 1);
  final section = lines.sublist(video, end < 0 ? lines.length : end);
  final codec = RegExp(r'^a=rtpmap:(\d+) VP9/', caseSensitive: false);
  // Profile 0 is the one that phones decode in hardware; the others have 10 bits or 4:4:4.
  final types = [
    for (final line in section)
      if (codec.firstMatch(line)?.group(1) case final type?
          when !section.any((l) => RegExp('^a=fmtp:$type .*profile-id=[1-9]').hasMatch(l)))
        type,
  ];
  if (types.isEmpty) return sdp;
  final parts = lines[video].split(' ');
  lines[video] = [
    ...parts.take(3),
    ...types,
    ...parts.skip(3).where((type) => !types.contains(type)),
  ].join(' ');
  return lines.join('\r\n');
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
