import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart';

enum LogLevel { debug, info, warning, error }

/// Writes one JSON object per line.
///
/// Callers pass event names and counters only. Payloads, pairing codes, keys, tokens and
/// device names must never be passed in, and device IDs go through [shortId].
class Logger {
  Logger({this.level = LogLevel.info, void Function(String line)? write})
    : _write = write ?? stdout.writeln;

  final LogLevel level;
  final void Function(String line) _write;

  void debug(String event, [Map<String, Object?> fields = const {}]) =>
      _log(LogLevel.debug, event, fields);

  void info(String event, [Map<String, Object?> fields = const {}]) =>
      _log(LogLevel.info, event, fields);

  void warning(String event, [Map<String, Object?> fields = const {}]) =>
      _log(LogLevel.warning, event, fields);

  /// Logs what kind of error it was, but not its message: database and socket errors
  /// quote the values they failed on.
  void failure(String event, Object error, [StackTrace? stackTrace]) {
    _log(LogLevel.error, event, {
      'error': '${error.runtimeType}',
      if (error is ServerException) 'sqlstate': error.code,
    });
    if (stackTrace != null) {
      _log(LogLevel.debug, event, {'stack': LineSplitter.split('$stackTrace').take(8).toList()});
    }
  }

  void _log(LogLevel at, String event, Map<String, Object?> fields) {
    if (at.index < level.index) return;
    _write(
      jsonEncode({
        'time': DateTime.now().toUtc().toIso8601String(),
        'level': at.name,
        'event': event,
        ...fields,
      }),
    );
  }
}

/// Enough of a device ID to follow one device through the log, too little to address it.
String shortId(String deviceId) => deviceId.length <= 6 ? deviceId : deviceId.substring(0, 6);

final RegExp _unsafeInType = RegExp('[^a-z0-9._-]');

/// A message type comes from the network, so it is cleaned before it reaches the log.
String safeType(String type) {
  final clipped = type.length > 32 ? type.substring(0, 32) : type;
  return clipped.replaceAll(_unsafeInType, '?');
}
