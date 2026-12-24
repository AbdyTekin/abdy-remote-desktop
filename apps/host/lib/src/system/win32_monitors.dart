import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'monitors.dart';

/// Reads the displays with `EnumDisplayMonitors`.
///
/// libwebrtc names a screen by its index in `EnumDisplayDevices`, counting inactive
/// outputs too, so the index isn't simply 0, 1, 2. The device name joins the two lists.
class Win32MonitorSource implements MonitorSource {
  const Win32MonitorSource();

  @override
  List<DisplayMonitor> monitors() {
    final indexes = _deviceIndexes();
    final found = <DisplayMonitor>[];
    final callback = NativeCallable<MONITORENUMPROC>.isolateLocal((
      Pointer monitor,
      Pointer _,
      Pointer<RECT> _,
      int _,
    ) {
      final info = _read(HMONITOR(monitor), indexes);
      if (info != null) found.add(info);
      return TRUE;
    }, exceptionalReturn: FALSE);
    try {
      EnumDisplayMonitors(null, null, callback.nativeFunction, const LPARAM(0));
    } finally {
      callback.close();
    }
    found.sort((a, b) => int.parse(a.id).compareTo(int.parse(b.id)));
    return [
      for (final (index, m) in found.indexed)
        DisplayMonitor(
          id: m.id,
          number: index + 1,
          left: m.left,
          top: m.top,
          width: m.width,
          height: m.height,
          primary: m.primary,
        ),
    ];
  }

  static Map<String, int> _deviceIndexes() => using((arena) {
    final device = arena<DISPLAY_DEVICE>();
    final result = <String, int>{};
    for (var index = 0; ; index++) {
      device.ref.cb = sizeOf<DISPLAY_DEVICE>();
      if (!EnumDisplayDevices(null, index, device, 0)) return result;
      if (device.ref.StateFlags & DISPLAY_DEVICE_ACTIVE != 0) {
        result[device.ref.DeviceName] = index;
      }
    }
  });

  static DisplayMonitor? _read(HMONITOR monitor, Map<String, int> indexes) => using((arena) {
    final info = arena<MONITORINFOEX>();
    info.ref.monitorInfo.cbSize = sizeOf<MONITORINFOEX>();
    if (!GetMonitorInfo(monitor, info.cast())) return null;
    final index = indexes[info.ref.szDevice];
    if (index == null) return null;
    final area = info.ref.monitorInfo.rcMonitor;
    return DisplayMonitor(
      id: '$index',
      number: 0,
      left: area.left,
      top: area.top,
      width: area.right - area.left,
      height: area.bottom - area.top,
      primary: info.ref.monitorInfo.dwFlags & MONITORINFOF_PRIMARY != 0,
    );
  });
}
