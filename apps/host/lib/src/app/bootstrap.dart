import 'dart:io';
import 'dart:ui';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';

import '../core/app_log.dart';
import '../core/config_store.dart';
import '../core/host_paths.dart';
import '../core/identity_store.dart';
import '../input/send_input_injector.dart';
import '../session/rtc_session_transport.dart';
import '../system/app_launcher.dart';
import '../system/app_windows.dart';
import '../system/autostart.dart';
import '../system/cursor_source.dart';
import '../system/native_shell.dart';
import '../system/power_control.dart';
import '../system/win32_monitors.dart';
import 'host_runtime.dart';
import 'version.dart';

/// Builds the host from its real parts.
Future<HostRuntime> createRuntime() async {
  final startedAt = DateTime.now();
  final log = AppLog();
  final paths = HostPaths.fromEnvironment(Platform.environment);
  final store = ConfigStore(folder: paths.configFolder, defaultName: _computerName(), log: log);
  final config = ConfigController(await store.load(), save: store.save);
  final (:identity, :isNew) = await loadIdentity(
    const SecureSecretStore(),
    profile: paths.profile,
    log: log,
  );
  if (isNew && config.value.devices.isNotEmpty) {
    // These phones trust a key that no longer exists; they have to be paired again.
    await config.update((c) => c.copyWith(devices: []));
  }
  await initializeWebRtc();

  final shell = ChannelNativeShell();
  final macAddresses = await shell.wiredMacAddresses();
  const monitors = Win32MonitorSource();
  final injector = SendInputInjector(monitors);
  return HostRuntime(
    identity: identity,
    config: config,
    log: log,
    defaultReceiveFolder: paths.receiveFolder,
    systemLocale: () => PlatformDispatcher.instance.locale,
    platform: HostPlatform(
      shell: shell,
      monitors: monitors,
      cursor: Win32CursorSource(),
      injector: injector,
      launcher: ProcessAppLauncher(const Win32AppWindows()),
      power: WindowsPowerControl(shell),
      autostart: const RegistryAutostart(),
      createTransport: RtcSessionTransport.create,
      onDisplaysChanged: injector.refreshDesktop,
      createClient: ({required server, required deviceName, required replayGuard}) =>
          SignalingClient(
            identity: identity,
            server: server,
            deviceName: deviceName,
            kind: DeviceKind.host,
            appVersion: kAppVersion,
            macAddresses: macAddresses,
            replayGuard: replayGuard,
            keyFor: (id) => config.value.device(id)?.publicKey,
          ),
    ),
    startedAt: startedAt,
  );
}

String _computerName() {
  final name = Platform.localHostname.trim();
  if (name.isEmpty) return 'Windows PC';
  return name.length > 64 ? name.substring(0, 64) : name;
}
