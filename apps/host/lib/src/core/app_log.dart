import 'package:flutter/foundation.dart';

/// Last few events of the host, kept in memory only.
///
/// Entries are an area and a stable code. Names, typed text, clipboard contents, file
/// names and keys never go in here, so the list can be shown or copied safely.
class AppLog {
  AppLog({this.capacity = 200, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final int capacity;
  final DateTime Function() _clock;
  final List<LogEntry> _entries = [];

  List<LogEntry> get entries => List.unmodifiable(_entries);

  void add(String area, String code) {
    _entries.add(LogEntry(_clock(), area, code));
    if (_entries.length > capacity) _entries.removeAt(0);
    debugPrint('$area: $code');
  }

  /// Records an unexpected error by its type; the message could contain user data.
  void error(String area, Object error) => add(area, 'error ${error.runtimeType}');
}

class LogEntry {
  const LogEntry(this.time, this.area, this.code);

  final DateTime time;
  final String area;
  final String code;
}
