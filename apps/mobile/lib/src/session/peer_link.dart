import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// The picture of the remote desktop.
abstract interface class RemoteVideo {
  /// Size of the frames, or null until the first one was decoded.
  ValueListenable<Size?> get size;

  /// Draws the picture so that it fills its box; the box has the right proportions.
  Widget build(BuildContext context);
}

/// The direct connection to one PC. [RtcLink] does the work; this interface exists so that
/// sessions can be tested, and every screen previewed, without WebRTC.
abstract interface class PeerLink {
  LinkState get state;
  Stream<LinkState> get states;
  Future<void> get channelsOpen;
  RemoteVideo get video;

  set onControl(void Function(ControlMessage message) handler);
  set onStats(void Function(StatsMessage message) handler);
  set onFileMessage(void Function(FileMessage message) handler);
  set onFileChunk(void Function(FileChunk chunk) handler);

  Future<void> handleSignal(Envelope envelope);
  bool sendControl(ControlMessage message);
  bool sendPointer(PointerMove move);
  bool sendFileMessage(FileMessage message);
  Future<void> sendFileChunk(FileChunk chunk);
  Future<LinkStats> readStats();

  /// Total received so far, or null if unknown.
  Future<int?> receivedBytes();

  /// Starts to look for a new path without waiting for the old one to fail.
  void reconnect();
  Future<void> close();
}

typedef PeerLinkFactory = Future<PeerLink> Function({
  required String sessionId,
  required SessionMode mode,
  required Future<void> Function(SignalPayload payload) sendSignal,
});

class RtcPeerLink implements PeerLink {
  RtcPeerLink._(this._link, this._video) {
    _streams = _link.remoteStreams.listen(_video.show);
  }

  static Future<PeerLink> open({
    required String sessionId,
    required SessionMode mode,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) async {
    final video = _RendererVideo();
    if (mode == SessionMode.screen) await video.renderer.initialize();
    final link = await RtcLink.create(sessionId: sessionId, isHost: false, sendSignal: sendSignal);
    return RtcPeerLink._(link, video);
  }

  final RtcLink _link;
  final _RendererVideo _video;
  late final StreamSubscription<MediaStream> _streams;

  @override
  LinkState get state => _link.state;

  @override
  Stream<LinkState> get states => _link.states;

  @override
  Future<void> get channelsOpen => _link.channelsOpen;

  @override
  RemoteVideo get video => _video;

  /// A message this version can't read is skipped: one bad message must not end a session.
  static void _decode<T>(T Function() decode, void Function(T message) handler) {
    final T message;
    try {
      message = decode();
    } on ProtocolException catch (error) {
      debugPrint('message skipped (${error.code})');
      return;
    }
    handler(message);
  }

  @override
  set onControl(void Function(ControlMessage message) handler) =>
      _link.onControl = (text) => _decode(() => ControlMessage.decode(text), handler);

  @override
  set onStats(void Function(StatsMessage message) handler) =>
      _link.onStats = (text) => _decode(() => StatsMessage.decode(text), handler);

  @override
  set onFileMessage(void Function(FileMessage message) handler) =>
      _link.onFileMessage = (text) => _decode(() => FileMessage.decode(text), handler);

  @override
  set onFileChunk(void Function(FileChunk chunk) handler) =>
      _link.onFileChunk = (Uint8List bytes) => _decode(() => FileChunk.decode(bytes), handler);

  @override
  Future<void> handleSignal(Envelope envelope) => _link.handleSignal(envelope);

  @override
  bool sendControl(ControlMessage message) => _link.sendControl(message);

  @override
  bool sendPointer(PointerMove move) => _link.sendPointer(move);

  @override
  bool sendFileMessage(FileMessage message) => _link.sendFileMessage(message);

  @override
  Future<void> sendFileChunk(FileChunk chunk) => _link.sendFileChunk(chunk);

  @override
  Future<LinkStats> readStats() => _link.readStats();

  @override
  Future<int?> receivedBytes() => _link.receivedBytes();

  @override
  void reconnect() => _link.startReconnecting();

  @override
  Future<void> close() async {
    await _streams.cancel();
    await _link.close();
    await _video.dispose();
  }
}

class _RendererVideo implements RemoteVideo {
  _RendererVideo() {
    renderer
      ..onFirstFrameRendered = _update
      ..onResize = _update;
  }

  final RTCVideoRenderer renderer = RTCVideoRenderer();
  final ValueNotifier<Size?> _size = ValueNotifier(null);
  bool _disposed = false;

  @override
  ValueListenable<Size?> get size => _size;

  void show(MediaStream stream) {
    // Switching the PC's sound on renegotiates and announces the same stream again. Setting
    // it a second time would only make the picture blink.
    final isNew = renderer.srcObject?.id != stream.id;
    if (!_disposed && isNew && stream.getVideoTracks().isNotEmpty) renderer.srcObject = stream;
  }

  void _update() {
    if (_disposed || renderer.videoWidth <= 0 || renderer.videoHeight <= 0) return;
    _size.value = Size(renderer.videoWidth.toDouble(), renderer.videoHeight.toDouble());
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _size,
    builder: (_, size, _) => size == null || renderer.textureId == null
        ? const SizedBox.expand()
        : Texture(textureId: renderer.textureId!, filterQuality: FilterQuality.medium),
  );

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (renderer.textureId != null) {
      renderer.srcObject = null;
      await renderer.dispose();
    }
  }
}
