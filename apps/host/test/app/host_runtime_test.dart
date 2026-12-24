import 'dart:io';

import 'package:ard_host/src/app/host_runtime.dart';
import 'package:ard_host/src/app/shell_presenter.dart';
import 'package:ard_host/src/app/version.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/pairing/pairing_controller.dart';
import 'package:ard_host/src/system/native_shell.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  final server = Uri.parse('https://ard.example.ts.net');
  late DeviceIdentity phone;

  setUp(() async => phone = await DeviceIdentity.generate());

  Future<RuntimeBench> online({List<PairedDevice> devices = const []}) async {
    final bench = await RuntimeBench.create(
      config: HostConfig(deviceName: 'Dizüstü', server: server, devices: devices),
    );
    addTearDown(bench.runtime.dispose);
    await bench.goOnline();
    return bench;
  }

  Future<FakeTransport> connect(RuntimeBench bench, {SessionMode mode = SessionMode.screen}) async {
    await bench.fromPhone(phone, SessionRequest(sessionId: newId(), mode: mode));
    final transports = bench.session.transports;
    await until(() => transports.all.isNotEmpty && transports.last.opened.isNotEmpty);
    transports.last.connect();
    await until(() => transports.last.control.isNotEmpty);
    return transports.last;
  }

  test('pairs through the relay and accepts a session afterwards', () async {
    final bench = await online();
    final HostRuntime(:pairing, :config) = bench.runtime;
    await pairing.start();
    final code = (pairing.value as PairingWaiting).code;
    await bench.fromPhone(
      phone,
      PairRequest(
        publicKey: phone.publicKey,
        name: 'Telefon',
        proof: code.requestProof(client: phone.publicKey, clientName: 'Telefon'),
      ),
      to: code.address,
    );
    await until(() => pairing.value is PairingApproval);
    expect(bench.shell.calls, contains('showWindow'));
    expect(config.value.devices, isEmpty);
    await pairing.approve();
    expect(config.value.devices.single.id, phone.deviceId);
    await until(() => bench.relay.ofType(SignalType.pairAccept).isNotEmpty);

    await connect(bench);
    expect(config.value.devices.single.lastSessionAt, isNotNull);
  });

  test('shows every session in the tray and on the bar, and ends it from there', () async {
    final bench = await online(devices: [paired(phone)]);
    await until(() => bench.shell.tray == TrayStatus.ready);
    final transport = await connect(bench);
    expect(bench.shell.pill, (text: 'Telefon ekranı görüyor', button: 'Bitir', screen: true));
    expect(bench.shell.tray, TrayStatus.session);
    expect(bench.shell.menu.map((e) => e.id), contains(TrayAction.endSession.name));

    bench.shell.eventSink.add(ShellEvent.endSession);
    await until(() => transport.closed);
    expect(bench.shell.pill, isNull);
    expect(bench.shell.tray, TrayStatus.ready);
    await until(() => bench.relay.ofType(SignalType.sessionEnd).isNotEmpty);
    final end = SessionEnd.fromJson(bench.relay.ofType(SignalType.sessionEnd).single.reader);
    expect(end.reason, SessionEndReason.hostEnded);
  });

  test('a data session is named differently', () async {
    final bench = await online(devices: [paired(phone)]);
    await connect(bench, mode: SessionMode.data);
    expect(bench.shell.pill!.text, 'Telefon bağlı, ekran paylaşılmıyor');
    expect(bench.shell.pill!.screen, isFalse);
  });

  test('without an indicator there is no session', () async {
    final bench = await online(devices: [paired(phone)]);
    bench.shell.pillFails = true;
    await bench.fromPhone(phone, const SessionRequest(sessionId: 's', mode: SessionMode.screen));
    await until(() => bench.relay.ofType(SignalType.sessionEnd).isNotEmpty);
    expect(bench.runtime.sessions.value, isNull);
  });

  test('revoking works offline and reaches the server later', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    await bench.relay.drop();
    await until(() => !bench.runtime.link.value.isOnline);
    await bench.runtime.revoke(phone.deviceId);
    expect(transport.closed, isTrue);
    expect(bench.runtime.config.value.devices, isEmpty);
    expect(bench.relay.ofType(SignalType.pairRevoke), isEmpty);

    bench.relay.reachable = true;
    bench.runtime.link.retryNow();
    await until(() => bench.runtime.link.value.isOnline);
    final peer = PeerPresence(
      deviceId: phone.deviceId,
      name: 'Telefon',
      kind: DeviceKind.client,
      online: true,
    );
    bench.relay.say(SignalType.presence, PresenceUpdate([peer], full: true).toJson());
    await until(() => bench.relay.ofType(SignalType.pairRevoke).isNotEmpty);
    final revoke = PairRevoke.fromJson(bench.relay.ofType(SignalType.pairRevoke).single.reader);
    expect(revoke.peerId, phone.deviceId);
    // It can't come back with its old key.
    await bench.fromPhone(phone, const SessionRequest(sessionId: 's', mode: SessionMode.data));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bench.runtime.sessions.value, isNull);
  });

  test('a phone that left is removed', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    bench.relay.say(SignalType.pairRevoked, PairRevoke(phone.deviceId).toJson());
    await until(() => bench.runtime.config.value.devices.isEmpty);
    await until(() => transport.closed);
  });

  test('the list after login only removes pairings of the same server', () async {
    final other = await DeviceIdentity.generate();
    final fresh = await DeviceIdentity.generate();
    final bench = await online(
      devices: [
        paired(phone),
        PairedDevice(
          publicKey: other.publicKey,
          name: 'Demo',
          pairedAt: DateTime(2026),
          server: 'http://192.168.1.5:8080',
        ),
        paired(fresh, name: 'Yeni', at: DateTime.now()),
      ],
    );
    bench.relay.say(SignalType.presence, const PresenceUpdate([], full: true).toJson());
    await until(() => bench.runtime.config.value.devices.length == 2);
    expect(bench.runtime.config.value.devices.map((d) => d.name), ['Demo', 'Yeni']);
  });

  test('closing the window hides it, explains that once and drops the code', () async {
    final bench = await online();
    await bench.runtime.pairing.start();
    bench.shell.eventSink
      ..add(ShellEvent.windowClosed)
      ..add(ShellEvent.windowClosed);
    await pumpEventQueue();
    expect(bench.shell.notifications, hasLength(1));
    expect(bench.runtime.pairing.value, isA<PairingIdle>());
    expect(bench.shell.calls, isNot(contains('quit')));
  });

  test('keeps the PC awake only while it is plugged in and allowed', () async {
    final bench = await online();
    expect(bench.shell.awake, isTrue);
    bench.shell
      ..onAcPower = false
      ..eventSink.add(ShellEvent.powerSourceChanged);
    await until(() => !bench.shell.awake);
    bench.shell
      ..onAcPower = true
      ..eventSink.add(ShellEvent.powerSourceChanged);
    await until(() => bench.shell.awake);
    await bench.runtime.config.update((c) => c.copyWith(keepAwake: false));
    expect(bench.shell.awake, isFalse);
  });

  test('tells the phone about changed permissions', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    await bench.runtime.config.update((c) => c.copyWith(clipboardSync: false));
    expect(transport.last<HostInfo>().clipboardEnabled, isFalse);
  });

  test('tells the phone that the PC is locked, also when it connects later', () async {
    final bench = await online(devices: [paired(phone)]);
    bench.shell.eventSink.add(ShellEvent.locked);
    final transport = await connect(bench);
    await until(() => transport.control.whereType<ActionResult>().isNotEmpty);
    expect(transport.last<ActionResult>().code, 'locked');
    bench.shell.eventSink.add(ShellEvent.unlocked);
    expect(transport.last<ActionResult>().code, 'unlocked');
  });

  test('replaces the connection after sleep and once after the network changed', () async {
    final bench = await online();
    expect(bench.relay.connections, 1);
    bench.shell.eventSink.add(ShellEvent.resumed);
    await until(() => bench.relay.connections == 2 && bench.runtime.link.value.isOnline);
    for (var i = 0; i < 5; i++) {
      bench.shell.eventSink.add(ShellEvent.networkChanged);
    }
    await until(() => bench.relay.connections == 3 && bench.runtime.link.value.isOnline);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(bench.relay.connections, 3);
  });

  test('a session hears when the server is back', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    await bench.relay.drop();
    await until(() => !bench.runtime.link.value.isOnline);
    bench.relay.reachable = true;
    bench.runtime.link.retryNow();
    await until(() => transport.signalingReturns == 1);
  });

  test('stays awake when Windows refuses to sleep', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    bench.session.power.sleeps = false;
    final before = bench.shell.awakeRequests;
    transport.receive(const PowerCommand(ref: 'r', action: PowerAction.sleep));
    await until(() => bench.session.power.calls.contains('sleep'));
    await until(() => bench.shell.awakeRequests == before + 1);
    expect(bench.shell.awake, isTrue);
  });

  test('releases a key when the PC is unlocked, although the session is over', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    transport.receive(const KeyStroke(key: RemoteKey.ctrl, down: true));
    final injector = bench.session.injector..accepts = false;
    bench.shell.eventSink.add(ShellEvent.locked);
    await bench.runtime.sessions.end(SessionEndReason.hostEnded);
    injector
      ..take()
      ..accepts = true;
    bench.shell.eventSink.add(ShellEvent.unlocked);
    expect('${injector.events}', '[vk11-]');
  });

  test('a connected phone can not widen its rights or let another phone in', () async {
    final bench = await online(devices: [paired(phone)]);
    final runtime = bench.runtime;
    await connect(bench);
    expect(
      await runtime.changePermissions((c) => c.copyWith(receiveFolder: r'C:\Windows')),
      isFalse,
    );
    expect(runtime.config.value.receiveFolder, isNull);
    bench.shell.menuSink.add(TrayAction.pair.name);
    await until(() => runtime.pairing.value is PairingFailed);
    expect(bench.relay.ofType(SignalType.pairOpen), isEmpty);

    await runtime.sessions.end(SessionEndReason.hostEnded);
    expect(await runtime.changePermissions((c) => c.copyWith(receiveFolder: r'D:\x')), isTrue);
    await runtime.pairing.start();
    expect(runtime.pairing.value, isA<PairingWaiting>());
  });

  test('ends the session before quitting', () async {
    final bench = await online(devices: [paired(phone)]);
    final transport = await connect(bench);
    bench.shell.menuSink.add(TrayAction.quit.name);
    await until(() => bench.shell.calls.contains('quit'));
    expect(transport.closed, isTrue);
  });

  test('the version in the code is the one of the package', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line, 'version: $kAppVersion+1');
  });
}
