import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart';

/// Windows of other programs, by handle; 0 stands for none. Programs are named by their
/// file name in lower case.
abstract interface class AppWindows {
  int get foreground;
  String? programOf(int window);

  /// The topmost main window of [program].
  int windowOf(String program);
  void activate(int window);

  /// Lets a program that is started next come to the front by itself.
  void allowForeground();

  /// Opens a `claude:` link with the program registered for it. Refuses every other scheme.
  bool openLink(Uri link);

  bool get hasClaude;
}

class Win32AppWindows implements AppWindows {
  const Win32AppWindows();

  @override
  int get foreground => GetForegroundWindow().address;

  @override
  String? programOf(int window) => using((arena) {
    final processId = arena<Uint32>();
    GetWindowThreadProcessId(HWND(Pointer.fromAddress(window)), processId);
    if (processId.value == 0) return null;
    final process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, processId.value).value;
    if (process.address == 0) return null;
    const capacity = 1024;
    final name = arena<Uint16>(capacity).cast<Utf16>();
    final length = arena<Uint32>()..value = capacity;
    final isKnown = QueryFullProcessImageName(
      process,
      PROCESS_NAME_WIN32,
      PWSTR(name),
      length,
    ).value;
    CloseHandle(process);
    return isKnown
        ? p.windows.basename(name.toDartString(length: length.value)).toLowerCase()
        : null;
  });

  @override
  int windowOf(String program) {
    var found = 0;
    var hidden = 0;
    // From the topmost window down.
    final callback = NativeCallable<WNDENUMPROC>.isolateLocal((Pointer window, int _) {
      final handle = HWND(window);
      if (!_isMainWindow(handle) || programOf(window.address) != program) return TRUE;
      if (_isCloaked(handle)) {
        // On another virtual desktop, or a Store app that Windows keeps asleep.
        if (hidden == 0) hidden = window.address;
        return TRUE;
      }
      found = window.address;
      return FALSE;
    }, exceptionalReturn: FALSE);
    try {
      EnumWindows(callback.nativeFunction, const LPARAM(0));
    } finally {
      callback.close();
    }
    return found != 0 ? found : hidden;
  }

  static bool _isMainWindow(HWND window) =>
      IsWindowVisible(window) &&
      GetWindow(window, GW_OWNER).value.address == 0 &&
      GetWindowTextLength(window).value > 0 &&
      !_isDesktop(window);

  /// Explorer also owns the desktop itself.
  static bool _isDesktop(HWND window) => using((arena) {
    final name = arena<Uint16>(64).cast<Utf16>();
    final length = GetClassName(window, PWSTR(name), 64).value;
    return const {
      'Progman',
      'WorkerW',
      'Shell_TrayWnd',
    }.contains(name.toDartString(length: length));
  });

  static bool _isCloaked(HWND window) => using((arena) {
    final cloaked = arena<Uint32>();
    try {
      DwmGetWindowAttribute(window, DWMWA_CLOAKED, cloaked, sizeOf<Uint32>());
    } on WindowsException {
      return false;
    }
    return cloaked.value != 0;
  });

  @override
  void activate(int window) {
    final handle = HWND(Pointer.fromAddress(window));
    if (IsIconic(handle)) ShowWindow(handle, SW_RESTORE);
    allowForeground();
    SetForegroundWindow(handle);
  }

  /// Windows lets a program set the foreground window after it has sent the last input. An
  /// empty mouse movement counts and has no other effect.
  @override
  void allowForeground() => using((arena) {
    final input = arena<INPUT>()..ref.type = INPUT_MOUSE;
    input.ref.mi.dwFlags = MOUSEEVENTF_MOVE;
    SendInput(1, input, sizeOf<INPUT>());
    AllowSetForegroundWindow(_anyProcess);
  });

  static const int _anyProcess = 0xFFFFFFFF;

  @override
  bool openLink(Uri link) {
    if (!link.isScheme('claude') || !hasClaude) return false;
    allowForeground();
    return using((arena) {
      final result = ShellExecute(
        null,
        arena.pcwstr('open'),
        arena.pcwstr('$link'),
        null,
        null,
        SW_SHOWNORMAL,
      );
      // Documented: values up to 32 are errors.
      return result.address > 32;
    });
  }

  @override
  bool get hasClaude => using((arena) {
    final key = arena<Pointer>();
    final result = RegOpenKeyEx(HKEY_CLASSES_ROOT, arena.pcwstr('claude'), 0, KEY_READ, key);
    if (result != ERROR_SUCCESS) return false;
    RegCloseKey(HKEY(key.value));
    return true;
  });
}
