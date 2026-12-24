import 'package:ard_host/src/session/rtc_session_transport.dart';
import 'package:ard_host/src/session/session_transport.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

/// Answers the calls of the WebRTC plugin and keeps track of the captures.
class _FakePlugin {
  final List<String> calls = [];
  final Set<String> openStreams = {};
  int _streams = 0;
  bool replaceFails = false;

  int count(String method) => calls.where((call) => call == method).length;

  Object? answer(MethodCall call) {
    final arguments = (call.arguments as Map<Object?, Object?>?) ?? const {};
    calls.add(call.method);
    switch (call.method) {
      case 'createPeerConnection':
        return {'peerConnectionId': 'pc'};
      case 'createDataChannel':
        return {'id': 1, 'flutterId': '${arguments['label']}'};
      case 'getDesktopSources':
        return {
          'sources': [
            for (final id in ['0', '3'])
              {
                'id': id,
                'name': 'x',
                'type': 'screen',
                'thumbnailSize': {'width': 1, 'height': 1},
              },
          ],
        };
      case 'getDisplayMedia':
        final constraints = arguments['constraints']! as Map<Object?, Object?>;
        final n = ++_streams;
        openStreams.add('stream$n');
        Map<String, Object?> track(String kind) => {
          'id': '$kind$n',
          'label': kind,
          'kind': kind,
          'enabled': true,
        };
        return {
          'streamId': 'stream$n',
          'videoTracks': [track('video')],
          'audioTracks': [if (constraints['audio'] == true) track('audio')],
        };
      case 'streamDispose':
        openStreams.remove(arguments['streamId']);
      case 'createOffer':
        return {'sdp': 'v=0\r\n', 'type': 'offer'};
      case 'rtpSenderReplaceTrack' when replaceFails && arguments['trackId'] != '':
        throw PlatformException(code: 'x');
      case 'rtpSenderSetParameters':
        return {'result': true};
      case 'addTrack':
        final id = arguments['trackId']! as String;
        return {
          'senderId': 'sender-$id',
          'ownsTrack': true,
          'track': {
            'id': id,
            'label': '',
            'kind': id.startsWith('audio') ? 'audio' : 'video',
            'enabled': true,
          },
          'rtpParameters': {
            'transactionId': '',
            'rtcp': {'cname': '', 'reducedSize': true},
            'headerExtensions': <Object?>[],
            'encodings': <Object?>[],
            'codecs': <Object?>[],
          },
        };
    }
    return null;
  }
}

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late _FakePlugin plugin;
  late bool online;
  late SessionTransport transport;

  setUp(() async {
    plugin = _FakePlugin();
    online = true;
    const codec = StandardMethodCodec();
    messenger.allMessagesHandler = (channel, handler, message) async {
      if (channel != 'FlutterWebRTC.Method') return codec.encodeSuccessEnvelope(null);
      try {
        return codec.encodeSuccessEnvelope(plugin.answer(codec.decodeMethodCall(message)));
      } on PlatformException catch (error) {
        return codec.encodeErrorEnvelope(code: error.code);
      }
    };
    transport = await RtcSessionTransport.create(
      sessionId: 's',
      handlers: TransportHandlers(
        onControl: (_) {},
        onPointer: (_) {},
        onFileMessage: (_) {},
        onFileChunk: (_) {},
      ),
      sendSignal: (_) async {
        if (!online) throw const ProtocolException('offline');
      },
    );
    await transport.open(primaryMonitor);
  });

  tearDown(() async {
    await transport.close();
    expect(plugin.openStreams, isEmpty, reason: 'every capture ends with the session');
    messenger.allMessagesHandler = null;
  });

  test('sound that fails while the server is away leaves no capture behind', () async {
    online = false;
    await expectLater(transport.setAudio(enabled: true), throwsA(isA<ProtocolException>()));
    expect(transport.isAudioOn, isFalse);
    expect(plugin.openStreams, {'stream1'});
  });

  test('the lost offer is repeated once, and sound works afterwards', () async {
    online = false;
    await expectLater(transport.setAudio(enabled: true), throwsA(isA<ProtocolException>()));
    await expectLater(transport.onSignalingBack(), throwsA(isA<ProtocolException>()));
    online = true;
    final offers = plugin.count('createOffer');
    await transport.onSignalingBack();
    await transport.onSignalingBack();
    expect(plugin.count('createOffer'), offers + 1);
    await transport.setAudio(enabled: true);
    expect(transport.isAudioOn, isTrue);
    expect(plugin.count('createOffer'), offers + 1, reason: 'the place for sound exists');
  });

  test('turning sound on again also repeats the lost offer', () async {
    online = false;
    await expectLater(transport.setAudio(enabled: true), throwsA(isA<ProtocolException>()));
    online = true;
    final offers = plugin.count('createOffer');
    await transport.setAudio(enabled: true);
    expect(plugin.count('createOffer'), offers + 1);
    await transport.setAudio(enabled: false);
    expect(plugin.openStreams, {'stream1'});
  });

  test('a display that can not be shown leaves the current one running', () async {
    plugin.replaceFails = true;
    await expectLater(transport.switchMonitor(leftMonitor), throwsA(anything));
    expect(plugin.openStreams, {'stream1'});
    plugin.replaceFails = false;
    await transport.switchMonitor(leftMonitor);
    expect(plugin.openStreams, hasLength(1));
    expect(plugin.openStreams, isNot(contains('stream1')));
  });
}
