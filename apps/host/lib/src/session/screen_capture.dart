import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../system/monitors.dart';
import 'session_transport.dart';

/// Opens capture streams through the WebRTC plugin.
abstract final class ScreenCapture {
  /// The cursor is left out: the phone draws it, see [CursorState].
  static Future<MediaStream> openVideo(DisplayMonitor monitor) =>
      _open(monitor, fps: QualityProfile.captureFps, audio: false);

  /// System sound. The plugin only offers it together with a screen capture and stops it
  /// when any screen capture ends, so this stream carries a second, nearly idle one.
  static Future<MediaStream> openAudio(DisplayMonitor monitor) async {
    final stream = await _open(monitor, fps: 1, audio: true);
    if (stream.getAudioTracks().isEmpty) {
      await stream.dispose();
      throw const CaptureException();
    }
    return stream;
  }

  static Future<MediaStream> _open(
    DisplayMonitor monitor, {
    required int fps,
    required bool audio,
  }) async {
    try {
      // The plugin only accepts IDs from its latest list, and displays come and go.
      final sources = await desktopCapturer.getSources(types: [SourceType.Screen]);
      if (!sources.any((source) => source.id == monitor.id)) throw const CaptureException();
      return await navigator.mediaDevices.getDisplayMedia({
        'video': {
          'deviceId': {'exact': monitor.id},
          'mandatory': {'frameRate': fps.toDouble()},
          'cursor': false,
        },
        'audio': audio,
      });
    } on CaptureException {
      rethrow;
    } on Object {
      // The plugin throws strings and platform exceptions, depending on the step.
      throw const CaptureException();
    }
  }
}
