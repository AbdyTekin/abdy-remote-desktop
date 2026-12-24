import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'address_filter.dart';

/// Snapshot of a running session for the statistics overlay (FR-12) and history (FR-63).
class LinkStats {
  const LinkStats({
    this.rttMs,
    this.fps,
    this.bitrate,
    this.width,
    this.height,
    this.codec,
    this.connection = ConnectionKind.unknown,
    this.packetsLost = 0,
    this.decodeMs,
    this.jitterBufferMs,
  });

  final int? rttMs;
  final double? fps;

  /// Bits per second since the previous snapshot.
  final int? bitrate;
  final int? width;
  final int? height;
  final String? codec;
  final ConnectionKind connection;
  final int packetsLost;
  final double? decodeMs;
  final double? jitterBufferMs;
}

/// Turns WebRTC's cumulative counters into rates. Keep one instance per connection.
class LinkStatsReader {
  double? _lastTime;
  num _lastBytes = 0;
  num _lastFrames = 0;
  num _lastDecodeTime = 0;
  num _lastJitterDelay = 0;
  num _lastJitterCount = 0;

  LinkStats read(List<StatsReport> reports) {
    final byId = {for (final report in reports) report.id: report};
    StatsReport? video;
    StatsReport? pair;
    for (final report in reports) {
      if ((report.type == 'inbound-rtp' || report.type == 'outbound-rtp') &&
          report.values['kind'] == 'video') {
        video = report;
      }
      if (report.type == 'transport') {
        pair = byId[report.values['selectedCandidatePairId']] ?? pair;
      }
    }
    pair ??= reports
        .where((r) => r.type == 'candidate-pair' && r.values['nominated'] == true)
        .firstOrNull;

    final rtt = _number(pair, 'currentRoundTripTime');
    double? fps;
    int? bitrate;
    double? decodeMs;
    double? jitterMs;
    if (video != null) {
      final inbound = video.type == 'inbound-rtp';
      final time = video.timestamp;
      final bytes = _number(video, inbound ? 'bytesReceived' : 'bytesSent') ?? 0;
      final frames = _number(video, inbound ? 'framesDecoded' : 'framesEncoded') ?? 0;
      final work = _number(video, inbound ? 'totalDecodeTime' : 'totalEncodeTime') ?? 0;
      final jitter = _number(video, 'jitterBufferDelay') ?? 0;
      final emitted = _number(video, 'jitterBufferEmittedCount') ?? 0;
      final last = _lastTime;
      if (last != null && time > last) {
        // Native reports use microseconds, some builds milliseconds.
        final elapsed = (time - last) / (time > 1e14 ? 1e6 : 1e3);
        final newFrames = frames - _lastFrames;
        fps = newFrames / elapsed;
        bitrate = ((bytes - _lastBytes) * 8 / elapsed).round();
        if (newFrames > 0) decodeMs = (work - _lastDecodeTime) * 1000 / newFrames;
        final newEmitted = emitted - _lastJitterCount;
        if (newEmitted > 0) jitterMs = (jitter - _lastJitterDelay) * 1000 / newEmitted;
      }
      _lastTime = time;
      _lastBytes = bytes;
      _lastFrames = frames;
      _lastDecodeTime = work;
      _lastJitterDelay = jitter;
      _lastJitterCount = emitted;
    }

    return LinkStats(
      rttMs: rtt == null ? null : (rtt * 1000).round(),
      fps: fps,
      bitrate: bitrate,
      width: _number(video, 'frameWidth')?.toInt(),
      height: _number(video, 'frameHeight')?.toInt(),
      codec: _text(byId[_text(video, 'codecId')], 'mimeType')?.split('/').last,
      connection: classifyConnection(
        _address(byId[_text(pair, 'localCandidateId')]),
        _address(byId[_text(pair, 'remoteCandidateId')]),
      ),
      packetsLost: _number(video, 'packetsLost')?.toInt() ?? 0,
      decodeMs: decodeMs,
      jitterBufferMs: jitterMs,
    );
  }

  /// Everything the connection has received so far: pictures, sound and messages. If it
  /// doesn't grow, nothing arrives. Null when the report doesn't say.
  static int? receivedBytes(List<StatsReport> reports) {
    num? sum;
    for (final report in reports) {
      if (report.type != 'transport') continue;
      final bytes = _number(report, 'bytesReceived');
      if (bytes != null) sum = (sum ?? 0) + bytes;
    }
    return sum?.toInt();
  }

  static num? _number(StatsReport? report, String key) {
    final Object? value = report?.values[key];
    return switch (value) {
      final num number => number,
      final String text => num.tryParse(text),
      _ => null,
    };
  }

  static String? _text(StatsReport? report, String key) {
    final Object? value = report?.values[key];
    return value is String ? value : null;
  }

  static String? _address(StatsReport? report) => _text(report, 'address') ?? _text(report, 'ip');
}
