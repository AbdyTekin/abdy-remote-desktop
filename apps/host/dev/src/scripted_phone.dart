import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'report.dart';

/// Plays the phone: requests sessions, answers offers and transfers files.
class ScriptedPhone {
  ScriptedPhone(this.signal);

  /// Sends a signed message to the host.
  final Future<void> Function(SignalPayload payload) signal;

  RtcLink? link;
  MediaStream? stream;
  String sessionId = '';
  Stopwatch watch = Stopwatch();
  ControlMessage? firstControl;
  HostInfo? info;
  Telemetry? telemetry;
  int? telemetryAfter;
  int cursors = 0;
  int pongs = 0;
  int offers = 0;
  SessionEndReason? ended;
  FolderListing? _listing;
  final StreamController<FileMessage> _files = StreamController.broadcast(sync: true);
  void Function(FileChunk chunk)? _onChunk;
  int _nextTransfer = 1;

  Future<void> onSignal(Envelope envelope) async {
    switch (envelope.type) {
      case SignalType.sessionEnd:
        ended = SessionEnd.fromJson(envelope.reader).reason;
      case SignalType.sessionReject:
        check('session accepted', false, '${envelope.payload['reason']}');
      default:
        if (envelope.type == SignalType.sessionOffer) offers++;
        if (envelope.payload['sessionId'] == sessionId) await link?.handleSignal(envelope);
    }
  }

  /// Returns the time until the host introduced itself.
  Future<int> connect(SessionMode mode, {bool expectReplaced = false}) async {
    final previous = link;
    sessionId = newId();
    ended = null;
    info = null;
    firstControl = null;
    telemetry = null;
    stream = null;
    watch = Stopwatch()..start();
    final next = await RtcLink.create(sessionId: sessionId, isHost: false, sendSignal: signal);
    link = next;
    next
      ..onControl = _onControl
      ..onStats = _onStats
      ..onFileMessage = ((text) => _files.add(FileMessage.decode(text)))
      ..onFileChunk = ((bytes) => _onChunk?.call(FileChunk.decode(bytes)));
    next.remoteStreams.listen((value) {
      stream = value;
      // The PC would play its own sound a second time.
      for (final track in value.getAudioTracks()) {
        track.enabled = false;
      }
    });
    unawaited(signal(SessionRequest(sessionId: sessionId, mode: mode)));
    await waitFor(() => info != null && (mode == SessionMode.data || stream != null));
    final ready = watch.elapsedMilliseconds;
    if (expectReplaced) check('old session was ended', ended == SessionEndReason.replaced);
    await previous?.close();
    return ready;
  }

  Future<void> leave({required bool Function() until}) async {
    await signal(SessionEnd(sessionId: sessionId, reason: SessionEndReason.clientLeft));
    await waitFor(until);
    await link?.close();
    link = null;
  }

  void _onControl(String text) {
    final message = ControlMessage.decode(text);
    firstControl ??= message;
    switch (message) {
      case HostInfo():
        info = message;
      case Pong():
        pongs++;
      case FolderListing():
        _listing = message;
      default:
        break;
    }
  }

  void _onStats(String text) {
    switch (StatsMessage.decode(text)) {
      case final Telemetry value:
        telemetryAfter ??= watch.elapsedMilliseconds;
        telemetry = value;
      case CursorPosition():
        cursors++;
    }
  }

  Future<num> audioPackets() async {
    num packets = 0;
    for (final report in await link!.readRawStats()) {
      if (report.type != 'inbound-rtp' || report.values['kind'] != 'audio') continue;
      final Object? value = report.values['packetsReceived'];
      packets += value is num ? value : num.parse('$value');
    }
    return packets;
  }

  Future<int> offerOnly(String name, int size) async {
    final transfer = _nextTransfer++;
    final accepted = _files.stream.firstWhere((m) => m is FileAccept && m.transfer == transfer);
    link!.sendFileMessage(FileOffer(transfer: transfer, name: name, size: size));
    await accepted.timeout(const Duration(seconds: 5));
    return transfer;
  }

  Future<FileResult> sendFile(String name, Uint8List data, String hash) async {
    final transfer = await offerOnly(name, data.length);
    final result = Completer<FileResult>();
    var confirmed = 0;
    var progress = Completer<void>();
    final subscription = _files.stream.listen((message) {
      if (message is FileProgress && message.transfer == transfer) {
        confirmed = message.received;
        if (!progress.isCompleted) progress.complete();
      }
      if (message is FileResult && message.transfer == transfer) {
        result.complete(message);
        if (!progress.isCompleted) progress.complete();
      }
    });
    for (var offset = 0; offset < data.length && !result.isCompleted;) {
      if (offset - confirmed >= kFileWindow) {
        progress = Completer();
        await progress.future;
        continue;
      }
      final end = min(offset + kFileChunkSize, data.length);
      await link!.sendFileChunk(
        FileChunk(
          transfer: transfer,
          offset: offset,
          data: Uint8List.sublistView(data, offset, end),
        ),
      );
      offset = end;
    }
    link!.sendFileMessage(FileDone(transfer: transfer, sha256: hash));
    final value = await result.future;
    await subscription.cancel();
    return value;
  }

  /// Downloads a file and returns its hash, or the error code.
  Future<String> getFile(String path) async {
    final done = Completer<String>();
    final digest = AccumulatorSink<Digest>();
    final hash = sha256.startChunkedConversion(digest);
    var received = 0;
    var confirmed = 0;
    _onChunk = (chunk) {
      hash.add(chunk.data);
      received += chunk.data.length;
      if (received - confirmed >= 256 * 1024) {
        confirmed = received;
        link!.sendFileMessage(FileProgress(transfer: chunk.transfer, received: received));
      }
    };
    final subscription = _files.stream.listen((message) {
      switch (message) {
        case FileOffer(:final transfer):
          link!.sendFileMessage(FileAccept(transfer));
        case FileDone(:final transfer, sha256: final announced):
          hash.close();
          final ok = digest.events.single.toString() == announced;
          link!.sendFileMessage(FileResult(transfer: transfer, code: ok ? 'ok' : 'hash_mismatch'));
          done.complete(ok ? announced : 'hash_mismatch');
        case FileGetFailed(:final code):
          done.complete(code);
        default:
          break;
      }
    });
    link!.sendFileMessage(FileGet(ref: newId(), path: path));
    final value = await done.future.timeout(const Duration(seconds: 60));
    await subscription.cancel();
    return value;
  }

  Future<FolderListing> list(String path) async {
    _listing = null;
    link!.sendControl(ListFolder(ref: newId(), path: path));
    await waitFor(() => _listing != null);
    return _listing!;
  }

  Future<void> waitFor(bool Function() condition) async {
    final limit = Stopwatch()..start();
    while (!condition()) {
      if (limit.elapsed > const Duration(seconds: 15)) throw TimeoutException('phone waits');
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
  }
}
