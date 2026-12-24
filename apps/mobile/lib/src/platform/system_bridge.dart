import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show JsonReader;
import 'package:flutter/services.dart';

/// Something another part of Android asked the app to do.
sealed class ExternalRequest {
  const ExternalRequest();
}

/// Files from the share sheet (FR-51).
class ShareFilesRequest extends ExternalRequest {
  const ShareFilesRequest(this.uris);

  final List<String> uris;
}

/// A macro button on the home-screen widget (FR-43).
class RunMacroRequest extends ExternalRequest {
  const RunMacroRequest({required this.hostId, required this.macroId});

  final String hostId;
  final String macroId;
}

/// A tap on the widget itself.
class OpenHostRequest extends ExternalRequest {
  const OpenHostRequest(this.hostId);

  final String hostId;
}

/// Android services without a plugin. See SystemBridge.kt for the other end.
abstract interface class SystemBridge {
  Future<String> deviceName();
  Future<void> keepScreenOn({required bool enabled});

  /// Replaces the app's preview in the recent apps list with a blank one.
  Future<void> hideFromRecents({required bool hidden});

  /// Leaves the app without ending it. Closing the activity would stop running transfers.
  Future<void> moveToBack();
  Future<bool> hasScreenLock();
  Future<bool> openSecuritySettings();
  Future<bool> openAppSettings();

  /// Time of the last copy on the phone, without reading what was copied.
  Future<int?> clipboardStamp();
  Future<bool> requestNotifications();

  /// Requests received since the last call. Each one is returned once.
  Future<List<ExternalRequest>> takeRequests();
  Future<void> updateWidget(String? content);

  /// Asks the launcher to place the widget. False when it can't do that.
  Future<bool> pinWidget();

  /// Shows the progress notification. With [start] it also starts the service that keeps
  /// the app alive, which Android only allows while the app is visible.
  Future<void> showTransfer({
    required String title,
    required String text,
    required int progress,
    required bool start,
  });
  Future<void> stopTransfer({String? doneTitle, String? doneText});

  Stream<void> get networkChanges;
  Stream<void> get requestsAdded;
  Stream<void> get transferCancelled;
}

class AndroidSystemBridge implements SystemBridge {
  AndroidSystemBridge() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'networkChanged':
          _network.add(null);
        case 'requestsAdded':
          _requests.add(null);
        case 'transferCancelled':
          _cancelled.add(null);
      }
    });
  }

  static const MethodChannel _channel = MethodChannel('ard/system');

  // The bridge lives as long as the app, so these are never closed.
  // ignore_for_file: close_sinks
  final StreamController<void> _network = StreamController.broadcast();
  final StreamController<void> _requests = StreamController.broadcast();
  final StreamController<void> _cancelled = StreamController.broadcast();

  @override
  Stream<void> get networkChanges => _network.stream;

  @override
  Stream<void> get requestsAdded => _requests.stream;

  @override
  Stream<void> get transferCancelled => _cancelled.stream;

  @override
  Future<String> deviceName() async =>
      await _channel.invokeMethod<String>('deviceName') ?? 'Android';

  @override
  Future<void> keepScreenOn({required bool enabled}) =>
      _channel.invokeMethod<void>('keepScreenOn', enabled);

  @override
  Future<void> hideFromRecents({required bool hidden}) =>
      _channel.invokeMethod<void>('hideFromRecents', hidden);

  @override
  Future<void> moveToBack() => _channel.invokeMethod<void>('moveToBack');

  @override
  Future<bool> hasScreenLock() async => await _channel.invokeMethod<bool>('hasScreenLock') ?? false;

  @override
  Future<bool> openSecuritySettings() async =>
      await _channel.invokeMethod<bool>('openSecuritySettings') ?? false;

  @override
  Future<bool> openAppSettings() async =>
      await _channel.invokeMethod<bool>('openAppSettings') ?? false;

  @override
  Future<int?> clipboardStamp() => _channel.invokeMethod<int>('clipboardStamp');

  @override
  Future<bool> requestNotifications() async =>
      await _channel.invokeMethod<bool>('requestNotifications') ?? false;

  @override
  Future<List<ExternalRequest>> takeRequests() async {
    final list = await _channel.invokeListMethod<Map<Object?, Object?>>('takeRequests');
    return [for (final item in list ?? const <Map<Object?, Object?>>[]) ?_decode(item.cast())];
  }

  static ExternalRequest? _decode(Map<String, Object?> raw) {
    final json = JsonReader(raw);
    return switch (raw['type']) {
      'files' => ShareFilesRequest((raw['uris']! as List<Object?>).cast<String>()),
      'macro' => RunMacroRequest(hostId: json.string('hostId'), macroId: json.string('macroId')),
      'host' => OpenHostRequest(json.string('hostId')),
      _ => null,
    };
  }

  @override
  Future<bool> pinWidget() async => await _channel.invokeMethod<bool>('pinWidget') ?? false;

  @override
  Future<void> updateWidget(String? content) =>
      _channel.invokeMethod<void>('updateWidget', content);

  @override
  Future<void> showTransfer({
    required String title,
    required String text,
    required int progress,
    required bool start,
  }) => _channel.invokeMethod<void>('transferShow', {
    'title': title,
    'text': text,
    'progress': progress,
    'start': start,
  });

  @override
  Future<void> stopTransfer({String? doneTitle, String? doneText}) =>
      _channel.invokeMethod<void>('transferStop', {'title': doneTitle, 'text': doneText});
}
