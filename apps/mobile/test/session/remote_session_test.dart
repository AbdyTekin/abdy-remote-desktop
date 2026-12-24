import 'dart:async';

import 'package:ard_mobile/src/data/history_repository.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/services/server_directory.dart';
import 'package:ard_mobile/src/session/gesture_engine.dart';
import 'package:ard_mobile/src/session/peer_link.dart';
import 'package:ard_mobile/src/session/remote_session.dart';
import 'package:ard_mobile/src/session/session_input.dart';
import 'package:ard_mobile/src/session/session_manager.dart';
import 'package:ard_mobile/src/session/session_status.dart';
import 'package:ard_mobile/src/session/sticky_modifiers.dart';
import 'package:ard_mobile/src/session/typing.dart';
import 'package:ard_mobile/src/session/viewport.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

const _quick = SessionTimeouts(
  server: Duration(milliseconds: 150),
  answer: Duration(milliseconds: 150),
  path: Duration(milliseconds: 150),
  picture: Duration(milliseconds: 150),
  statistics: Duration(milliseconds: 20),
  silence: Duration(milliseconds: 20),
);

void main() {
  late FakeHost host;
  late FakeSignaling signaling;
  late FakePeerLink link;

  setUp(() async {
    // The offer must arrive before the channels open, as with a real host.
    host = await testHost()
      ..delay = const Duration(milliseconds: 15);
    signaling = FakeSignaling(identity: await DeviceIdentity.generate(), hosts: [host]);
    addTearDown(signaling.dispose);
  });

  Future<PeerLink> openLink({
    required String sessionId,
    required SessionMode mode,
    required Future<void> Function(SignalPayload payload) sendSignal,
  }) async => link = FakePeerLink(host: host, mode: mode, isLive: false);

  RemoteSession create({SessionMode mode = SessionMode.screen, PeerLinkFactory? open}) {
    final session = RemoteSession(
      hostId: host.id,
      mode: mode,
      signaling: signaling,
      openLink: open ?? openLink,
      timeouts: _quick,
      scheduleFlush: scheduleMicrotask,
    );
    addTearDown(session.close);
    return session;
  }

  Future<RemoteSession> live() async {
    await signaling.connect();
    final session = create();
    await session.start();
    await waitFor(() => session.status.value.isLive);
    return session;
  }

  Future<SessionProblem?> failure(RemoteSession session) async {
    unawaited(session.start());
    await session.ended;
    return session.status.value.problem;
  }

  group('starting', () {
    test('goes through the steps in order and measures the first frame', () async {
      host.delay = const Duration(milliseconds: 40);
      final phases = <SessionPhase>[];
      final session = create();
      session.status.addListener(() => phases.add(session.status.value.phase));
      unawaited(signaling.connect());
      await session.start();
      await waitFor(() => session.status.value.isLive);
      expect(phases, [
        SessionPhase.askingHost,
        SessionPhase.findingPath,
        SessionPhase.waitingForPicture,
        SessionPhase.live,
      ]);
      expect(session.firstFrameMs, isNotNull);
      expect(session.hostInfo.value!.name, 'Dizüstü');
      expect(session.telemetry.value, hasLength(1));
    });

    test('a data session needs no picture', () async {
      await signaling.connect();
      final session = create(mode: SessionMode.data);
      await session.start();
      await session.usable;
      expect(session.status.value.isLive, isTrue);
    });

    test('every obstacle gets its own reason', () async {
      signaling.isReachable = false;
      expect(await failure(create()), SessionProblem.serverUnreachable);
      signaling.isReachable = true;
      await signaling.connect();

      host.isOnline = false;
      expect(await failure(create()), SessionProblem.hostOffline);
      host.isOnline = true;

      for (final (reason, problem) in [
        (SessionRejectReason.busy, SessionProblem.busy),
        (SessionRejectReason.captureFailed, SessionProblem.captureFailed),
        (SessionRejectReason.internalError, SessionProblem.hostError),
      ]) {
        host.rejectWith = reason;
        expect(await failure(create()), problem);
      }
      host.rejectWith = null;

      host.delay = const Duration(seconds: 5);
      expect(await failure(create()), SessionProblem.noAnswer);
    });

    test('no direct path, and no picture', () async {
      await signaling.connect();
      final silent = FakeHost(host.identity)..delay = const Duration(seconds: 5);
      Future<PeerLink> never({
        required String sessionId,
        required SessionMode mode,
        required Future<void> Function(SignalPayload payload) sendSignal,
      }) async => FakePeerLink(host: silent, mode: mode, isLive: false);
      expect(await failure(create(open: never)), SessionProblem.noPath);
    });

    test('messages of another session or device are ignored', () async {
      final session = await live();
      Future<void> deliver(DeviceIdentity from, String sessionId) async => signaling.deliver(
        await Envelope.signed(
          identity: from,
          type: SignalType.sessionEnd,
          to: signaling.identity.deviceId,
          payload: SessionEnd(sessionId: sessionId, reason: SessionEndReason.hostEnded).toJson(),
        ),
      );
      await deliver(host.identity, 'another');
      await deliver(await DeviceIdentity.generate(), session.id);
      await settle();
      expect(session.status.value.isLive, isTrue);
      await deliver(host.identity, session.id);
      await session.ended;
      expect(session.status.value.problem, SessionProblem.endedByHost);
    });
  });

  group('running', () {
    test('a second offer, for sound, changes nothing on the screen', () async {
      final session = await live();
      final before = session.video;
      signaling.deliver(
        await Envelope.signed(
          identity: host.identity,
          type: SignalType.sessionOffer,
          to: signaling.identity.deviceId,
          payload: SessionDescription.offer(sessionId: session.id, sdp: 'again').toJson(),
        ),
      );
      await settle();
      expect(session.status.value.isLive, isTrue);
      expect(session.video, same(before));
    });

    test('a broken path is reported and healed without a new session', () async {
      final session = await live();
      link.setState(LinkState.reconnecting);
      await settle();
      expect(session.status.value.phase, SessionPhase.reconnecting);
      link.setState(LinkState.connected);
      await settle();
      expect(session.status.value.isLive, isTrue);
      link.setState(LinkState.closed);
      await session.ended;
      expect(session.status.value.problem, SessionProblem.connectionLost);
    });

    test('silence is noticed before the connection counts as broken', () async {
      final session = await live();
      // A still screen keeps sending, so time alone means nothing.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(session.isStalled.value, isFalse);

      link.isSilent = true;
      await waitFor(() => session.isStalled.value);
      expect(session.status.value.isLive, isTrue);
      link.isSilent = false;
      await waitFor(() => !session.isStalled.value);

      link.isSilent = true;
      await waitFor(() => session.isStalled.value);
      link.setState(LinkState.reconnecting);
      await settle();
      expect(session.isStalled.value, isFalse, reason: 'the overlay says it now');
    });

    test('moves are merged, numbered and sent absolute', () async {
      final session = await live();
      for (var i = 0; i < 5; i++) {
        session.moveCursorBy(const Offset(0.05, 0));
      }
      await settle();
      expect(host.moves, hasLength(1));
      expect(host.moves.single.fractionX, closeTo(0.75, 0.001));
      session.moveCursorBy(const Offset(0.05, 0));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      // The last position is repeated, because the channel may lose it.
      expect(host.moves.map((m) => m.seq), [0, 1, 2]);
      expect(host.moves.last.x, host.moves[1].x);
    });

    test('questions get their own answers; an ended session answers with an error', () async {
      final session = await live();
      host.delay = const Duration(milliseconds: 10);
      final (first, second) = await (
        session.ask((ref) => RunMacro(ref: ref, steps: const [MacroDelay(1)])),
        session.ask((ref) => ListFolder(ref: ref, path: '')),
      ).wait;
      expect((first as ActionResult).isOk, isTrue);
      expect((second as FolderListing).entries, hasLength(2));

      host.delay = const Duration(seconds: 1);
      final open = session.ask((ref) => ListFolder(ref: ref, path: ''));
      unawaited(open.then<void>((_) {}, onError: (Object _) {}));
      await session.close();
      await expectLater(open, throwsA(isA<SessionException>()));
      expect(
        session.ask((ref) => ListFolder(ref: ref, path: '')),
        throwsA(isA<SessionException>()),
      );
    });

    test('notices of the PC are told apart from answers', () async {
      final session = await live();
      final notices = <String>[];
      session.notices.listen(notices.add);
      link.sendNotice('locked');
      await settle();
      expect(notices, ['locked']);
    });

    test('the log has duration, connection and average delay', () async {
      final session = await live();
      await waitFor(() => session.stats.value.rttMs != null);
      final entry = session.toLogEntry(now: session.connectedAt!.add(const Duration(minutes: 2)))!;
      expect(entry.durationSeconds, 120);
      expect(entry.averageRttMs, inInclusiveRange(14, 18));
      expect(entry.connection, ConnectionKind.tailscale);
      expect(entry.firstFrameMs, session.firstFrameMs);
      expect(create().toLogEntry(), isNull);
    });

    test('leaving tells the PC', () async {
      final session = await live();
      await session.close();
      final last = signaling.sent.last;
      expect(last.type, SignalType.sessionEnd);
      expect(last.payload['reason'], 'clientLeft');
      expect(session.status.value, const SessionStatus(SessionPhase.ended));
    });
  });

  group('SessionInput', () {
    late StickyModifiers modifiers;
    late RemoteViewport viewport;
    late List<HapticCue> cues;
    late SessionInput input;

    Future<void> prepare() async {
      final session = await live();
      host.received.clear();
      modifiers = StickyModifiers();
      viewport = const RemoteViewport(view: Size(800, 500), content: Size(1600, 1000));
      cues = [];
      input = SessionInput(
        session: session,
        modifiers: modifiers,
        viewport: () => viewport,
        onViewport: (next) => viewport = next,
        haptic: cues.add,
      );
    }

    List<String> sent() => [
      for (final message in host.received)
        switch (message) {
          PointerButton(:final button, :final down) => '${button.name} ${down ? 'down' : 'up'}',
          KeyStroke(:final key, :final down) => '${key.name} ${down ? 'down' : 'up'}',
          KeyCombo(:final keys) => keys.map((key) => key.name).join('+'),
          TextInput(:final text) => 'text $text',
          _ => '$message',
        },
    ];

    test('a click carries the position', () async {
      await prepare();
      input.handle(const [MoveCursorTo(Offset(200, 100)), ClickButton(MouseButton.left)]);
      final press = host.received.first as PointerButton;
      expect((press.x, press.y), (0.25, 0.2));
      expect(sent(), ['left down', 'left up']);
      expect(cues, [HapticCue.click]);
    });

    test('a drag right after a click starts beside it, so it is no double click', () async {
      await prepare();
      input.handle(const [
        ClickButton(MouseButton.left),
        MoveCursorBy(Offset(1, 0)),
        StartDrag(),
        EndDrag(),
      ]);
      final presses = host.received.cast<PointerButton>().where((b) => b.down).toList();
      final pixels = (presses[1].x - presses[0].x) * 1600;
      expect(pixels, greaterThan(6));
      expect(pixels, lessThan(12));
      expect(sent(), ['left down', 'left up', 'left down', 'left up']);
    });

    test('Ctrl+click holds the key while clicking', () async {
      await prepare();
      modifiers.tap(RemoteKey.ctrl);
      input.click(MouseButton.left);
      expect(sent(), ['ctrl down', 'left down', 'left up', 'ctrl up']);
      expect(modifiers.isActive, isFalse);
    });

    test('content follows the fingers, in the signs of a Windows wheel', () async {
      await prepare();
      input.scrollBy(const Offset(0, kPixelsPerNotch));
      input.scrollBy(const Offset(kPixelsPerNotch, 0));
      input
        ..naturalScroll = false
        ..scrollBy(const Offset(0, kPixelsPerNotch));
      final scrolls = host.received.cast<Scroll>().toList();
      // Fingers down shows what is further up: a positive turn of the wheel.
      expect((scrolls[0].dx.abs(), scrolls[0].dy), (0, 1));
      // Fingers right shows what is further left.
      expect(scrolls[1].dx, -1);
      expect(scrolls[2].dy, -1);
    });

    test('typing goes out as text, Turkish letters included', () async {
      await prepare();
      expect(input.type(const [TypeText('ğüşıİöç')]), isTrue);
      expect(sent(), ['text ğüşıİöç']);
    });

    test('a letter after Ctrl becomes a shortcut and is not typed', () async {
      await prepare();
      modifiers.tap(RemoteKey.ctrl);
      expect(input.type(const [TypeText('c')]), isFalse);
      expect(input.type(const [TypeText('c')]), isTrue);
      expect(sent(), ['ctrl+c', 'text c']);
    });

    test('long texts are split without cutting an emoji', () async {
      await prepare();
      final text = '${'a' * (TextInput.maxLength - 1)}👍 son';
      input.sendText(text);
      final parts = host.received.cast<TextInput>().map((m) => m.text).toList();
      expect(parts, hasLength(2));
      expect(parts.join(), text);
      expect(parts.last, startsWith('👍'));
    });
  });

  group('SessionManager', () {
    late SessionManager manager;
    late HistoryRepository history;

    setUp(() async {
      final db = testDatabase();
      await addHost(db, host);
      history = HistoryRepository(db);
      final directory = ServerDirectory(
        identity: signaling.identity,
        deviceName: 'Telefon',
        hosts: HostRepository(db),
        connect: ({required identity, required server, required deviceName, required keyFor}) =>
            signaling,
      )..start();
      addTearDown(directory.dispose);
      manager = SessionManager(
        directory: directory,
        hosts: HostRepository(db),
        history: history,
        openLink: openLink,
        options: () => const SessionOptions(),
        linger: const Duration(milliseconds: 60),
        timeouts: _quick,
        scheduleFlush: scheduleMicrotask,
      );
      addTearDown(() async {
        await manager.closeAll();
        await settle();
      });
    });

    test('panel and files share one session, which ends after the last of them', () async {
      final panel = manager.acquire(host.id, SessionMode.data);
      final session = await panel.usable();
      final files = manager.acquire(host.id, SessionMode.data);
      expect(await files.usable(), same(session));
      panel.release();
      files.release();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(session.status.value.isEnded, isFalse);
      await session.ended;
      await settle();
      expect(await history.watchSessions().first, hasLength(1));
    });

    test('a screen session serves the panel too', () async {
      final screen = manager.acquire(host.id, SessionMode.screen);
      final session = await screen.usable();
      final panel = manager.acquire(host.id, SessionMode.data);
      expect(await panel.usable(), same(session));
      panel.release();
      expect(session.status.value.isEnded, isFalse);
      screen.release();
      await session.ended;
    });

    test('opening the screen replaces a data session, and its users move along', () async {
      final panel = manager.acquire(host.id, SessionMode.data);
      final first = await panel.usable();
      final screen = manager.acquire(host.id, SessionMode.screen);
      await waitFor(() => screen.current.value != first);
      final second = await screen.usable();
      expect(second.mode, SessionMode.screen);
      expect(first.status.value.isEnded, isTrue);
      expect(await panel.usable(), same(second));
      panel.release();
      screen.release();
    });

    test('after a lost connection the next user gets a new session', () async {
      final panel = manager.acquire(host.id, SessionMode.data);
      final lost = await panel.usable();
      await link.close();
      await waitFor(() => lost.status.value.isEnded);
      await expectLater(panel.usable(), throwsA(isA<SessionException>()));

      final macro = manager.acquire(host.id, SessionMode.data);
      final next = await macro.usable();
      expect(next, isNot(same(lost)));
      expect(next.status.value.isUsable, isTrue);
      expect(await panel.usable(), same(next));
      macro.release();
      panel.release();
    });

    test('retry starts again after a failure', () async {
      host.rejectWith = SessionRejectReason.busy;
      final lease = manager.acquire(host.id, SessionMode.screen);
      await expectLater(lease.usable(), throwsA(isA<SessionException>()));
      host.rejectWith = null;
      final failed = lease.current.value;
      lease.retry();
      await waitFor(() => lease.current.value != failed);
      await lease.usable();
      lease.release();
    });
  });
}
