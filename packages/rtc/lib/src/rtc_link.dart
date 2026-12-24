import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'address_filter.dart';
import 'link_stats.dart';
import 'quality.dart';

enum LinkState {
  connecting,
  connected,

  /// The path broke and is being rebuilt; the session is still alive (FR-07).
  reconnecting,
  closed,
}

/// Size of [text] in UTF-8 without encoding it.
int utf8Length(String text) {
  var length = text.length;
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (unit < 0x80) continue;
    // Each half of a surrogate pair counts two of the pair's four bytes.
    length += unit < 0x800 || (unit & 0xF800) == 0xD800 ? 1 : 2;
  }
  return length;
}

/// State of a link after it has answered an offer.
///
/// An ICE restart doesn't have to interrupt the connection: when the old path still works,
/// WebRTC stays connected and reports no change. Waiting for one would leave the link
/// reconnecting until it gives up. If the path is broken after all, WebRTC reports that a
/// moment later and the search starts again.
LinkState stateAfterAnswer(LinkState state, RTCPeerConnectionState? connection) =>
    state == LinkState.reconnecting &&
        connection == RTCPeerConnectionState.RTCPeerConnectionStateConnected
    ? LinkState.connected
    : state;

/// Must run once before the first renderer or connection. Showing each frame as soon as
/// it is decoded removes about 35 ms of buffering, which matters more here than smoothness.
Future<void> initializeWebRtc() => WebRTC.initialize(options: {'zeroPlayoutDelay': true});

/// One WebRTC connection between a client and a host, with the four data channels of
/// PRD 7.2. The host offers because it owns the media; the client answers.
class RtcLink {
  RtcLink._({
    required this.sessionId,
    required this.isHost,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) : _sendSignal = sendSignal;

  static Future<RtcLink> create({
    required String sessionId,
    required bool isHost,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) async {
    final link = RtcLink._(sessionId: sessionId, isHost: isHost, sendSignal: sendSignal);
    await link._open();
    return link;
  }

  static const Duration _disconnectGrace = Duration(seconds: 2);
  static const Duration _restartInterval = Duration(seconds: 3);

  /// How long a broken path may stay broken before the session is given up.
  static const Duration reconnectTimeout = Duration(seconds: 60);

  final String sessionId;
  final bool isHost;
  final Future<void> Function(SignalPayload payload) _sendSignal;

  late final RTCPeerConnection _pc;
  final Map<String, RTCDataChannel> _channels = {};
  final List<RTCIceCandidate> _pendingCandidates = [];
  final Completer<void> _channelsOpen = Completer<void>();
  final StreamController<LinkState> _states = StreamController.broadcast();
  final StreamController<MediaStream> _remoteStreams = StreamController.broadcast();
  final LinkStatsReader _statsReader = LinkStatsReader();

  RTCRtpSender? _videoSender;
  RTCRtpSender? _audioSender;
  Timer? _graceTimer;
  Timer? _restartTimer;
  DateTime? _brokenSince;
  bool _hasRemoteDescription = false;

  /// True while the client doesn't know about the newest media, because the offer for it
  /// couldn't be delivered.
  bool _offerPending = false;
  Future<void> _signalQueue = Future.value();
  LinkState _state = LinkState.connecting;

  LinkState get state => _state;
  Stream<LinkState> get states => _states.stream;
  Stream<MediaStream> get remoteStreams => _remoteStreams.stream;

  /// Completes when all channels can carry messages.
  Future<void> get channelsOpen => _channelsOpen.future;

  /// Called for each message; content is never logged here.
  void Function(String text)? onControl;
  void Function(Uint8List bytes)? onPointer;
  void Function(String text)? onStats;
  void Function(String text)? onFileMessage;
  void Function(Uint8List bytes)? onFileChunk;

  Future<void> _open() async {
    // No STUN or TURN: both ends share the tailnet or the local network (K-04).
    _pc = await createPeerConnection({
      'iceServers': <Map<String, Object?>>[],
      'sdpSemantics': 'unified-plan',
      'bundlePolicy': 'max-bundle',
      'continualGatheringPolicy': 'gather_continually',
      // Listening on TCP ports makes the Windows firewall ask, for a way nobody uses. The
      // plugin ignores this on Windows; there webrtc_overrides.h of the host does the same.
      'tcpCandidatePolicy': 'disabled',
    });
    _pc
      ..onIceCandidate = _onLocalCandidate
      ..onConnectionState = _onConnectionState
      ..onDataChannel = _attachChannel
      ..onTrack = (event) {
        if (event.streams.isNotEmpty && !_remoteStreams.isClosed) {
          _remoteStreams.add(event.streams.first);
        }
      };
    if (isHost) {
      final unreliable = RTCDataChannelInit()
        ..ordered = false
        ..maxRetransmits = 0;
      final reliable = RTCDataChannelInit()..ordered = true;
      for (final (label, init) in [
        ('pointer', unreliable),
        ('control', reliable),
        ('file', reliable),
        ('stats', unreliable),
      ]) {
        _attachChannel(await _pc.createDataChannel(label, init));
      }
    }
  }

  /// Host: adds the captured screen and sends the first offer. [stream] is null for a
  /// data-only session.
  Future<void> offer({MediaStream? stream}) async {
    assert(isHost, 'only the host offers');
    if (stream != null) {
      for (final track in stream.getTracks()) {
        final sender = await _pc.addTrack(track, stream);
        if (track.kind == 'video') {
          _videoSender = sender;
        } else {
          _audioSender = sender;
        }
      }
    }
    await _sendOffer(restart: false);
  }

  Future<void> _sendOffer({required bool restart}) async {
    _offerPending = true;
    final description = await _pc.createOffer({if (restart) 'iceRestart': true});
    await _pc.setLocalDescription(description);
    await _sendSignal(
      SessionDescription.offer(sessionId: sessionId, sdp: filterSdp(description.sdp ?? '')),
    );
    _offerPending = false;
  }

  /// Host: repeats an offer that couldn't be sent. Call it when signaling is back.
  Future<void> resendPendingOffer() => _enqueue('offer', () async {
    if (_state != LinkState.closed && _offerPending) await _sendOffer(restart: false);
  });

  /// Runs [action] after all signals and offers before it, so two offers can't be prepared
  /// at once. The caller gets the error; the queue goes on.
  Future<void> _enqueue(String name, Future<void> Function() action) {
    final result = _signalQueue.then((_) => action());
    _signalQueue = result.catchError((Object error) {
      debugPrint('$name failed: ${error.runtimeType}');
    });
    return result;
  }

  /// Feeds a verified envelope of this session. Messages are handled one at a time so a
  /// candidate can't overtake the description it belongs to.
  Future<void> handleSignal(Envelope envelope) =>
      _enqueue('signal ${envelope.type}', () => _handleSignal(envelope));

  Future<void> _handleSignal(Envelope envelope) async {
    if (_state == LinkState.closed) return;
    switch (envelope.type) {
      case SignalType.sessionOffer when !isHost:
        final offer = SessionDescription.fromJson(envelope.reader, isOffer: true);
        await _setRemote(offer.sdp, 'offer');
        final answer = await _pc.createAnswer();
        await _pc.setLocalDescription(answer);
        await _sendSignal(
          SessionDescription.answer(sessionId: sessionId, sdp: filterSdp(answer.sdp ?? '')),
        );
        if (stateAfterAnswer(_state, _pc.connectionState) != _state) {
          _stopReconnecting();
          _setState(LinkState.connected);
        }
      case SignalType.sessionAnswer when isHost:
        final answer = SessionDescription.fromJson(envelope.reader, isOffer: false);
        await _setRemote(withStartBitrate(preferVp9(answer.sdp)), 'answer');
      case SignalType.sessionCandidate:
        final candidate = SessionCandidate.fromJson(envelope.reader);
        if (candidate.candidate.isEmpty || !isAllowedCandidate(candidate.candidate)) return;
        final ice = RTCIceCandidate(candidate.candidate, candidate.sdpMid, candidate.sdpMLineIndex);
        if (_hasRemoteDescription) {
          await _pc.addCandidate(ice);
        } else {
          _pendingCandidates.add(ice);
        }
      case SignalType.sessionRestart when isHost:
        await _sendOffer(restart: true);
    }
  }

  Future<void> _setRemote(String sdp, String type) async {
    await _pc.setRemoteDescription(RTCSessionDescription(filterSdp(sdp), type));
    _hasRemoteDescription = true;
    final pending = [..._pendingCandidates];
    _pendingCandidates.clear();
    for (final candidate in pending) {
      await _pc.addCandidate(candidate);
    }
  }

  void _onLocalCandidate(RTCIceCandidate candidate) {
    final text = candidate.candidate ?? '';
    if (text.isEmpty || !isAllowedCandidate(text)) return;
    unawaited(
      _sendSignal(
        SessionCandidate(
          sessionId: sessionId,
          candidate: text,
          sdpMid: candidate.sdpMid,
          sdpMLineIndex: candidate.sdpMLineIndex,
        ),
      ).catchError((Object _) {}),
    );
  }

  void _onConnectionState(RTCPeerConnectionState state) {
    if (_state == LinkState.closed) return;
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _stopReconnecting();
        _setState(LinkState.connected);
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        // Short gaps heal by themselves; only act when the gap persists.
        _graceTimer ??= Timer(_disconnectGrace, startReconnecting);
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        startReconnecting();
      default:
        break;
    }
  }

  /// Rebuilds the path. The client asks repeatedly because its own signaling connection
  /// is usually coming back at the same time; the host only waits.
  void startReconnecting() {
    if (_state == LinkState.closed || _restartTimer != null) return;
    _graceTimer?.cancel();
    _graceTimer = null;
    _brokenSince = DateTime.now();
    _setState(LinkState.reconnecting);
    _requestRestart();
    _restartTimer = Timer.periodic(_restartInterval, (_) {
      if (DateTime.now().difference(_brokenSince!) > reconnectTimeout) {
        unawaited(close());
      } else {
        _requestRestart();
      }
    });
  }

  void _requestRestart() {
    if (isHost) return;
    unawaited(_sendSignal(SessionRestart(sessionId)).catchError((Object _) {}));
  }

  void _stopReconnecting() {
    _graceTimer?.cancel();
    _restartTimer?.cancel();
    _graceTimer = null;
    _restartTimer = null;
    _brokenSince = null;
  }

  void _attachChannel(RTCDataChannel channel) {
    final label = channel.label;
    if (label == null || _channels.containsKey(label)) return;
    _channels[label] = channel;
    channel
      ..onDataChannelState = (state) {
        if (state == RTCDataChannelState.RTCDataChannelOpen) _checkChannels();
      }
      ..onMessage = (message) {
        if (_state == LinkState.closed) return;
        switch (label) {
          case 'control' when !message.isBinary:
            onControl?.call(message.text);
          case 'pointer' when message.isBinary:
            onPointer?.call(message.binary);
          case 'stats' when !message.isBinary:
            onStats?.call(message.text);
          case 'file':
            message.isBinary
                ? onFileChunk?.call(message.binary)
                : onFileMessage?.call(message.text);
        }
      };
    _checkChannels();
  }

  void _checkChannels() {
    final open = _channels.values.where((c) => c.state == RTCDataChannelState.RTCDataChannelOpen);
    if (open.length == 4 && !_channelsOpen.isCompleted) _channelsOpen.complete();
  }

  bool _isOpen(String label) =>
      _state != LinkState.closed &&
      _channels[label]?.state == RTCDataChannelState.RTCDataChannelOpen;

  /// Sends on the reliable channel. Returns false when the message could not be queued.
  bool sendControl(ControlMessage message) => _sendText('control', message.encode());

  bool sendStats(StatsMessage message) => _sendText('stats', message.encode());

  bool sendFileMessage(FileMessage message) => _sendText('file', message.encode());

  bool sendPointer(PointerMove move) {
    if (!_isOpen('pointer')) return false;
    // A queue of outdated positions would only add delay.
    if ((_channels['pointer']!.bufferedAmount ?? 0) > 4096) return false;
    unawaited(_channels['pointer']!.send(RTCDataChannelMessage.fromBinary(move.encode())));
    return true;
  }

  /// Queues one chunk. The caller limits unconfirmed data with [kFileWindow].
  Future<void> sendFileChunk(FileChunk chunk) async {
    if (!_isOpen('file')) throw const ProtocolException('channel_closed');
    await _channels['file']!.send(RTCDataChannelMessage.fromBinary(chunk.encode()));
  }

  /// Largest message both ends accept. libwebrtc closes the channel on a longer one.
  static const int maxMessageBytes = 256 * 1024;

  bool _sendText(String label, String text) {
    if (!_isOpen(label) || utf8Length(text) > maxMessageBytes) return false;
    unawaited(_channels[label]!.send(RTCDataChannelMessage(text)));
    return true;
  }

  /// Host: applies encoder limits without interrupting the stream (FR-12). [maxBitrate]
  /// replaces the limit of the mode, to imitate a slow network in measurements.
  Future<void> applyQuality(QualityMode mode, {required int sourceWidth, int? maxBitrate}) async {
    final sender = _videoSender;
    if (sender == null) return;
    final profile = QualityProfile.of(mode);
    // A fresh object with only our limits: the values the plugin reads back contain empty
    // and zero fields that libwebrtc refuses when they are written again.
    final applied = await sender.setParameters(
      RTCRtpParameters(
        degradationPreference: mode == QualityMode.smooth
            ? RTCDegradationPreference.MAINTAIN_FRAMERATE
            : RTCDegradationPreference.MAINTAIN_RESOLUTION,
        encodings: [
          RTCRtpEncoding(
            maxBitrate: maxBitrate ?? profile.maxBitrate,
            maxFramerate: profile.maxFps,
            scaleResolutionDownBy: profile.scaleDownFor(sourceWidth),
            numTemporalLayers: null,
          ),
        ],
      ),
    );
    if (!applied) debugPrint('quality ${mode.name} was not applied');
  }

  /// Raw reports, for measurements.
  Future<List<StatsReport>> readRawStats() => _pc.getStats();

  /// Host: swaps the captured monitor inside the running session (FR-13).
  Future<void> replaceVideoTrack(MediaStreamTrack track) async => _videoSender?.replaceTrack(track);

  /// Host: starts, replaces or, with null, silences system sound (FR-14).
  ///
  /// The first track needs a new offer, because an audio section that is negotiated in
  /// advance would delay every session. Later changes don't. [stream] is the stream of the
  /// screen, so that the client gets both tracks together.
  ///
  /// When this throws, the track isn't used and can be disposed. The place for sound may
  /// already exist then; the client hears about it with [resendPendingOffer].
  Future<void> setAudioTrack(MediaStreamTrack? track, {MediaStream? stream}) {
    assert(isHost, 'only the host sends media');
    return _enqueue('audio track', () async {
      if (_state == LinkState.closed) throw const ProtocolException('channel_closed');
      final sender = _audioSender;
      try {
        if (sender != null) {
          await sender.replaceTrack(track);
        } else if (track != null && stream != null) {
          _audioSender = await _pc.addTrack(track, stream);
          _offerPending = true;
        }
        if (track != null && _offerPending) await _sendOffer(restart: false);
      } on Object {
        await _audioSender?.replaceTrack(null);
        rethrow;
      }
    });
  }

  bool get hasAudio => _audioSender != null;

  Future<LinkStats> readStats() async => _statsReader.read(await _pc.getStats());

  /// See [LinkStatsReader.receivedBytes]. Doesn't disturb the rates of [readStats].
  Future<int?> receivedBytes() async => LinkStatsReader.receivedBytes(await _pc.getStats());

  void _setState(LinkState state) {
    if (_state == state) return;
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }

  Future<void> close() async {
    if (_state == LinkState.closed) return;
    _stopReconnecting();
    _setState(LinkState.closed);
    if (!_channelsOpen.isCompleted) {
      _channelsOpen.future.ignore();
      _channelsOpen.completeError(const ProtocolException('channel_closed'));
    }
    await _states.close();
    await _remoteStreams.close();
    for (final channel in _channels.values) {
      await channel.close();
    }
    await _pc.close();
    await _pc.dispose();
  }
}
