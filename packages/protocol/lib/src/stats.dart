import 'dart:convert';

import 'json.dart';

/// Messages on the unreliable `stats` channel, host to client.
sealed class StatsMessage {
  const StatsMessage();

  factory StatsMessage.decode(String text) {
    final json = JsonReader.parse(text, maxLength: 16 * 1024);
    return switch (json.raw['t']) {
      Telemetry.tag => Telemetry.fromJson(json),
      CursorPosition.tag => CursorPosition.fromJson(json),
      _ => throw const ProtocolException('unknown_type'),
    };
  }

  Map<String, Object?> toJson();

  String encode() => jsonEncode(toJson());
}

enum NetworkKind { ethernet, wifi, other, none }

/// State of the PC, sent every few seconds (FR-40, FR-41).
class Telemetry extends StatsMessage {
  const Telemetry({
    required this.cpu,
    required this.memoryUsed,
    required this.memoryTotal,
    required this.network,
    required this.receiveRate,
    required this.sendRate,
    required this.uptimeSeconds,
    this.batteryLevel,
    this.charging = false,
    this.volume,
    this.muted = false,
    this.diskFree,
    this.diskTotal,
  });

  factory Telemetry.fromJson(JsonReader json) => Telemetry(
    cpu: json.number('cpu', min: 0, max: 1),
    memoryUsed: json.integer('memUsed', min: 0),
    memoryTotal: json.integer('memTotal', min: 0),
    network: json.enumValue('net', NetworkKind.values),
    receiveRate: json.integer('rx', min: 0),
    sendRate: json.integer('tx', min: 0),
    uptimeSeconds: json.integer('uptime', min: 0),
    batteryLevel: json.numberOrNull('battery', min: 0, max: 1),
    charging: json.boolean('charging'),
    volume: json.numberOrNull('volume', min: 0, max: 1),
    muted: json.boolean('muted'),
    diskFree: json.integerOrNull('diskFree', min: 0),
    diskTotal: json.integerOrNull('diskTotal', min: 0),
  );

  static const tag = 'telemetry';

  /// Fractions are 0..1, sizes are bytes, rates are bytes per second.
  final double cpu;
  final int memoryUsed;
  final int memoryTotal;
  final NetworkKind network;
  final int receiveRate;
  final int sendRate;
  final int uptimeSeconds;
  final double? batteryLevel;
  final bool charging;
  final double? volume;
  final bool muted;
  final int? diskFree;
  final int? diskTotal;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'cpu': cpu,
    'memUsed': memoryUsed,
    'memTotal': memoryTotal,
    'net': network.name,
    'rx': receiveRate,
    'tx': sendRate,
    'uptime': uptimeSeconds,
    if (batteryLevel != null) 'battery': batteryLevel,
    'charging': charging,
    if (volume != null) 'volume': volume,
    'muted': muted,
    if (diskFree != null) 'diskFree': diskFree,
    if (diskTotal != null) 'diskTotal': diskTotal,
  };
}

enum CursorShape {
  arrow,
  text,
  hand,
  wait,
  cross,
  resizeH,
  resizeV,
  resizeNwse,
  resizeNesw,
  move,
  no,
}

/// Real cursor on the streamed monitor. The cursor isn't part of the video: the client
/// draws it itself, which removes the video delay from pointer movement, and uses this
/// message to follow the mouse when somebody moves it on the PC.
class CursorPosition extends StatsMessage {
  const CursorPosition({
    required this.x,
    required this.y,
    this.visible = true,
    this.shape = CursorShape.arrow,
    this.caret,
  });

  factory CursorPosition.fromJson(JsonReader json) => CursorPosition(
    x: json.number('x', min: 0, max: 1),
    y: json.number('y', min: 0, max: 1),
    visible: json.boolean('visible'),
    shape: json.enumValue('shape', CursorShape.values),
    caret: json.has('caretX') && json.has('caretY')
        ? (x: json.number('caretX', min: 0, max: 1), y: json.number('caretY', min: 0, max: 1))
        : null,
  );

  static const tag = 'cursor';

  final double x;
  final double y;

  /// False when the cursor is hidden or on another monitor.
  final bool visible;
  final CursorShape shape;

  /// Text cursor on the same monitor, sent while the phone types and Windows knows it. A
  /// zoomed view follows this instead of the mouse. Only the place, never the text.
  final ({double x, double y})? caret;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'x': x,
    'y': y,
    'visible': visible,
    'shape': shape.name,
    if (caret case final at?) ...{'caretX': at.x, 'caretY': at.y},
  };
}
