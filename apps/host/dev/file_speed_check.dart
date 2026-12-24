// Measures how fast a file travels from a phone to the host code when the network has a
// delay and loses packets, and what a phone costs that needs time to read each piece.
//
//   ARD_PROFILE=dev-check ard_host.exe
//
// Both ends are in this process. Their packets go through a small UDP proxy, which delays
// and drops them; no other candidates are passed on.
import 'dart:async';
import 'dart:collection';
import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:ard_host/src/files/file_receiver.dart';
import 'package:ard_host/src/session/screen_capture.dart';
import 'package:ard_host/src/system/win32_monitors.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:crypto/crypto.dart';
import 'package:ffi/ffi.dart';
import 'package:material_ui/material_ui.dart';

import 'src/report.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeWebRtc();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('Dosya ölçümü'))),
    ),
  );
  await runChecks(_run, limit: const Duration(minutes: 15));
}

const int _size = 12 * 1000 * 1000;
const int _repeats = 5;

Future<void> _run(Directory folder) async {
  final random = Random(1);
  final data = Uint8List(_size);
  for (var i = 0; i < data.length; i += 4) {
    data.buffer.asByteData().setUint32(i, random.nextInt(1 << 32));
  }
  // Each line is the median of several runs: when the first packet is lost decides a lot.
  Future<void> report(String name, Future<double> Function() run) async {
    final speeds = [for (var i = 0; i < _repeats; i++) await run()]..sort();
    final median = speeds[_repeats ~/ 2];
    note(
      '$name: ${median.toStringAsFixed(1)} MB/s (${speeds.first.toStringAsFixed(1)}-'
      '${speeds.last.toStringAsFixed(1)}), 100 MB in ${(100 / median).toStringAsFixed(0)} s',
    );
  }

  const cases = [(0, 0.0), (5, 0.0), (5, 0.001), (5, 0.01), (25, 0.001)];
  for (final (delay, loss) in cases) {
    // Only the flow control of the app differs between these.
    for (final window in [4096, 512]) {
      await report(
        '$delay ms each way, ${loss * 100}% loss, window $window KB',
        () => _measure(folder, data, delay: delay, loss: loss, window: window * 1024),
      );
    }
  }
  await report(
    '5 ms, 0.1% loss, with video',
    () => _measure(folder, data, delay: 5, loss: 0.001, video: true),
  );
  // A phone that needs 10 ms to read a piece, without and with reading ahead.
  for (final ahead in [1, 8]) {
    await report(
      '5 ms, no loss, reading a piece takes 10 ms, $ahead at a time',
      () => _measure(folder, data, delay: 5, loss: 0, readMs: 10, ahead: ahead),
    );
  }
}

Future<double> _measure(
  Directory folder,
  Uint8List data, {
  required int delay,
  required double loss,
  bool video = false,
  int readMs = 0,
  int ahead = 1,
  int window = kFileWindow,
}) async {
  final proxy = await _Proxy.start(delay: delay, loss: loss);
  late final RtcLink host;
  late final RtcLink phone;
  Envelope wrap(SignalPayload payload) => Envelope(
    type: payload.type,
    id: newId(),
    from: 'x',
    to: 'y',
    ts: 0,
    payload: payload is SessionDescription
        // Candidates travel on their own, where they can be redirected.
        ? {
            'sessionId': 's',
            'sdp': sdpLines(payload.sdp)
                .where((line) => !line.startsWith('a=candidate'))
                .join('\r\n'),
          }
        : payload.toJson(),
  );
  Future<void> pass(SignalPayload payload, RtcLink Function() to, int side) async {
    if (payload is SessionCandidate) {
      final parts = payload.candidate.split(' ');
      // One IPv4 address per side is enough.
      if (parts[4].contains(':') || !proxy.claim(side, parts[4], int.parse(parts[5]))) return;
      parts[4] = proxy.address;
      parts[5] = '${proxy.ports[side]}';
      return to().handleSignal(
        wrap(
          SessionCandidate(
            sessionId: 's',
            candidate: parts.join(' '),
            sdpMid: payload.sdpMid,
            sdpMLineIndex: payload.sdpMLineIndex,
          ),
        ),
      );
    }
    return to().handleSignal(wrap(payload));
  }

  host = await RtcLink.create(
    sessionId: 's',
    isHost: true,
    sendSignal: (payload) => pass(payload, () => phone, 0),
  );
  phone = await RtcLink.create(
    sessionId: 's',
    isHost: false,
    sendSignal: (payload) => pass(payload, () => host, 1),
  );
  final receiver = FileReceiver(send: host.sendFileMessage, targetFolder: () => folder.path);
  host
    ..onFileChunk = ((bytes) => receiver.onChunk(FileChunk.decode(bytes)))
    ..onFileMessage = (text) {
      switch (FileMessage.decode(text)) {
        case final FileOffer offer:
          receiver.onOffer(offer);
        case final FileDone done:
          receiver.onDone(done);
        default:
          break;
      }
    };
  final accepted = Completer<void>();
  final finished = Completer<FileResult>();
  var confirmed = 0;
  var room = Completer<void>();
  phone.onFileMessage = (text) {
    switch (FileMessage.decode(text)) {
      case FileAccept():
        accepted.complete();
      case FileProgress(:final received):
        confirmed = received;
        if (!room.isCompleted) room.complete();
      case final FileResult result:
        finished.complete(result);
      default:
        break;
    }
  };
  final monitor = const Win32MonitorSource().monitors().firstWhere((m) => m.primary);
  final stream = video ? await ScreenCapture.openVideo(monitor) : null;
  await host.offer(stream: stream);
  await host.channelsOpen.timeout(const Duration(seconds: 15));
  await phone.channelsOpen;

  final hash = sha256.convert(data).toString();
  final watch = Stopwatch()..start();
  phone.sendFileMessage(FileOffer(transfer: 1, name: 'x.bin', size: data.length));
  await accepted.future;
  var next = 0;
  Future<(int, Uint8List)> read() async {
    final from = next;
    next = min(from + kFileChunkSize, data.length);
    final piece = Uint8List.sublistView(data, from, next);
    if (readMs > 0) await Future<void>.delayed(Duration(milliseconds: readMs));
    return (from, piece);
  }

  final reading = Queue<Future<(int, Uint8List)>>();
  while (next < data.length || reading.isNotEmpty) {
    while (reading.length < ahead && next < data.length) {
      reading.add(read());
    }
    final (offset, piece) = await reading.removeFirst();
    while (offset + piece.length - confirmed > window) {
      room = Completer();
      await room.future;
    }
    await phone.sendFileChunk(FileChunk(transfer: 1, offset: offset, data: piece));
  }
  phone.sendFileMessage(FileDone(transfer: 1, sha256: hash));
  final result = await finished.future;
  watch.stop();
  if (!result.isOk) check('transfer', false, result.code);
  final seconds = watch.elapsedMilliseconds / 1000;
  await receiver.close();
  await phone.close();
  await host.close();
  await stream?.dispose();
  proxy.close();
  for (final file in folder.listSync()) {
    file.deleteSync();
  }
  return data.length / 1e6 / seconds;
}

/// Two ports on this computer. What arrives for one side is sent on to that side from the
/// port of the other, after a delay and unless it is lost.
///
/// Uses Winsock directly: a datagram socket of `dart:io` refuses a packet while the one
/// before is still being sent, which would look like a very bad network.
class _Proxy {
  _Proxy._(this.address, this.ports, this._shared);

  static Future<_Proxy> start({required int delay, required double loss}) async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    final address = interfaces
        .expand((interface) => interface.addresses)
        .map((address) => address.address)
        .firstWhere((address) => address.startsWith('192.168.') || address.startsWith('10.'));
    final shared = calloc<Int32>(_slots);
    final ready = ReceivePort();
    await Isolate.spawn(_serve, (ready.sendPort, shared.address, address, delay, loss));
    await ready.first;
    return _Proxy._(address, [shared[_ownPort], shared[_ownPort + 1]], shared);
  }

  // Memory that both isolates see: the loop below never returns to its event queue.
  static const int _target = 0;
  static const int _ownPort = 2;
  static const int _stop = 4;
  static const int _packets = 5;
  static const int _lost = 6;
  static const int _slots = 7;

  final String address;

  /// Where to send packets for side 0 and side 1.
  final List<int> ports;
  final Pointer<Int32> _shared;

  /// Takes the first usable address of each side.
  bool claim(int side, String host, int port) {
    if (host != address || _shared[_target + side] != 0) return false;
    _shared[_target + side] = port;
    return true;
  }

  String get counters => '${_shared[_packets]} packets, ${_shared[_lost]} lost';

  void close() => _shared[_stop] = 1;

  static void _serve((SendPort, int, String, int, double) setup) {
    final (ready, memory, host, delay, loss) = setup;
    final shared = Pointer<Int32>.fromAddress(memory);
    final winsock = DynamicLibrary.open('ws2_32.dll');
    final open = winsock
        .lookupFunction<IntPtr Function(Int32, Int32, Int32), int Function(int, int, int)>(
          'socket',
        );
    final bind = winsock
        .lookupFunction<
          Int32 Function(IntPtr, Pointer<Uint8>, Int32),
          int Function(int, Pointer<Uint8>, int)
        >('bind');
    final nameOf = winsock
        .lookupFunction<
          Int32 Function(IntPtr, Pointer<Uint8>, Pointer<Int32>),
          int Function(int, Pointer<Uint8>, Pointer<Int32>)
        >('getsockname');
    final setOption = winsock
        .lookupFunction<
          Int32 Function(IntPtr, Int32, Int32, Pointer<Int32>, Int32),
          int Function(int, int, int, Pointer<Int32>, int)
        >('setsockopt');
    final control = winsock
        .lookupFunction<
          Int32 Function(IntPtr, Int32, Pointer<Uint32>),
          int Function(int, int, Pointer<Uint32>)
        >('ioctlsocket');
    final receive = winsock
        .lookupFunction<
          Int32 Function(IntPtr, Pointer<Uint8>, Int32, Int32),
          int Function(int, Pointer<Uint8>, int, int)
        >('recv');
    final send = winsock
        .lookupFunction<
          Int32 Function(IntPtr, Pointer<Uint8>, Int32, Int32, Pointer<Uint8>, Int32),
          int Function(int, Pointer<Uint8>, int, int, Pointer<Uint8>, int)
        >('sendto');
    final closeSocket = winsock.lookupFunction<Int32 Function(IntPtr), int Function(int)>(
      'closesocket',
    );
    // dart:io has already started Winsock in this process.
    final option = calloc<Int32>()..value = 8 * 1024 * 1024;
    final nonBlocking = calloc<Uint32>()..value = 1;
    final length = calloc<Int32>();
    final name = calloc<Uint8>(16);
    final buffer = calloc<Uint8>(2048);
    void address(int port) {
      final bytes = name.asTypedList(16)..fillRange(0, 16, 0);
      bytes[0] = 2; // AF_INET
      bytes[2] = port >> 8;
      bytes[3] = port & 0xFF;
      bytes.setRange(4, 8, InternetAddress(host).rawAddress);
    }

    final sockets = [for (var i = 0; i < 2; i++) open(2, 2, 17)];
    for (final (side, socket) in sockets.indexed) {
      address(0);
      bind(socket, name, 16);
      for (final direction in [0x1001, 0x1002]) {
        setOption(socket, 0xFFFF, direction, option, 4);
      }
      control(socket, 0x8004667E, nonBlocking);
      length.value = 16;
      nameOf(socket, name, length);
      shared[_ownPort + side] = name[2] << 8 | name[3];
    }
    ready.send(null);

    final random = Random(3);
    final clock = Stopwatch()..start();
    final waiting = Queue<(int, int, Uint8List)>();
    while (shared[_stop] == 0) {
      var idle = true;
      for (final (side, socket) in sockets.indexed) {
        final size = receive(socket, buffer, 2048, 0);
        if (size <= 0) continue;
        idle = false;
        shared[_packets]++;
        if (random.nextDouble() < loss) {
          shared[_lost]++;
          continue;
        }
        waiting.add((
          clock.elapsedMicroseconds + delay * 1000,
          side,
          Uint8List.fromList(buffer.asTypedList(size)),
        ));
      }
      while (waiting.isNotEmpty && waiting.first.$1 <= clock.elapsedMicroseconds) {
        idle = false;
        final (_, side, data) = waiting.removeFirst();
        if (shared[_target + side] == 0) continue;
        address(shared[_target + side]);
        buffer.asTypedList(data.length).setAll(0, data);
        if (send(sockets[1 - side], buffer, data.length, 0, name, 16) < 0) shared[_lost]++;
      }
      if (idle && waiting.isEmpty) sleep(const Duration(milliseconds: 1));
    }
    sockets.forEach(closeSocket);
  }
}
