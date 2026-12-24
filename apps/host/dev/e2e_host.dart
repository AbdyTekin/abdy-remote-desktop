// The real host with its real window, for an end-to-end run with the Android app on an
// emulator when nobody sits at the PC. It opens pairing by itself, writes the one-time code
// to <folder>/code.txt and approves the phone that knows it. Development only: needs
// ARD_PROFILE, and refuses any server that isn't on this computer.
import 'dart:async';
import 'dart:io';

import 'package:ard_host/src/app/bootstrap.dart';
import 'package:ard_host/src/app/providers.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/pairing/pairing_controller.dart';
import 'package:ard_host/src/ui/host_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if ((Platform.environment['ARD_PROFILE'] ?? '').isEmpty) throw StateError('ARD_PROFILE is empty');
  final folder = Directory(Platform.environment['ARD_E2E_FOLDER'] ?? '');
  if (!folder.existsSync()) throw StateError('ARD_E2E_FOLDER does not exist');
  final shared = Directory('${folder.path}\\shared')..createSync();
  final received = Directory('${folder.path}\\received')..createSync();

  final runtime = await createRuntime();
  await runtime.config.update(
    (current) => HostConfig(
      deviceName: 'Dizüstü',
      server: Uri.parse('http://127.0.0.1:8080'),
      devices: current.devices,
      receiveFolder: received.path,
      folders: [SharedFolder(name: 'Belgeler', path: shared.path)],
      apps: const [
        ApprovedApp(id: 'notepad', name: 'Not Defteri', path: r'C:\Windows\System32\notepad.exe'),
      ],
      clipboardSync: false,
      keepAwake: false,
      closeHintShown: true,
    ),
  );
  runApp(
    ProviderScope(overrides: [runtimeProvider.overrideWithValue(runtime)], child: const HostApp()),
  );
  Timer.periodic(const Duration(seconds: 1), (_) {
    File('${folder.path}\\host.log').writeAsStringSync(
      runtime.log.entries.map((e) => '${e.time.toIso8601String()} ${e.area}:${e.code}\n').join(),
    );
  });
  runtime.pairing.addListener(() {
    if (runtime.pairing.value is PairingApproval) unawaited(runtime.pairing.approve());
  });
  await runtime.start();
  while (!runtime.link.value.isOnline) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  if (runtime.config.value.devices.isEmpty) {
    await runtime.pairing.start();
    final state = runtime.pairing.value;
    if (state is PairingWaiting) {
      File('${folder.path}\\code.txt').writeAsStringSync(state.code.display);
    }
  }
}
