import 'dart:convert';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:test/test.dart';

import 'envelope_test.dart' show throwsCode;

/// Decodes, encodes and compares, then checks that removing any required field and
/// adding a wrong type is refused.
void roundTrip(
  Map<String, Object?> json,
  Map<String, Object?> Function(Map<String, Object?>) recode, {
  Set<String> optional = const {},
  Set<String> freeForm = const {},
}) {
  final wire = jsonDecode(jsonEncode(json)) as Map<String, Object?>;
  expect(jsonDecode(jsonEncode(recode(wire))), wire);
  for (final key in wire.keys) {
    if (!optional.contains(key)) {
      expect(
        () => recode({...wire}..remove(key)),
        throwsA(isA<ProtocolException>()),
        reason: 'missing $key',
      );
    }
    if (freeForm.contains(key)) continue;
    expect(
      () => recode({
        ...wire,
        key: const {'wrong': 'type'},
      }),
      throwsA(isA<ProtocolException>()),
      reason: 'wrong type for $key',
    );
  }
}

void main() {
  late DevicePublicKey key;
  setUpAll(() async => key = (await DeviceIdentity.generate()).publicKey);

  group('signaling payloads', () {
    void check(
      SignalPayload payload,
      SignalPayload Function(JsonReader) decode, {
      Set<String> optional = const {},
    }) => roundTrip(
      payload.toJson(),
      (json) => decode(JsonReader(json)).toJson(),
      optional: optional,
    );

    test('round trip and rejection', () {
      check(
        AuthHello(
          nonce: 'n',
          name: 'PC',
          kind: DeviceKind.host,
          publicKey: key,
          appVersion: '1.0.0',
          macAddresses: const ['00:11:22:33:44:FF'],
        ),
        AuthHello.fromJson,
        optional: {'mac'},
      );
      check(
        PresenceUpdate([
          PeerPresence(
            deviceId: 'a',
            name: 'PC',
            kind: DeviceKind.host,
            online: false,
            lastSeen: DateTime.fromMillisecondsSinceEpoch(1000, isUtc: true),
            canWake: true,
          ),
        ], full: true),
        PresenceUpdate.fromJson,
      );
      check(const RelayError(ref: 'a', code: 'offline'), RelayError.fromJson);
      check(const PairOpen(lookup: 'a', expiresAt: 5), PairOpen.fromJson);
      check(const PairClose('a'), PairClose.fromJson);
      check(PairRequest(publicKey: key, name: 'Tel', proof: 'p'), PairRequest.fromJson);
      check(PairAccept(publicKey: key, name: 'PC', proof: 'p'), PairAccept.fromJson);
      check(const PairReject('expired'), PairReject.fromJson);
      check(const PairRevoke('a'), PairRevoke.fromJson);
      check(
        const SessionRequest(
          sessionId: 's',
          mode: SessionMode.screen,
          monitorId: 'm',
          quality: QualityMode.sharp,
          audio: true,
        ),
        SessionRequest.fromJson,
        optional: {'monitorId'},
      );
      for (final isOffer in [true, false]) {
        check(
          SessionDescription.fromJson(
            const JsonReader({'sessionId': 's', 'sdp': 'v=0'}),
            isOffer: isOffer,
          ),
          (json) => SessionDescription.fromJson(json, isOffer: isOffer),
        );
      }
      check(
        const SessionCandidate(sessionId: 's', candidate: 'c', sdpMid: '0', sdpMLineIndex: 0),
        SessionCandidate.fromJson,
        optional: {'sdpMid', 'sdpMLineIndex'},
      );
      check(const SessionRestart('s'), SessionRestart.fromJson);
      check(
        const SessionReject(sessionId: 's', reason: SessionRejectReason.busy),
        SessionReject.fromJson,
      );
      check(
        const SessionEnd(sessionId: 's', reason: SessionEndReason.revoked),
        SessionEnd.fromJson,
      );
    });

    test('a malformed MAC address is refused', () {
      final json = AuthHello(
        nonce: 'n',
        name: 'PC',
        kind: DeviceKind.host,
        publicKey: key,
        appVersion: '1',
        macAddresses: const ['nonsense'],
      ).toJson();
      expect(() => AuthHello.fromJson(JsonReader(json)), throwsCode('bad_field'));
    });
  });

  group('control channel', () {
    const samples = <ControlMessage>[
      PointerButton(button: MouseButton.left, down: true, x: 0.5, y: 1),
      Scroll(dx: 0.25, dy: -3.5),
      KeyStroke(key: RemoteKey.win, down: false),
      KeyCombo([RemoteKey.ctrl, RemoteKey.shift, RemoteKey.escape]),
      TextInput('ğüşıİöç 🙂'),
      ClipboardText('pano'),
      MediaCommand(MediaAction.playPause),
      SetVolume(0.4),
      PowerCommand(ref: 'r', action: PowerAction.lock),
      RunMacro(
        ref: 'r',
        steps: [
          MacroKeys([RemoteKey.win, RemoteKey.d]),
          MacroText('merhaba'),
          MacroDelay(200),
          MacroOpenApp('notepad'),
          MacroMedia(MediaAction.next),
          MacroOpenLink(appId: 'zen', url: 'https://example.com/ğ?q=1#a'),
          MacroClaudeChat(appId: 'claude', prompt: 'merhaba', send: true),
        ],
      ),
      SetQuality(QualityMode.smooth),
      SelectMonitor('1'),
      SetAudio(enabled: true),
      HostInfo(
        name: 'PC',
        monitors: [MonitorInfo(id: '1', name: 'Ana', width: 2560, height: 1600, primary: true)],
        apps: [
          AllowedApp(id: 'notepad', name: 'Not Defteri'),
          AllowedApp(id: 'zen', name: 'Zen', kind: AppKind.browser),
        ],
        activeMonitorId: '1',
        fileBrowsing: true,
      ),
      ActionResult(ref: 'r', code: 'app_not_allowed'),
      ListFolder(ref: 'r', path: 'Belgeler'),
      FolderListing(
        ref: 'r',
        path: 'Belgeler',
        entries: [
          FolderEntry(name: 'a.pdf', isFolder: false, size: 12, modified: 1000),
          FolderEntry(name: 'b', isFolder: true),
        ],
      ),
      Ping(5),
      Pong(5),
    ];

    test('every message round trips and refuses bad fields', () {
      for (final message in samples) {
        roundTrip(
          message.toJson(),
          (json) => ControlMessage.decode(jsonEncode(json)).toJson(),
          optional: {'monitor', 'kind'},
        );
        expect(ControlMessage.decode(message.encode()).runtimeType, message.runtimeType);
      }
    });

    test('the samples cover every message type', () {
      expect({for (final sample in samples) sample.runtimeType}, hasLength(19));
    });

    test('names never include content', () {
      expect(const TextInput('parola').toString(), isNot(contains('parola')));
    });

    test('out of range and unknown values are refused', () {
      for (final bad in [
        '{"t":"shell","cmd":"calc"}',
        '{"t":"button","button":"left","down":true,"x":1.2,"y":0}',
        '{"t":"scroll","dx":0,"dy":1000}',
        '{"t":"key","key":"power","down":true}',
        '{"t":"combo","keys":[]}',
        '{"t":"combo","keys":["a","a","a","a","a","a","a"]}',
        '{"t":"volume","level":2}',
        '{"t":"macro","ref":"r","steps":[{"t":"shell","cmd":"x"}]}',
        '{"t":"macro","ref":"r","steps":[{"t":"delay","ms":600000}]}',
        '{"t":"macro","ref":"r","steps":[{"t":"link","app":"zen","url":"file:///C:/a.exe"}]}',
        '{"t":"macro","ref":"r","steps":[{"t":"claude","app":"c","s":"x","send":1}]}',
        '{"t":"text","s":""}',
        '[]',
      ]) {
        expect(() => ControlMessage.decode(bad), throwsA(isA<ProtocolException>()), reason: bad);
      }
      final many = List.filled(kMaxMacroSteps + 1, {'t': 'delay', 'ms': 1});
      expect(
        () => ControlMessage.decode(jsonEncode({'t': 'macro', 'ref': 'r', 'steps': many})),
        throwsCode('bad_field'),
      );
    });
  });

  test('only plain web addresses are links', () {
    for (final good in ['https://example.com', 'http://192.168.1.10:8080/a?b=%20c#d']) {
      expect('${parseWebLink(good)}', good);
    }
    for (final bad in [
      '',
      'example.com',
      '-new-window',
      'javascript:alert(1)',
      'file:///C:/Windows/System32/cmd.exe',
      'claude://code/new',
      'https://',
      'https://user:secret@example.com',
      'https://example.com/a b',
      'https://example.com/" --profile x',
      'https://example.com\n',
      'https://example.com/${'a' * maxWebLinkLength}',
    ]) {
      expect(parseWebLink(bad), isNull, reason: bad);
    }
  });

  test('an app of a kind this version does not know is still an app', () {
    expect(AllowedApp.fromJson(const {'id': 'a', 'name': 'A', 'kind': 'x'}).kind, AppKind.program);
    expect(AllowedApp.fromJson(const {'id': 'a', 'name': 'A'}).kind, AppKind.program);
  });

  group('stats channel', () {
    test('round trip and rejection', () {
      const telemetry = Telemetry(
        cpu: 0.25,
        memoryUsed: 8,
        memoryTotal: 16,
        network: NetworkKind.wifi,
        receiveRate: 1,
        sendRate: 2,
        uptimeSeconds: 3,
        batteryLevel: 0.8,
        charging: true,
        volume: 0.5,
        diskFree: 4,
        diskTotal: 5,
      );
      for (final message in [
        telemetry,
        const CursorPosition(x: 0.1, y: 0.2),
        const CursorPosition(x: 0.1, y: 0.2, caret: (x: 0.5, y: 1)),
      ]) {
        roundTrip(
          message.toJson(),
          (json) => StatsMessage.decode(jsonEncode(json)).toJson(),
          optional: {'battery', 'volume', 'diskFree', 'diskTotal', 'caretX', 'caretY'},
        );
      }
      expect(() => StatsMessage.decode('{"t":"x"}'), throwsCode('unknown_type'));
    });
  });

  group('pointer channel', () {
    test('round trip', () {
      final move = PointerMove.fromFraction(seq: 0x1FFFFFFFF, x: 0.5, y: 2);
      final decoded = PointerMove.decode(move.encode());
      expect(decoded.seq, 0xFFFFFFFF);
      expect(decoded.fractionX, closeTo(0.5, 0.0001));
      expect(decoded.y, 65535);
    });

    test('other lengths and tags are refused', () {
      expect(() => PointerMove.decode(Uint8List(9)), throwsCode('bad_pointer'));
      expect(() => PointerMove.decode(Uint8List.fromList([1, 2])), throwsCode('bad_pointer'));
    });

    test('late and duplicate packets are dropped, wraparound works', () {
      final filter = SequenceFilter();
      expect([1, 3, 2, 3, 4].map(filter.accept), [true, true, false, false, true]);
      final wrapping = SequenceFilter()..accept(0xFFFFFFFE);
      expect(wrapping.accept(1), isTrue);
      expect(wrapping.accept(0xFFFFFFFF), isFalse);
    });
  });

  group('file channel', () {
    final hash = 'a' * 64;

    test('messages round trip and refuse bad fields', () {
      final samples = <FileMessage>[
        const FileOffer(transfer: 1, name: 'a.txt', size: 5, ref: 'r'),
        const FileAccept(1),
        const FileProgress(transfer: 1, received: 4),
        FileDone(transfer: 1, sha256: hash),
        const FileResult(transfer: 1, code: 'ok', savedName: 'a (1).txt'),
        const FileCancel(1),
        const FileGet(ref: 'r', path: 'Belgeler/a.txt'),
        const FileGetFailed(ref: 'r', code: 'not_found'),
      ];
      for (final message in samples) {
        roundTrip(
          message.toJson(),
          (json) => FileMessage.decode(jsonEncode(json)).toJson(),
          // Both are free text for the reader and therefore optional.
          optional: message is FileOffer ? {'ref'} : (message is FileResult ? {'name'} : {}),
        );
      }
      expect(() => FileMessage.decode('{"t":"x"}'), throwsCode('unknown_type'));
      expect(() => FileMessage.decode('{"t":"done","n":1,"sha256":"zz"}'), throwsCode('bad_field'));
      expect(
        () => FileMessage.decode('{"t":"offer","n":1,"name":"a","size":${kMaxFileSize + 1}}'),
        throwsCode('bad_field'),
      );
    });

    test('chunks round trip and refuse bad frames', () {
      final chunk = FileChunk(transfer: 7, offset: 5000000000, data: Uint8List.fromList([1, 2, 3]));
      final decoded = FileChunk.decode(chunk.encode());
      expect((decoded.transfer, decoded.offset), (7, 5000000000));
      expect(decoded.data, [1, 2, 3]);
      expect(() => FileChunk.decode(Uint8List(5)), throwsCode('bad_chunk'));
      expect(() => FileChunk.decode(Uint8List(20)), throwsCode('bad_chunk'));
      final oversized = FileChunk(transfer: 1, offset: 0, data: Uint8List(kFileChunkSize + 1));
      expect(() => FileChunk.decode(oversized.encode()), throwsCode('bad_chunk'));
    });

    test('names that could leave the folder are refused', () {
      for (final bad in [
        '..',
        '.',
        '.. ',
        '...',
        '',
        '   ',
        r'..\evil.exe',
        '../evil.exe',
        '/etc/passwd',
        r'C:\Windows\x.dll',
        'C:x.dll',
        r'\\server\share',
        'file.txt:stream',
        'a\u0000.txt',
        'a\nb',
        'gpj.\u202Eexe',
      ]) {
        expect(() => sanitizeFileName(bad), throwsCode('bad_name'), reason: bad);
      }
    });

    test('harmless names are kept or repaired', () {
      expect(sanitizeFileName('Ödev ğüşıİöç.pdf'), 'Ödev ğüşıİöç.pdf');
      expect(sanitizeFileName('.gitignore'), '.gitignore');
      expect(sanitizeFileName('a?b*.txt'), 'a_b_.txt');
      expect(sanitizeFileName('rapor.pdf. .'), 'rapor.pdf');
      expect(sanitizeFileName('CON.txt'), '_CON.txt');
      expect(sanitizeFileName('com1'), '_com1');
      final long = sanitizeFileName('${'x' * 400}.jpeg');
      expect(long, hasLength(180));
      expect(long, endsWith('.jpeg'));
    });

    test('an existing file is never overwritten', () {
      final taken = {'a.txt', 'a (1).txt'};
      expect(uniqueFileName('a.txt', taken.contains), 'a (2).txt');
      expect(uniqueFileName('b.txt', taken.contains), 'b.txt');
      expect(uniqueFileName('.env', {'.env'}.contains), '.env (1)');
    });
  });
}
