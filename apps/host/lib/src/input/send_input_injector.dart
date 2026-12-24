import 'dart:ffi';
import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../system/monitors.dart';
import 'input_events.dart';

/// Injects events with `SendInput`, the only supported way for a normal program.
///
/// Windows refuses it while a window with administrator rights has the focus (K-01).
class SendInputInjector implements InputInjector {
  SendInputInjector(this._monitors);

  /// Long texts go in pieces; a single huge call would make some programs drop letters.
  static const int _batchSize = 128;

  final MonitorSource _monitors;
  final Pointer<INPUT> _buffer = calloc<INPUT>(_batchSize);
  VirtualDesktop? _desktop;

  /// Must be called when displays were added, moved or resized.
  void refreshDesktop() => _desktop = null;

  @override
  bool send(List<InputEvent> events) {
    var delivered = true;
    for (var start = 0; start < events.length; start += _batchSize) {
      final count = min(_batchSize, events.length - start);
      for (var i = 0; i < count; i++) {
        _fill(_buffer + i, events[start + i]);
      }
      if (SendInput(count, _buffer, sizeOf<INPUT>()).value != count) delivered = false;
    }
    return delivered && !_isForegroundElevated();
  }

  void _fill(Pointer<INPUT> target, InputEvent event) {
    final input = target.ref;
    switch (event) {
      case MoveEvent(:final pixel):
        final desktop = _desktop ??= VirtualDesktop.around(_monitors.monitors());
        final point = desktop.normalize(pixel);
        _mouse(
          input,
          MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK,
          dx: point.x,
          dy: point.y,
        );
      case ButtonEvent(:final button, :final down):
        _mouse(input, _buttonFlag(button, down: down));
      case WheelEvent(:final delta, :final horizontal):
        _mouse(input, horizontal ? MOUSEEVENTF_HWHEEL : MOUSEEVENTF_WHEEL, data: delta);
      case KeyEvent(:final key, :final down):
        input.type = INPUT_KEYBOARD;
        input.ki
          ..wVk = VIRTUAL_KEY(key.code)
          ..wScan = _scanCode(key)
          ..time = 0
          ..dwExtraInfo = 0
          ..dwFlags = KEYBD_EVENT_FLAGS(
            (key.extended ? KEYEVENTF_EXTENDEDKEY : 0) | (down ? 0 : KEYEVENTF_KEYUP),
          );
      case UnicodeEvent(:final codeUnit, :final down):
        input.type = INPUT_KEYBOARD;
        input.ki
          ..wVk = const VIRTUAL_KEY(0)
          ..wScan = codeUnit
          ..time = 0
          ..dwExtraInfo = 0
          ..dwFlags = KEYBD_EVENT_FLAGS(KEYEVENTF_UNICODE | (down ? 0 : KEYEVENTF_KEYUP));
    }
  }

  void _mouse(INPUT input, int flags, {int dx = 0, int dy = 0, int data = 0}) {
    input.type = INPUT_MOUSE;
    input.mi
      ..dx = dx
      ..dy = dy
      ..mouseData = data & 0xFFFFFFFF
      ..time = 0
      ..dwExtraInfo = 0
      ..dwFlags = MOUSE_EVENT_FLAGS(flags);
  }

  /// `SendInput` works with physical buttons. When the owner has swapped them in the
  /// Windows settings, the main button is the right one.
  int _buttonFlag(MouseButton button, {required bool down}) {
    final swapped = GetSystemMetrics(SM_SWAPBUTTON) != 0;
    return switch (button) {
      MouseButton.middle => down ? MOUSEEVENTF_MIDDLEDOWN : MOUSEEVENTF_MIDDLEUP,
      _ when (button == MouseButton.left) != swapped =>
        down ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP,
      _ => down ? MOUSEEVENTF_RIGHTDOWN : MOUSEEVENTF_RIGHTUP,
    };
  }

  /// Games and remote sessions read the hardware code instead of the virtual key.
  int _scanCode(VirtualKey key) {
    const printScreen = 0x2C;
    // MapVirtualKey gives the code of Alt+PrintScreen for this key.
    if (key.code == printScreen) return 0x37;
    return MapVirtualKey(key.code, MAPVK_VK_TO_VSC);
  }

  HWND? _lastForeground;
  bool _lastElevated = false;

  /// `SendInput` reports success even when a window with higher rights swallows the
  /// event, so the focused window is checked as well. The answer is cached per window.
  bool _isForegroundElevated() {
    final window = GetForegroundWindow();
    if (window == _lastForeground) return _lastElevated;
    _lastForeground = window;
    return _lastElevated = window.address != 0 && _isElevated(window);
  }

  static bool _isElevated(HWND window) => using((arena) {
    final processId = arena<Uint32>();
    GetWindowThreadProcessId(window, processId);
    final process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, processId.value);
    if (process.value.address == 0) return false;
    final token = arena<Pointer>();
    final opened = OpenProcessToken(process.value, TOKEN_QUERY, token);
    CloseHandle(process.value);
    if (opened.value) {
      CloseHandle(HANDLE(token.value));
      return false;
    }
    // A normal process may not look at the token of an elevated one.
    return opened.error == ERROR_ACCESS_DENIED;
  });
}
