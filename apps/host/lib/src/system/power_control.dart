import 'package:win32/win32.dart';

import 'native_shell.dart';

abstract interface class PowerControl {
  Future<bool> lock();
  Future<bool> sleep();
}

class WindowsPowerControl implements PowerControl {
  const WindowsPowerControl(this._shell);

  final NativeShell _shell;

  @override
  Future<bool> lock() async => LockWorkStation().value;

  @override
  Future<bool> sleep() => _shell.sleep();
}
