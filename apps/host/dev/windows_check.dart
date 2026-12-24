import 'package:ard_host/src/system/app_windows.dart';

/// Shows what the macro launcher sees of the running programs, without touching a window:
/// `dart run dev/windows_check.dart notepad.exe`.
void main(List<String> programs) {
  const windows = Win32AppWindows();
  // ignore_for_file: avoid_print
  print('in front: ${windows.programOf(windows.foreground)}, claude link: ${windows.hasClaude}');
  for (final program in programs) {
    final window = windows.windowOf(program);
    print('$program: ${window == 0 ? 'no window' : windows.programOf(window)}');
  }
}
