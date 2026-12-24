import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../system/monitors.dart';
import 'screen_capture.dart';
import 'session_transport.dart';

/// [SessionTransport] over WebRTC.
class RtcSessionTransport implements SessionTransport {
  RtcSessionTransport._(this._link);

  static Future<SessionTransport> create({
    required String sessionId,
    required TransportHandlers handlers,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) async {
    final link = await RtcLink.create(sessionId: sessionId, isHost: true, sendSignal: sendSignal);
    link
      ..onControl = handlers.onControl
      ..onPointer = handlers.onPointer
      ..onFileMessage = handlers.onFileMessage
      ..onFileChunk = handlers.onFileChunk;
    return RtcSessionTransport._(link);
  }

  final RtcLink _link;
  DisplayMonitor? _monitor;
  MediaStream? _video;
  MediaStream? _audio;
  QualityMode _quality = QualityMode.balanced;
  bool _closed = false;

  /// Switching display and sound both replace captures, so they run one after another.
  Future<void> _mediaQueue = Future.value();

  @override
  LinkState get state => _link.state;

  @override
  Stream<LinkState> get states => _link.states;

  @override
  Future<void> get ready => _link.channelsOpen;

  @override
  Future<void> open(DisplayMonitor? monitor) async {
    _monitor = monitor;
    if (monitor != null) _video = await ScreenCapture.openVideo(monitor);
    if (_closed) return _releaseMedia();
    await _link.offer(stream: _video);
  }

  @override
  Future<void> handleSignal(Envelope envelope) => _link.handleSignal(envelope);

  @override
  Future<void> switchMonitor(DisplayMonitor monitor) => _serialized(() async {
    final previous = _video;
    if (previous == null) return;
    final next = await ScreenCapture.openVideo(monitor);
    await _link.replaceVideoTrack(next.getVideoTracks().first);
    _video = next;
    _monitor = monitor;
    await previous.dispose();
    await _applyQuality();
    // The end of the previous capture has silenced the sound.
    if (_audio != null) await _restartAudio(monitor);
  });

  @override
  Future<void> setQuality(QualityMode mode) {
    _quality = mode;
    return _applyQuality();
  }

  Future<void> _applyQuality() async {
    final monitor = _monitor;
    if (monitor != null) await _link.applyQuality(_quality, sourceWidth: monitor.width);
  }

  /// Sound starts only when it is asked for: preparing it takes more than a second, which
  /// would delay the first picture of every session.
  @override
  Future<bool> setAudio({required bool enabled}) => _serialized(() async {
    final monitor = _monitor;
    if (monitor == null || _video == null) return false;
    if (enabled == (_audio != null)) return enabled;
    if (enabled) {
      await _restartAudio(monitor);
      return true;
    }
    await _link.setAudioTrack(null);
    await _audio?.dispose();
    _audio = null;
    return false;
  });

  Future<void> _restartAudio(DisplayMonitor monitor) async {
    final previous = _audio;
    _audio = null;
    if (previous != null) {
      await _link.setAudioTrack(null);
      await previous.dispose();
    }
    final next = await ScreenCapture.openAudio(monitor);
    await _link.setAudioTrack(next.getAudioTracks().first, stream: _video);
    _audio = next;
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _mediaQueue.then((_) {
      if (_closed) throw const ProtocolException('channel_closed');
      return action();
    });
    _mediaQueue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  bool sendControl(ControlMessage message) => _link.sendControl(message);

  @override
  bool sendStats(StatsMessage message) => _link.sendStats(message);

  @override
  bool sendFileMessage(FileMessage message) => _link.sendFileMessage(message);

  @override
  Future<void> sendFileChunk(FileChunk chunk) => _link.sendFileChunk(chunk);

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _mediaQueue;
    // The connection goes first: it holds the tracks, and a capture only stops when
    // nobody holds its track any more.
    await _link.close();
    await _releaseMedia();
  }

  Future<void> _releaseMedia() async {
    final streams = [?_audio, ?_video];
    _audio = _video = null;
    for (final stream in streams) {
      for (final track in stream.getTracks()) {
        await track.stop();
      }
      await stream.dispose();
    }
  }
}
