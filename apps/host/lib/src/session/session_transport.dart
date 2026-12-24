import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';

import '../system/monitors.dart';

/// Thrown when the desktop can't be captured.
class CaptureException implements Exception {
  const CaptureException();
}

/// Receives what arrives from the phone. The transport never looks inside.
class TransportHandlers {
  const TransportHandlers({
    required this.onControl,
    required this.onPointer,
    required this.onFileMessage,
    required this.onFileChunk,
  });

  final void Function(String text) onControl;
  final void Function(Uint8List bytes) onPointer;
  final void Function(String text) onFileMessage;
  final void Function(Uint8List bytes) onFileChunk;
}

/// The connection of one session together with the media it carries. Behind an interface
/// so that the session logic can be tested without WebRTC and without a desktop.
abstract interface class SessionTransport {
  LinkState get state;
  Stream<LinkState> get states;

  /// Completes when messages can be sent, fails when the link was closed before that.
  Future<void> get ready;

  /// Starts capturing [monitor], or nothing for a data-only session, and calls the phone.
  Future<void> open(DisplayMonitor? monitor);

  Future<void> handleSignal(Envelope envelope);

  Future<void> switchMonitor(DisplayMonitor monitor);
  Future<void> setQuality(QualityMode mode);

  /// Turns system sound on or off. When this throws, the sound is off.
  Future<void> setAudio({required bool enabled});
  bool get isAudioOn;

  /// The server can be reached again after an interruption.
  Future<void> onSignalingBack();

  bool sendControl(ControlMessage message);
  bool sendStats(StatsMessage message);
  bool sendFileMessage(FileMessage message);
  Future<void> sendFileChunk(FileChunk chunk);

  /// Closes the connection and stops every capture.
  Future<void> close();
}

typedef TransportFactory = Future<SessionTransport> Function({
  required String sessionId,
  required TransportHandlers handlers,
  required Future<void> Function(SignalPayload payload) sendSignal,
});
