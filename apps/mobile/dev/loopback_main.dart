import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:ard_mobile/src/app/app.dart';
import 'package:ard_mobile/src/app/bootstrap.dart';
import 'package:ard_mobile/src/app/providers.dart';
import 'package:ard_mobile/src/app/router.dart';
import 'package:ard_mobile/src/features/lock/lock_controller.dart';
import 'package:ard_mobile/src/platform/secret_store.dart';
import 'package:ard_mobile/src/services/pairing_service.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// The real app, plus a small host in the same process that shows the phone's camera as its
/// screen. Everything between the two is real: server, signatures, WebRTC and all channels.
/// It proves the phone's half end to end without a PC.
///
///     flutter run -t dev/loopback_main.dart --dart-define=ARD_SERVER=http://10.0.2.2:8080
///
/// `adb forward tcp:8788 tcp:8788`, then `curl localhost:8788/?do=code` shows a pairing code.
const String _server = String.fromEnvironment('ARD_SERVER', defaultValue: 'http://10.0.2.2:8080');

Future<void> main() async {
  assert(kDebugMode, 'the loopback is a debug tool');
  WidgetsFlutterBinding.ensureInitialized();
  await initializeWebRtc();
  await bootstrap();
  // Always the same PC, and it knows this phone, so pairing is needed only once.
  final seed = sha256.convert(utf8.encode('loopback')).bytes;
  final phone = await loadIdentity(const KeystoreSecretStore());
  final host = _LoopbackHost(await DeviceIdentity.fromSeed(seed), phone.publicKey);
  await host.listen();
}

class _LoopbackHost {
  _LoopbackHost(this.identity, DevicePublicKey phone) {
    _phones[phone.deviceId] = phone;
    _client = SignalingClient(
      identity: identity,
      server: Uri.parse(_server),
      deviceName: 'Dizüstü',
      kind: DeviceKind.host,
      appVersion: 'loopback',
      keyFor: (id) => _phones[id],
    )..start();
    _client.pairing.listen((envelope) => unawaited(_onPairing(envelope)));
    _client.messages.listen((envelope) => unawaited(_onMessage(envelope)));
  }

  final DeviceIdentity identity;
  final Map<String, DevicePublicKey> _phones = {};
  late final SignalingClient _client;
  PairingCode? _code;
  RtcLink? _link;
  MediaStream? _camera;
  String? _phone;
  final Map<String, Object?> report = {};
  final List<String> controls = [];
  int _moves = 0;
  FileOffer? _offer;
  int _received = 0;
  late ByteConversionSink _hash;
  Digest? _digest;
  Completer<void>? _window;
  int _confirmed = 0;

  Future<void> _onPairing(Envelope envelope) async {
    final code = _code;
    if (code == null) return;
    final request = await verifyPairRequest(envelope, code);
    _phones[request.publicKey.deviceId] = request.publicKey;
    await _client.send(
      request.publicKey.deviceId,
      PairAccept(
        publicKey: identity.publicKey,
        name: 'Dizüstü',
        proof: code.acceptProof(
          host: identity.publicKey,
          client: request.publicKey,
          hostName: 'Dizüstü',
        ),
      ),
    );
  }

  Future<void> _onMessage(Envelope envelope) async {
    if (envelope.type == SignalType.sessionRequest) {
      final request = SessionRequest.fromJson(envelope.reader);
      await _link?.close();
      _phone = envelope.from;
      await _open(request);
    } else if (envelope.type == SignalType.sessionEnd) {
      report['ended'] = envelope.payload['reason'];
      await _close();
    } else {
      await _link?.handleSignal(envelope);
    }
  }

  Future<void> _open(SessionRequest request) async {
    final link = _link = await RtcLink.create(
      sessionId: request.sessionId,
      isHost: true,
      sendSignal: (payload) => _client.send(_phone!, payload),
    );
    link
      ..onControl = _onControl
      ..onPointer = ((bytes) => _moves++)
      ..onFileMessage = _onFile
      ..onFileChunk = _onChunk;
    if (request.mode == SessionMode.screen) {
      _camera = await navigator.mediaDevices.getUserMedia({
        'video': {'width': 1280, 'height': 720},
      });
    }
    await link.offer(stream: request.mode == SessionMode.screen ? _camera : null);
    await link.channelsOpen;
    link.sendControl(
      HostInfo(
        name: 'Dizüstü',
        monitors: [
          if (request.mode == SessionMode.screen)
            const MonitorInfo(id: 'cam', name: 'Kamera', width: 1280, height: 720, primary: true),
        ],
        apps: const [AllowedApp(id: 'a', name: 'Sunum')],
        fileBrowsing: true,
      ),
    );
    link.sendStats(
      const Telemetry(
        cpu: 0.2,
        memoryUsed: 8 * 1073741824,
        memoryTotal: 16 * 1073741824,
        network: NetworkKind.wifi,
        receiveRate: 1000,
        sendRate: 1000,
        uptimeSeconds: 100,
        volume: 0.4,
      ),
    );
  }

  Future<void> _close() async {
    await _link?.close();
    _link = null;
    for (final track in _camera?.getTracks() ?? const <MediaStreamTrack>[]) {
      await track.stop();
    }
    await _camera?.dispose();
    _camera = null;
  }

  void _onControl(String text) {
    final message = ControlMessage.decode(text);
    controls.add(jsonEncode(message.toJson()));
    if (message case RunMacro(:final ref) || PowerCommand(:final ref)) {
      _link?.sendControl(ActionResult(ref: ref, code: ActionResult.okCode));
    }
    if (message case ListFolder(:final ref, :final path)) {
      _link?.sendControl(
        FolderListing(
          ref: ref,
          path: path,
          entries: path.isEmpty
              ? const [FolderEntry(name: 'Test', isFolder: true)]
              : const [
                  FolderEntry(name: 'buyuk.bin', isFolder: false, size: 100 * 1048576),
                  FolderEntry(name: 'bozuk.bin', isFolder: false, size: 1048576),
                ],
        ),
      );
    }
  }

  void _onFile(String text) {
    switch (FileMessage.decode(text)) {
      case final FileOffer offer:
        _offer = offer;
        _received = 0;
        _hash = sha256.startChunkedConversion(
          ChunkedConversionSink.withCallback((digests) => _digest = digests.single),
        );
        report['transferStarted'] = DateTime.now().millisecondsSinceEpoch;
        _link!.sendFileMessage(FileAccept(offer.transfer));
      case FileDone(:final transfer, sha256: final expected):
        _hash.close();
        final isOk = _digest.toString() == expected && _received == _offer!.size;
        report
          ..['transferName'] = _offer!.name
          ..['transferBytes'] = _received
          ..['transferHashOk'] = isOk
          ..['transferMs'] =
              DateTime.now().millisecondsSinceEpoch - (report['transferStarted']! as int);
        _link!.sendFileMessage(
          FileResult(
            transfer: transfer,
            code: isOk ? FileResult.okCode : 'hash_mismatch',
            savedName: _offer!.name,
          ),
        );
      case FileGet(:final ref, :final path):
        unawaited(_sendFile(ref, path));
      case FileProgress(:final received):
        _confirmed = received;
        _window?.complete();
        _window = null;
      case FileResult(:final code):
        report['downloadResult'] = code;
      default:
        break;
    }
  }

  void _onChunk(Uint8List bytes) {
    final chunk = FileChunk.decode(bytes);
    if (chunk.offset != _received) report['gap'] = true;
    _hash.add(chunk.data);
    _received += chunk.data.length;
    if (_received % (5 * kFileChunkSize) == 0 || _received == _offer!.size) {
      _link?.sendFileMessage(FileProgress(transfer: chunk.transfer, received: _received));
    }
  }

  /// Sends pseudo-random bytes; `bozuk.bin` announces a wrong hash.
  Future<void> _sendFile(String ref, String path) async {
    final size = path.endsWith('buyuk.bin') ? 100 * 1048576 : 1048576;
    final link = _link!;
    final random = math.Random(7);
    final block = Uint8List.fromList(List.generate(kFileChunkSize, (_) => random.nextInt(256)));
    link.sendFileMessage(FileOffer(transfer: 1, name: path.split('/').last, size: size, ref: ref));
    await Future<void>.delayed(const Duration(seconds: 1));
    Digest? digest;
    final hash = sha256.startChunkedConversion(
      ChunkedConversionSink.withCallback((digests) => digest = digests.single),
    );
    _confirmed = 0;
    for (var offset = 0; offset < size;) {
      final length = math.min(kFileChunkSize, size - offset);
      while (offset + length - _confirmed > kFileWindow) {
        await (_window ??= Completer<void>()).future;
      }
      final data = Uint8List.sublistView(block, 0, length);
      hash.add(data);
      await link.sendFileChunk(FileChunk(transfer: 1, offset: offset, data: data));
      offset += length;
    }
    hash.close();
    link.sendFileMessage(
      FileDone(transfer: 1, sha256: path.endsWith('bozuk.bin') ? 'a' * 64 : '$digest'),
    );
  }

  Future<void> listen() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8788, shared: true);
    await for (final request in server) {
      String answer;
      try {
        answer = await _run(request.uri.queryParameters);
      } on Object catch (error) {
        answer = 'error: $error';
      }
      request.response.write(answer);
      await request.response.close();
    }
  }

  Future<String> _run(Map<String, String> query) async {
    switch (query['do']) {
      case 'code':
        final code = _code = PairingCode.generate();
        await _client.send(
          kServerAddress,
          PairOpen(
            lookup: code.lookup,
            expiresAt: DateTime.now().add(kPairingLifetime).millisecondsSinceEpoch,
          ),
        );
        return code.value;
      case 'pair':
        final context = rootNavigatorKey.currentContext!;
        final container = ProviderScope.containerOf(context, listen: false);
        final code = await _run(const {'do': 'code'});
        final host = await container
            .read(pairingServiceProvider)
            .pair(
              PairingTicket.typed(server: _server, code: code),
              onStep: (_) {},
            );
        return 'paired with ${host.name}';
      case 'go':
        final context = rootNavigatorKey.currentContext!;
        final container = ProviderScope.containerOf(context, listen: false);
        container.read(routerProvider)
          ..go('/')
          ..push(query['to']!.replaceAll('HOST', identity.deviceId)).ignore();
      case 'scan':
        // The same scanner as on the pairing page, fed with a picture instead of the camera.
        final scanner = MobileScannerController(autoStart: false);
        final file = File('${Directory.systemTemp.path}/scan.png');
        await file.writeAsBytes(decodeBase64Url(query['png']!));
        final capture = await scanner.analyzeImage(file.path);
        await scanner.dispose();
        final text = capture?.barcodes.firstOrNull?.rawValue;
        if (text == null) return 'nothing found';
        final ticket = PairingTicket.fromQr(text);
        return 'pairing code for ${ticket.server}';
      case 'timing':
        final context = rootNavigatorKey.currentContext!;
        final container = ProviderScope.containerOf(context, listen: false);
        final session = container.read(sessionManagerProvider).sessionOf(identity.deviceId);
        final watch = Stopwatch()..start();
        for (var i = 0; i < 20; i++) {
          final signed = await Envelope.signed(
            identity: identity,
            type: 'test',
            to: 'x',
            payload: const {'a': 1},
          );
          await signed.verifySignature(identity.publicKey);
        }
        return jsonEncode({
          'phase': session?.status.value.phase.name,
          'firstFrameMs': session?.firstFrameMs,
          'signAndVerifyMs': watch.elapsedMilliseconds / 20,
          'fps': session?.stats.value.fps,
          'rttMs': session?.stats.value.rttMs,
          'size': '${session?.stats.value.width}x${session?.stats.value.height}',
        });
      case 'break':
        await _client.stop();
        _client.start();
      case 'locked':
        final context = rootNavigatorKey.currentContext;
        if (context == null) return 'locked';
        return ProviderScope.containerOf(context, listen: false).read(lockProvider).name;
      case 'report':
        final stats = await _link?.readStats();
        return jsonEncode({
          ...report,
          'signaling': _client.status.name,
          'link': _link?.state.name,
          'moves': _moves,
          'sentFps': stats?.fps,
          'rtt': stats?.rttMs,
          'controls': controls,
        });
    }
    return 'ok';
  }
}
