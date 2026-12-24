import '../core/app_log.dart';
import '../core/host_config.dart';
import '../input/input_events.dart';
import '../system/app_launcher.dart';
import '../system/cursor_source.dart';
import '../system/monitors.dart';
import '../system/native_shell.dart';
import '../system/power_control.dart';
import 'session_transport.dart';

/// Everything a session needs from the outside. Tests replace the parts that touch the
/// desktop.
class SessionServices {
  const SessionServices({
    required this.config,
    required this.shell,
    required this.monitors,
    required this.cursor,
    required this.injector,
    required this.launcher,
    required this.power,
    required this.createTransport,
    required this.receiveFolder,
    required this.monitorName,
    required this.onFilesSaved,
    required this.isLocked,
    required this.log,
  });

  final HostConfig Function() config;
  final NativeShell shell;
  final MonitorSource monitors;
  final CursorSource cursor;
  final InputInjector injector;
  final AppLauncher launcher;
  final PowerControl power;
  final TransportFactory createTransport;
  final String Function() receiveFolder;

  /// Name shown on the phone, in the language of the host.
  final String Function(DisplayMonitor monitor) monitorName;
  final void Function(List<String> names) onFilesSaved;

  /// True while Windows shows its lock screen, which can't be captured or controlled.
  final bool Function() isLocked;
  final AppLog log;
}
