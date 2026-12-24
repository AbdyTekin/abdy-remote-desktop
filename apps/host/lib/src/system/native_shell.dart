import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum TrayStatus { offline, ready, session }

/// Things that happen outside the Flutter window.
enum ShellEvent {
  /// The owner pressed the button on the session bar.
  endSession,
  windowClosed,
  clipboardChanged,
  displaysChanged,
  locked,
  unlocked,
  resumed,

  /// The PC got or lost an address, for example in another Wi-Fi or with a VPN.
  networkChanged,
  powerSourceChanged,
  systemShutdown,
}

@immutable
class TrayMenuEntry {
  const TrayMenuEntry(this.id, this.label, {this.isDefault = false});
  const TrayMenuEntry.separator() : id = '', label = '', isDefault = false;

  final String id;
  final String label;
  final bool isDefault;
}

/// Raw counters of the PC; see `system_info.cpp`.
@immutable
class SystemSnapshot {
  const SystemSnapshot({
    this.cpuIdle = 0,
    this.cpuTotal = 0,
    this.memoryFree = 0,
    this.memoryTotal = 0,
    this.batteryLevel,
    this.onAcPower = false,
    this.network = NetworkKind.none,
    this.networkId = 0,
    this.bytesReceived = 0,
    this.bytesSent = 0,
    this.uptime = Duration.zero,
    this.diskFree,
    this.diskTotal,
    this.volume,
    this.muted = false,
  });

  factory SystemSnapshot.fromMap(Map<Object?, Object?> map) {
    int number(String key) => (map[key] as int?) ?? 0;
    final battery = map['batteryPercent'] as int?;
    return SystemSnapshot(
      cpuIdle: number('cpuIdle'),
      cpuTotal: number('cpuTotal'),
      memoryFree: number('memFree'),
      memoryTotal: number('memTotal'),
      batteryLevel: battery == null ? null : battery / 100,
      onAcPower: map['onAcPower'] == true,
      network: switch (map['network']) {
        'wifi' => NetworkKind.wifi,
        'ethernet' => NetworkKind.ethernet,
        _ => NetworkKind.none,
      },
      networkId: number('networkId'),
      bytesReceived: number('received'),
      bytesSent: number('sent'),
      uptime: Duration(milliseconds: number('uptimeMs')),
      diskFree: map['diskFree'] as int?,
      diskTotal: map['diskTotal'] as int?,
      volume: map['volume'] as double?,
      muted: map['muted'] == true,
    );
  }

  /// 100 ns ticks of all processors together since the start of Windows.
  final int cpuIdle;
  final int cpuTotal;
  final int memoryFree;
  final int memoryTotal;
  final double? batteryLevel;
  final bool onAcPower;
  final NetworkKind network;
  final int networkId;
  final int bytesReceived;
  final int bytesSent;
  final Duration uptime;
  final int? diskFree;
  final int? diskTotal;
  final double? volume;
  final bool muted;
}

/// Services of the C++ runner: tray icon, session bar, window, clipboard, pickers and
/// system counters.
abstract interface class NativeShell {
  Stream<ShellEvent> get events;

  /// IDs of chosen tray menu entries.
  Stream<String> get menuSelections;

  Future<void> showWindow();
  Future<void> hideWindow();
  Future<void> setDarkFrame({required bool dark});
  Future<void> quit();

  Future<void> updateTray(TrayStatus status, String tooltip, List<TrayMenuEntry> menu);
  Future<void> notify(String title, String body);

  /// Shows the bar that can't be closed while a session runs (FR-06).
  Future<void> showPill({required String text, required String button, required bool screen});
  Future<void> hidePill();

  Future<String?> pickFolder(String title);
  Future<String?> pickApp(String title, String filterName);

  /// Null when there is no text or its owner asked for privacy.
  Future<String?> readClipboard();
  Future<bool> writeClipboard(String text);

  Future<SystemSnapshot> systemSnapshot();
  Future<List<String>> wiredMacAddresses();
  Future<bool> setVolume(double level);

  /// Physical pixel of the text cursor in the focused window, or null when Windows doesn't
  /// know it.
  Future<({int x, int y})?> caretPosition();
  Future<bool> isOnAcPower();
  Future<void> keepAwake({required bool on});
  Future<bool> sleep();
}

class ChannelNativeShell implements NativeShell {
  ChannelNativeShell() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const MethodChannel _channel = MethodChannel('ard/shell');

  final StreamController<ShellEvent> _events = StreamController.broadcast();
  final StreamController<String> _menu = StreamController.broadcast();

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'menu') {
      _menu.add(call.arguments as String);
      return;
    }
    for (final event in ShellEvent.values) {
      if (event.name == call.method) _events.add(event);
    }
  }

  @override
  Stream<ShellEvent> get events => _events.stream;

  @override
  Stream<String> get menuSelections => _menu.stream;

  Future<void> _call(String method, [Map<String, Object?>? arguments]) =>
      _channel.invokeMethod<void>(method, arguments);

  Future<bool> _ask(String method, [Map<String, Object?>? arguments]) async =>
      await _channel.invokeMethod<bool>(method, arguments) ?? false;

  @override
  Future<void> showWindow() => _call('showWindow');

  @override
  Future<void> hideWindow() => _call('hideWindow');

  @override
  Future<void> setDarkFrame({required bool dark}) => _call('setDarkFrame', {'dark': dark});

  @override
  Future<void> quit() => _call('quit');

  @override
  Future<void> updateTray(TrayStatus status, String tooltip, List<TrayMenuEntry> menu) =>
      _call('updateTray', {
        'state': status.name,
        'tooltip': tooltip,
        'menu': [
          for (final entry in menu)
            {'id': entry.id, 'label': entry.label, 'default': entry.isDefault},
        ],
      });

  @override
  Future<void> notify(String title, String body) => _call('notify', {'title': title, 'body': body});

  @override
  Future<void> showPill({required String text, required String button, required bool screen}) =>
      _call('showPill', {'text': text, 'button': button, 'screen': screen});

  @override
  Future<void> hidePill() => _call('hidePill');

  @override
  Future<String?> pickFolder(String title) =>
      _channel.invokeMethod<String>('pickFolder', {'title': title});

  @override
  Future<String?> pickApp(String title, String filterName) =>
      _channel.invokeMethod<String>('pickApp', {'title': title, 'filter': filterName});

  @override
  Future<String?> readClipboard() => _channel.invokeMethod<String>('readClipboard');

  @override
  Future<bool> writeClipboard(String text) => _ask('writeClipboard', {'text': text});

  @override
  Future<SystemSnapshot> systemSnapshot() async => SystemSnapshot.fromMap(
    await _channel.invokeMapMethod<Object?, Object?>('systemSnapshot') ?? const {},
  );

  @override
  Future<List<String>> wiredMacAddresses() async =>
      await _channel.invokeListMethod<String>('wiredMacAddresses') ?? const [];

  @override
  Future<({int x, int y})?> caretPosition() async {
    final point = await _channel.invokeListMethod<int>('caretPosition');
    return point == null ? null : (x: point[0], y: point[1]);
  }

  @override
  Future<bool> setVolume(double level) => _ask('setVolume', {'level': level});

  @override
  Future<bool> isOnAcPower() => _ask('isOnAcPower');

  @override
  Future<void> keepAwake({required bool on}) => _call('keepAwake', {'on': on});

  @override
  Future<bool> sleep() => _ask('sleep');
}
