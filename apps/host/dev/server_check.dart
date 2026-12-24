// Runs the complete host, as `main` builds it, against a real server, with a scripted phone
// that also talks to that server: login, pairing, sessions, wake-up of the link and
// revocation. Needs ARD_PROFILE (so it never touches the real settings) and ARD_SERVER.
import 'dart:async';
import 'dart:io';

import 'package:ard_host/src/app/bootstrap.dart';
import 'package:ard_host/src/app/providers.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/pairing/pairing_controller.dart';
import 'package:ard_host/src/ui/host_app.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'src/report.dart';
import 'src/scripted_phone.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runChecks(_run);
}

Future<void> _run(Directory folder) async {
  final server = parseServerUrl(Platform.environment['ARD_SERVER'] ?? '');
  if ((Platform.environment['ARD_PROFILE'] ?? '').isEmpty) throw StateError('ARD_PROFILE is empty');
  final runtime = await createRuntime();
  await runtime.config.update(
    (_) => HostConfig(
      deviceName: 'Dizüstü',
      server: server,
      receiveFolder: folder.path,
      clipboardSync: false,
      keepAwake: false,
      closeHintShown: true,
    ),
  );
  runApp(
    ProviderScope(overrides: [runtimeProvider.overrideWithValue(runtime)], child: const HostApp()),
  );
  final watch = Stopwatch()..start();
  await runtime.start();
  await _until(() => runtime.link.value.isOnline);
  check('host logs in', true, '${watch.elapsedMilliseconds} ms');

  // The phone starts without knowing the host, as after installing the app.
  final identity = await DeviceIdentity.generate();
  DevicePublicKey? hostKey;
  Future<SignalingClient> phoneOnline() async {
    final signaling = SignalingClient(
      identity: identity,
      server: server,
      deviceName: 'Telefon',
      kind: DeviceKind.client,
      appVersion: '1.0.0',
      keyFor: (id) => id == hostKey?.deviceId ? hostKey : null,
    )..start();
    await _until(() => signaling.status == SignalingStatus.online);
    return signaling;
  }

  final signaling = await phoneOnline();

  Future<PairingState> requestPairing({bool wrongCode = false}) async {
    await runtime.pairing.start();
    final link = (runtime.pairing.value as PairingWaiting).link;
    // A person needs seconds to scan the code. Without a pause the request of this phone can
    // reach the server before the code does, because they use different connections.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final code = wrongCode ? PairingCode.generate() : link.code;
    final payload = PairRequest(
      publicKey: identity.publicKey,
      name: 'Telefon',
      proof: code.requestProof(client: identity.publicKey, clientName: 'Telefon'),
    );
    final answer = signaling.pairing.first;
    await signaling.send(link.code.address, payload);
    await _until(() => runtime.pairing.value is! PairingWaiting);
    if (!wrongCode) await runtime.pairing.approve();
    final envelope = await answer.timeout(const Duration(seconds: 5));
    if (envelope.type == SignalType.pairAccept) {
      final accept = await verifyPairAccept(
        envelope,
        code: link.code,
        client: identity.publicKey,
        hostKey: link.hostKey,
      );
      hostKey = accept.publicKey;
    }
    return runtime.pairing.value;
  }

  check('wrong code is refused', await requestPairing(wrongCode: true) is PairingFailed);
  check('nothing was stored', runtime.config.value.devices.isEmpty);
  check('pairing', await requestPairing() is PairingDone);
  check('phone is stored', runtime.config.value.device(identity.deviceId) != null);
  await Future<void>.delayed(const Duration(seconds: 1));
  check(
    'the list from the server keeps it',
    runtime.config.value.device(identity.deviceId) != null,
  );
  await runtime.pairing.cancel();

  final phone = ScriptedPhone((payload) => signaling.send(hostKey!.deviceId, payload));
  signaling.messages.listen(phone.onSignal);
  final ready = await phone.connect(SessionMode.screen);
  check('screen session', phone.stream != null, 'ready $ready ms');
  check('host shows it', runtime.sessions.value?.deviceName == 'Telefon');
  await phone.leave(until: () => runtime.sessions.value == null);

  final dataReady = await phone.connect(SessionMode.data);
  check('data session', true, 'ready $dataReady ms');
  await phone.waitFor(() => phone.telemetry != null);
  check('telemetry without a picture', phone.stream == null);

  // The owner removes the phone while it is connected.
  final notice = signaling.revocations.first;
  await runtime.revoke(identity.deviceId);
  await phone.waitFor(() => phone.ended != null);
  check('session ends with the pairing', phone.ended == SessionEndReason.revoked);
  check('server tells the phone', await notice == runtime.identity.deviceId);
  check('key is gone', runtime.config.value.devices.isEmpty);
  final error = signaling.relayErrors.first;
  await signaling.send(
    hostKey!.deviceId,
    const SessionRequest(sessionId: 'x', mode: SessionMode.data),
  );
  check('server refuses the phone now', (await error).code == 'not_paired');
  await signaling.dispose();
  await runtime.dispose();
  note('      log: ${runtime.log.entries.map((e) => '${e.area}:${e.code}').join(' ')}');
}

Future<void> _until(bool Function() condition) async {
  final watch = Stopwatch()..start();
  while (!condition()) {
    if (watch.elapsed > const Duration(seconds: 15)) throw TimeoutException('waited too long');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
