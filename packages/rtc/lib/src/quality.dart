import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';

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
