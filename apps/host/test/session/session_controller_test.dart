import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/input/input_events.dart';
import 'package:ard_host/src/session/session_controller.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late DeviceIdentity phone;
  late DeviceIdentity tablet;
  late SessionBench bench;
  late List<(String to, SignalPayload payload)> sent;
  late List<String> connected;
  late SessionController sessions;

  setUp(() async {
    phone = await DeviceIdentity.generate();
    tablet = await DeviceIdentity.generate();
    bench = SessionBench(
      config: HostConfig(
        deviceName: 'Dizüstü',
        devices: [
          paired(phone),
          paired(tablet, name: 'Tablet'),
        ],
        apps: const [ApprovedApp(id: 'n', name: 'Not Defteri', path: r'C:\n.exe')],
      ),
    );
    sent = [];
    connected = [];
    sessions = SessionController(
      services: bench.services,
      onConnected: (id, _) => connected.add(id),
      connectTimeout: const Duration(milliseconds: 200),
      send: (to, payload) async {
        sent.add((to, payload));
        return Envelope.signed(identity: phone, type: payload.type, to: to, payload: const {});
      },
    );
  });

  tearDown(() => sessions.end(SessionEndReason.shuttingDown));

  Future<void> deliver(DeviceIdentity from, SignalPayload payload) async => sessions.handle(
    await Envelope.signed(
      identity: from,
      type: payload.type,
      to: 'host',
      payload: payload.toJson(),
    ),
  );

  Future<FakeTransport> connect(
    DeviceIdentity from, {
    String id = 's1',
    SessionMode mode = SessionMode.screen,
    String? monitorId,
    bool audio = false,
  }) async {
    final count = bench.transports.all.length;
    unawaited(
      deliver(from, SessionRequest(sessionId: id, mode: mode, monitorId: monitorId, audio: audio)),
    );
    await until(() => bench.transports.all.length > count && bench.transports.last.sessionId == id);
    final transport = bench.transports.last;
    await until(() => transport.opened.isNotEmpty);
    transport.connect();
    await until(() => transport.control.isNotEmpty);
    return transport;
  }

  List<T> replies<T extends SignalPayload>() => [
    for (final (_, payload) in sent)
      if (payload is T) payload,
  ];

  group('arbitration', () {
    test('is visible before anything is captured', () async {
      final transportsWhenShown = <int>[];
      sessions.addListener(() => transportsWhenShown.add(bench.transports.all.length));
      await connect(phone);
      expect(transportsWhenShown.first, 0);
      expect(sessions.value!.deviceName, 'Telefon');
    });

    test('another phone is told that the PC is busy', () async {
      final first = await connect(phone);
      await deliver(tablet, const SessionRequest(sessionId: 's2', mode: SessionMode.screen));
      expect(replies<SessionReject>().single.reason, SessionRejectReason.busy);
      expect(sent.last.$1, tablet.deviceId);
      expect(first.closed, isFalse);
      expect(sessions.value!.sessionId, 's1');
    });

    test('the same phone replaces its older session', () async {
      final first = await connect(phone);
      final second = await connect(phone, id: 's2', mode: SessionMode.data);
      expect(replies<SessionEnd>().single.reason, SessionEndReason.replaced);
      expect(replies<SessionEnd>().single.sessionId, 's1');
      expect(first.closed, isTrue);
      expect(second.closed, isFalse);
      expect(sessions.value!.sessionId, 's2');
    });

    test('a revoked phone loses its session and gets no new one', () async {
      final transport = await connect(phone);
      await bench.config.update((c) => c.withoutDevice(phone.deviceId));
      await sessions.onRevoked(phone.deviceId);
      expect(transport.closed, isTrue);
      expect(sessions.value, isNull);
      expect(replies<SessionEnd>().single.reason, SessionEndReason.revoked);
      await deliver(phone, const SessionRequest(sessionId: 's2', mode: SessionMode.screen));
      expect(sessions.value, isNull);
      expect(bench.transports.all, hasLength(1));
    });

    test('messages of another phone or session are not passed on', () async {
      final transport = await connect(phone);
      await deliver(tablet, const SessionEnd(sessionId: 's1', reason: SessionEndReason.clientLeft));
      await deliver(phone, const SessionEnd(sessionId: 'old', reason: SessionEndReason.clientLeft));
      await deliver(tablet, const SessionDescription.answer(sessionId: 's1', sdp: 'x'));
      expect(sessions.value, isNotNull);
      expect(transport.signals, isEmpty);
      await deliver(phone, const SessionDescription.answer(sessionId: 's1', sdp: 'x'));
      expect(transport.signals, hasLength(1));
    });

    test('a restart of a forgotten session is answered', () async {
      await deliver(phone, const SessionRestart('gone'));
      expect(replies<SessionEnd>().single.reason, SessionEndReason.connectionLost);
    });

    test('gives up when the phone never connects', () async {
      unawaited(deliver(phone, const SessionRequest(sessionId: 's', mode: SessionMode.screen)));
      await until(() => replies<SessionEnd>().isNotEmpty);
      expect(replies<SessionEnd>().single.reason, SessionEndReason.connectionLost);
      await until(() => bench.transports.last.closed);
      expect(connected, isEmpty);
    });

    test('explains a failed capture and is free again', () async {
      bench.transports.captureFails = true;
      await deliver(phone, const SessionRequest(sessionId: 's', mode: SessionMode.screen));
      expect(replies<SessionReject>().single.reason, SessionRejectReason.captureFailed);
      expect(sessions.value, isNull);
      bench.transports.captureFails = false;
      await connect(tablet, id: 's2');
      expect(connected, [tablet.deviceId]);
    });

    test('ends when the link is gone, without leaving keys pressed', () async {
      final transport = await connect(phone);
      transport.receive(const KeyStroke(key: RemoteKey.ctrl, down: true));
      transport.setState(LinkState.reconnecting);
      expect('${bench.injector.take()}', '[vk11+, vk11-]');
      expect(sessions.value!.state, LinkState.reconnecting);
      transport.setState(LinkState.closed);
      await until(() => transport.closed);
      expect(sessions.value, isNull);
    });

    test('releases keys and buttons when the phone leaves', () async {
      final transport = await connect(phone);
      transport
        ..receive(const KeyStroke(key: RemoteKey.shift, down: true))
        ..receive(const PointerButton(button: MouseButton.left, down: true, x: 0, y: 0));
      bench.injector.take();
      await deliver(phone, const SessionEnd(sessionId: 's1', reason: SessionEndReason.clientLeft));
      expect('${bench.injector.events}', '[vk10-, left-]');
      expect(replies<SessionEnd>(), isEmpty);
    });
  });

  group('session', () {
    test('introduces itself first, then sends telemetry', () async {
      final transport = await connect(phone);
      final info = transport.control.first as HostInfo;
      expect(info.name, 'Dizüstü');
      expect(info.monitors.map((m) => m.name), ['Ekran 1', 'Ekran 2']);
      expect(info.activeMonitorId, '0');
      expect(info.apps.single.id, 'n');
      expect(info.audioAvailable, isTrue);
      expect(info.fileBrowsing, isFalse);
      await until(() => transport.stats.whereType<Telemetry>().isNotEmpty);
      await until(() => transport.stats.whereType<CursorPosition>().isNotEmpty);
      final cursor = transport.stats.whereType<CursorPosition>().first;
      expect(cursor.x, closeTo(0.5, 0.001));
      expect(cursor.visible, isTrue);
      expect(connected, [phone.deviceId]);
    });

    test('tells where the text appears while the phone types', () async {
      final transport = await connect(phone);
      CursorPosition last() => transport.stats.whereType<CursorPosition>().last;
      bench.shell.caret = (x: 0, y: 1439);
      await until(() => transport.stats.whereType<CursorPosition>().isNotEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(last().caret, isNull, reason: 'nobody types');
      transport.receive(const TextInput('a'));
      await until(() => last().caret != null);
      expect(last().caret, (x: 0.0, y: 1.0));
      // On another display it would lead the view to the wrong place.
      bench.shell.caret = (x: -500, y: 0);
      await until(() => last().caret == null);
    });

    test('a data session shows nothing of the desktop', () async {
      final transport = await connect(phone, mode: SessionMode.data);
      expect(transport.opened, [null]);
      final info = transport.control.first as HostInfo;
      expect(info.monitors, isEmpty);
      expect(info.audioAvailable, isFalse);
      transport.handlers.onPointer(PointerMove.fromFraction(seq: 1, x: 0, y: 0).encode());
      transport.receive(const SetAudio(enabled: true));
      await until(() => transport.control.whereType<HostInfo>().length > 1);
      expect(transport.audio, isFalse);
      expect(bench.injector.events, isEmpty);
      expect(transport.stats.whereType<CursorPosition>(), isEmpty);
    });

    test('streams the requested display and switches to another one', () async {
      final transport = await connect(phone, monitorId: '3');
      expect(transport.opened, [leftMonitor]);
      transport.receive(const SelectMonitor('0'));
      await until(() => transport.last<HostInfo>().activeMonitorId == '0');
      expect(transport.switched, [primaryMonitor]);
      transport.receive(const SelectMonitor('unknown'));
      await until(() => transport.control.whereType<HostInfo>().length == 3);
      expect(transport.switched, hasLength(1));
    });

    test('goes to the primary display when the streamed one is unplugged', () async {
      final transport = await connect(phone, monitorId: '3');
      bench.monitors.list = [primaryMonitor];
      sessions.withSession((session) => unawaited(session.onDisplaysChanged()));
      await until(() => transport.last<HostInfo>().monitors.length == 1);
      expect(transport.switched, [primaryMonitor]);
    });

    test('turns sound on after the picture', () async {
      final transport = await connect(phone, audio: true);
      expect((transport.control.first as HostInfo).audioEnabled, isFalse);
      await until(() => transport.last<HostInfo>().audioEnabled);
      expect(transport.audio, isTrue);
    });

    test('goes on without sound when it can not be started', () async {
      bench.transports.audioFails = true;
      final transport = await connect(phone, audio: true);
      await until(() => transport.control.whereType<HostInfo>().length == 2);
      expect(transport.last<HostInfo>().audioEnabled, isFalse);
      expect(sessions.value, isNotNull);
      expect(transport.closed, isFalse);
      await until(() => connected.isNotEmpty);
    });

    test('keeps the display when another one can not be captured', () async {
      final transport = await connect(phone);
      transport.switchFails = true;
      transport.receive(const SelectMonitor('3'));
      await until(() => transport.control.whereType<HostInfo>().length == 2);
      expect(transport.last<HostInfo>().activeMonitorId, '0');
      bench.injector.take();
      transport.handlers.onPointer(PointerMove.fromFraction(seq: 1, x: 0, y: 0).encode());
      expect(bench.injector.events, const [MoveEvent(Point(0, 0))]);
    });

    test('a flood of folder requests reads one folder at a time', () async {
      final folder = Directory.systemTemp.createTempSync('ard-list-');
      addTearDown(() => folder.deleteSync(recursive: true));
      File('${folder.path}/a.txt').createSync();
      await bench.config.update(
        (c) => c.copyWith(
          folders: [SharedFolder(name: 's', path: folder.path)],
        ),
      );
      final transport = await connect(phone);
      for (var i = 0; i < 100; i++) {
        transport.receive(ListFolder(ref: '$i', path: 's'));
      }
      await until(
        () => transport.control.whereType<FolderListing>().any((listing) => listing.ref == '99'),
      );
      // The first was already running and the last is the newest; the rest is refused.
      expect(transport.control.whereType<FolderListing>().map((l) => l.ref), ['0', '99']);
      final refused = transport.control.whereType<ActionResult>();
      expect(refused.map((r) => r.ref), [for (var i = 1; i < 99; i++) '$i']);
      expect(refused.map((r) => r.code).toSet(), {'busy'});
    });

    test('typed and copied text never reaches the log', () async {
      final printed = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
      addTearDown(() => debugPrint = original);
      const secret = 'Parola123';
      final transport = await connect(phone);
      transport
        ..receive(const TextInput(secret))
        ..receive(const ClipboardText(secret))
        ..receive(const RunMacro(ref: secret, steps: [MacroText(secret), MacroOpenApp(secret)]))
        ..receive(const ListFolder(ref: secret, path: secret));
      transport.handlers
        ..onControl('{"t":"text","s":5,"x":"$secret"}')
        ..onControl('{"t":"$secret"}')
        ..onControl('{"t":"text","s":"$secret"')
        ..onControl(jsonEncode({'t': 'text', 's': secret * 2000}))
        ..onFileMessage(const FileGet(ref: secret, path: '$secret/$secret').encode())
        ..onFileMessage('{"t":"$secret"}');
      bench.injector.accepts = false;
      transport.receive(const TextInput(secret));
      // From the PC to the phone as well.
      bench.shell.clipboard = '$secret-PC';
      sessions.withSession((session) => unawaited(session.onLocalClipboard()));
      await until(() => transport.control.whereType<ClipboardText>().isNotEmpty);
      await until(() => transport.files.isNotEmpty);
      await sessions.end(SessionEndReason.hostEnded);
      expect(bench.shell.clipboard, contains(secret));
      expect(bench.injector.events, isNotEmpty);
      expect(printed, isNotEmpty);
      final log = [...printed, for (final e in bench.log.entries) '${e.area} ${e.code}'].join('\n');
      expect(log, isNot(contains(secret)));
    });

    test('locks after answering', () async {
      final transport = await connect(phone);
      transport.receive(const PowerCommand(ref: 'r', action: PowerAction.lock));
      final answer = transport.last<ActionResult>();
      expect((answer.ref, answer.code), ('r', 'ok'));
      expect(bench.power.calls, isEmpty);
      await until(() => bench.power.calls.isNotEmpty);
      expect(bench.power.calls, ['lock']);
    });

    test('says once why input has no effect', () async {
      final transport = await connect(phone);
      bench.injector.accepts = false;
      for (var i = 0; i < 20; i++) {
        transport.receive(const KeyCombo([RemoteKey.a]));
      }
      final notices = transport.control.whereType<ActionResult>();
      expect(notices.single.ref, ActionResult.hostNoticeRef);
      expect(notices.single.code, 'input_blocked');
    });

    test('survives malformed messages', () async {
      final transport = await connect(phone);
      transport.handlers
        ..onControl('{"t":"key","key":"nope","down":true}')
        ..onControl('not json')
        ..onFileMessage('{}')
        ..onFileChunk(PointerMove.fromFraction(seq: 1, x: 0, y: 0).encode());
      transport.receive(const Ping(7));
      expect(transport.last<Pong>().ts, 7);
      expect(bench.injector.events, isEmpty);
    });

    test('changes the volume and types text', () async {
      final transport = await connect(phone);
      transport
        ..receive(const SetVolume(0.4))
        ..receive(const TextInput('ş'));
      expect(bench.shell.volume, 0.4);
      expect(bench.injector.events.first, const UnicodeEvent(0x15F, down: true));
    });
  });
}
