// Measures what the phone sees of a window that opens and closes again: how much of it
// stays in the picture, how sharp the text is, and what the encoder costs. Shows a scene
// of its own in this window, streams the desktop to itself and only looks at this window.
//
//   ARD_PROFILE=dev-check ARD_CHECK_VARIANTS=DEFAULT,VP8,H264 ard_host.exe
//
// A variant is a codec with options, for example `VP8+smooth`; see _Variant.
import 'dart:async';
import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ard_host/src/session/screen_capture.dart';
import 'package:ard_host/src/system/monitors.dart';
import 'package:ard_host/src/system/win32_monitors.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:win32/win32.dart';

import 'src/report.dart';

final GlobalKey<_SceneState> _scene = GlobalKey();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeWebRtc();
  runApp(_Scene(key: _scene));
  await Future<void>.delayed(const Duration(seconds: 1));
  await runChecks(_run, limit: const Duration(minutes: 9));
}

/// `<codec>[+<option>...]`, where the codec can be `DEFAULT`. Options: `smooth`, `sharp` (quality modes),
/// `max<kbit/s>`, and `short` for a dialog that is open for 3 instead of 12 seconds.
class _Variant {
  _Variant(this.name)
    : codec = name.split('+').first.toUpperCase(),
      options = name.split('+').skip(1).toSet();

  final String name;
  final String codec;
  final Set<String> options;

  int? get limit => options
      .where((option) => option.startsWith('max'))
      .map((option) => int.parse(option.substring(3)))
      .firstOrNull;

  QualityMode get quality => options.contains('smooth')
      ? QualityMode.smooth
      : options.contains('sharp')
      ? QualityMode.sharp
      : QualityMode.balanced;
}

Future<void> _run(Directory folder) async {
  final window = _ownWindow();
  final names = (Platform.environment['ARD_CHECK_VARIANTS'] ?? 'DEFAULT,VP8').split(',');
  final monitor = const Win32MonitorSource().monitors().firstWhere((m) => m.primary);
  SetWindowPos(window, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
  for (final name in names) {
    await _measure(_Variant(name.trim()), window, monitor);
  }
}

/// Says which step hangs instead of waiting for ever.
Future<T> _step<T>(String name, Future<T> work) =>
    work.timeout(const Duration(seconds: 15), onTimeout: () => throw TimeoutException(name));

Future<void> _measure(_Variant variant, HWND window, DisplayMonitor monitor) async {
  late final RtcLink host;
  late final RtcLink client;
  // Both ends are in one process, and the plugin finds tracks by ID. With the same ID it
  // would hand out the pictures of the source instead of the received ones.
  String? sourceTrack;
  String adapt(SessionDescription description) => description.isOffer
      ? description.sdp.replaceAll(sourceTrack!, 'received-$sourceTrack')
      : _onlyCodec(description.sdp, variant.codec);
  Future<Envelope> wrap(SignalPayload payload) async => Envelope(
    type: payload.type,
    id: newId(),
    from: 'x',
    to: 'y',
    ts: 0,
    payload: payload is SessionDescription
        ? {'sessionId': 's', 'sdp': adapt(payload)}
        : payload.toJson(),
  );
  host = await RtcLink.create(
    sessionId: 's',
    isHost: true,
    sendSignal: (payload) async => client.handleSignal(await wrap(payload)),
  );
  client = await RtcLink.create(
    sessionId: 's',
    isHost: false,
    sendSignal: (payload) async => host.handleSignal(await wrap(payload)),
  );
  final remote = Completer<MediaStream>();
  client.remoteStreams.listen((stream) {
    if (!remote.isCompleted) remote.complete(stream);
  });
  final scene = _scene.currentState!;
  scene.set(dialog: false, moving: false);
  final watch = Stopwatch()..start();
  final video = await _step('capture', ScreenCapture.openVideo(monitor));
  sourceTrack = video.getVideoTracks().first.id;
  await _step('offer', host.offer(stream: video));
  final track = (await _step('stream', remote.future)).getVideoTracks().first;
  await _step('first frame', track.captureFrame());
  final firstFrame = watch.elapsedMilliseconds;
  await host.channelsOpen;
  await host.applyQuality(
    variant.quality,
    sourceWidth: monitor.width,
    maxBitrate: variant.limit == null ? null : variant.limit! * 1000,
  );

  Future<_Picture> look() => _Picture.of(track, window, monitor);

  await Future<void>.delayed(const Duration(seconds: 6));
  final before = await look();
  final sharpness = before.errorAgainst(_Picture.source(window, monitor, before));
  scene.set(dialog: true);
  // Long enough for the encoder to replace all of its reference pictures.
  await Future<void>.delayed(Duration(seconds: variant.options.contains('short') ? 3 : 12));
  final open = await look();
  scene.set(dialog: false);
  await open.save('${variant.name}-dialog');
  await before.save('${variant.name}-before');
  final results = <String>[];
  final closed = Stopwatch()..start();
  for (final second in [1, 2, 3, 10]) {
    await Future<void>.delayed(Duration(seconds: second) - closed.elapsed);
    final after = await look();
    await after.save('${variant.name}-after-$second');
    results.add('${second}s ${after.residueAgainst(before)}');
  }
  final quiet = await _encoder(host);
  await Future<void>.delayed(const Duration(seconds: 3));
  final idle = (await _encoder(host)).since(quiet);

  scene.set(moving: true);
  await Future<void>.delayed(const Duration(seconds: 1));
  final moving = await _encoder(host);
  await Future<void>.delayed(const Duration(seconds: 4));
  final motion = (await _encoder(host)).since(moving);
  scene.set(moving: false);

  note('${variant.name}  ${motion.codec} ${motion.implementation} ${motion.content}');
  note('   first frame $firstFrame ms, error of still text ${sharpness.toStringAsFixed(2)}');
  note('   dialog itself ${open.residueAgainst(before)}');
  note('   left after ${results.join(' | ')}');
  note('   quiet  $idle');
  note('   moving $motion');
  await _step('client closed', client.close());
  await _step('host closed', host.close());
  await _step('capture closed', video.dispose());
  await Future<void>.delayed(const Duration(milliseconds: 500));
}

/// Imitates a phone that can only decode [codec]. `DEFAULT` leaves the choice to RtcLink.
String _onlyCodec(String sdp, String codec) {
  if (codec == 'DEFAULT') return sdp;
  final lines = sdpLines(sdp);
  final at = lines.indexWhere((line) => line.startsWith('m=video '));
  if (at < 0) return sdp;
  String? typeOf(RegExp pattern, String line) => pattern.firstMatch(line)?.group(1);
  final video = lines.skip(at).takeWhile((l) => l == lines[at] || !l.startsWith('m=')).toList();
  final wanted = {
    for (final line in video)
      ?typeOf(RegExp('^a=rtpmap:(\\d+) $codec/', caseSensitive: false), line),
  };
  final all = lines[at].split(' ').skip(3).toSet();
  final about = RegExp(r'^a=(?:rtpmap|fmtp|rtcp-fb):(\d+) ');
  final kept = [
    ...lines.take(at),
    [...lines[at].split(' ').take(3), ...wanted].join(' '),
    for (final line in lines.skip(at + 1))
      if (typeOf(about, line) case final type
          when type == null || !all.difference(wanted).contains(type))
        line,
  ];
  return kept.join('\r\n');
}

/// The part of a video frame that shows this window.
class _Picture {
  _Picture(this.width, this.height, this.pixels);

  static Future<_Picture> of(MediaStreamTrack track, HWND window, DisplayMonitor monitor) async {
    final png = (await track.captureFrame()).asUint8List();
    // The file shows the whole desktop, so it is removed at once.
    for (final folder in [Directory.systemTemp.path]) {
      final file = File('$folder/captureFrame.png');
      if (file.existsSync()) file.deleteSync();
    }
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!.buffer.asUint8List();
    final scale = image.width / monitor.width;
    final area = _clientArea(window);
    final left = ((area.left - monitor.left) * scale).ceil() + 2;
    final top = ((area.top - monitor.top) * scale).ceil() + 2;
    final width = (area.width * scale).floor() - 4;
    final height = (area.height * scale).floor() - 4;
    final pixels = Uint8List(width * height * 3);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final from = ((top + y) * image.width + left + x) * 4;
        final to = (y * width + x) * 3;
        pixels
          ..[to] = data[from]
          ..[to + 1] = data[from + 1]
          ..[to + 2] = data[from + 2];
      }
    }
    image.dispose();
    return _Picture(width, height, pixels)
      ..scale = scale
      ..left = left
      ..top = top;
  }

  /// The same part, read from the screen and scaled like [like].
  static _Picture source(HWND window, DisplayMonitor monitor, _Picture like) => using((arena) {
    final area = _clientArea(window);
    final screen = GetDC(null);
    final memory = CreateCompatibleDC(screen);
    final info = arena<BITMAPINFO>();
    info.ref.bmiHeader
      ..biSize = sizeOf<BITMAPINFOHEADER>()
      ..biWidth = area.width
      ..biHeight = -area.height
      ..biPlanes = 1
      ..biBitCount = 32;
    final bits = arena<Pointer>();
    final bitmap = CreateDIBSection(memory, info, DIB_RGB_COLORS, bits, null, 0);
    final previous = SelectObject(memory, HGDIOBJ(bitmap.value));
    BitBlt(memory, 0, 0, area.width, area.height, screen, area.left, area.top, SRCCOPY);
    final data = bits.value.cast<Uint8>().asTypedList(area.width * area.height * 4);
    final pixels = Uint8List(like.width * like.height * 3);
    for (var y = 0; y < like.height; y++) {
      for (var x = 0; x < like.width; x++) {
        // Mean over the source pixels below, which is close to what the scaler does.
        final x0 = (like.left + x) / like.scale + monitor.left - area.left;
        final y0 = (like.top + y) / like.scale + monitor.top - area.top;
        final step = 1 / like.scale;
        for (var c = 0; c < 3; c++) {
          var sum = 0.0;
          var weight = 0.0;
          for (var sy = y0.floor(); sy < y0 + step; sy++) {
            for (var sx = x0.floor(); sx < x0 + step; sx++) {
              if (sx < 0 || sy < 0 || sx >= area.width || sy >= area.height) continue;
              final w =
                  (min(sx + 1.0, x0 + step) - max(sx.toDouble(), x0)) *
                  (min(sy + 1.0, y0 + step) - max(sy.toDouble(), y0));
              sum += data[(sy * area.width + sx) * 4 + 2 - c] * w;
              weight += w;
            }
          }
          pixels[(y * like.width + x) * 3 + c] = weight == 0 ? 0 : (sum / weight).round();
        }
      }
    }
    SelectObject(memory, previous);
    DeleteObject(HGDIOBJ(bitmap.value));
    DeleteDC(memory);
    ReleaseDC(null, screen);
    return _Picture(like.width, like.height, pixels);
  });

  final int width;
  final int height;
  final Uint8List pixels;
  double scale = 1;
  int left = 0;
  int top = 0;

  /// Writes this window's part to ARD_CHECK_PICTURES, never the rest of the desktop.
  Future<void> save(String name) async {
    final folder = Platform.environment['ARD_CHECK_PICTURES'];
    if (folder == null) return;
    final rgba = Uint8List(width * height * 4);
    for (var i = 0; i < width * height; i++) {
      rgba.setRange(i * 4, i * 4 + 3, pixels, i * 3);
      rgba[i * 4 + 3] = 255;
    }
    final decoded = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, width, height, ui.PixelFormat.rgba8888, decoded.complete);
    final png = await (await decoded.future).toByteData(format: ui.ImageByteFormat.png);
    File('$folder/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }

  double errorAgainst(_Picture other) {
    var sum = 0;
    for (var i = 0; i < pixels.length; i++) {
      sum += (pixels[i] - other.pixels[i]).abs();
    }
    return sum / pixels.length;
  }

  /// Compares the middle, where the dialog was.
  ///
  /// A still text is never encoded twice in exactly the same way, so single pixels differ
  /// a little anyway. What the eye sees as a leftover is a whole patch that is too light or
  /// too dark, hence the averages over blocks of 8 by 8 pixels.
  String residueAgainst(_Picture other) {
    var worstPixel = 0;
    var worstBlock = 0.0;
    var sum = 0.0;
    var blocks = 0;
    var visible = 0;
    for (var top = height ~/ 5; top + 8 <= height * 4 ~/ 5; top += 8) {
      for (var left = width ~/ 5; left + 8 <= width * 4 ~/ 5; left += 8) {
        var worstChannel = 0.0;
        for (var c = 0; c < 3; c++) {
          var total = 0;
          for (var y = top; y < top + 8; y++) {
            for (var x = left; x < left + 8; x++) {
              final at = (y * width + x) * 3 + c;
              final difference = pixels[at] - other.pixels[at];
              total += difference;
              worstPixel = max(worstPixel, difference.abs());
            }
          }
          worstChannel = max(worstChannel, total.abs() / 64);
        }
        worstBlock = max(worstBlock, worstChannel);
        sum += worstChannel;
        blocks++;
        if (worstChannel >= 1.5) visible++;
      }
    }
    return 'pixel $worstPixel block ${worstBlock.toStringAsFixed(1)} '
        'mean ${(sum / blocks).toStringAsFixed(2)} '
        'patches ${(visible * 100 / blocks).toStringAsFixed(1)}%';
  }
}

class _Encoder {
  _Encoder({
    this.codec = '',
    this.implementation = '',
    this.content = '',
    this.frames = 0,
    this.keyFrames = 0,
    this.bytes = 0,
    this.qp = 0,
    this.encodeMs = 0,
    this.width = 0,
    this.limit = '',
    this.cpuMs = 0,
  });

  final String codec;
  final String implementation;
  final String content;
  final num frames;
  final num keyFrames;
  final num bytes;
  final num qp;
  final num encodeMs;
  final num width;
  final String limit;
  final num cpuMs;
  final DateTime time = DateTime.now();
  double seconds = 0;

  _Encoder since(_Encoder before) => _Encoder(
    codec: codec,
    implementation: implementation,
    content: content,
    frames: frames - before.frames,
    keyFrames: keyFrames - before.keyFrames,
    bytes: bytes - before.bytes,
    qp: qp - before.qp,
    encodeMs: encodeMs - before.encodeMs,
    width: width,
    limit: limit,
    cpuMs: cpuMs - before.cpuMs,
  )..seconds = time.difference(before.time).inMilliseconds / 1000;

  @override
  String toString() =>
      '${(frames / seconds).toStringAsFixed(1)} fps at $width, '
      'encoding ${frames == 0 ? '-' : (encodeMs / frames).toStringAsFixed(1)} ms, '
      'QP ${frames == 0 ? '-' : (qp / frames).round()}, '
      '${(bytes * 8 / seconds / 1e6).toStringAsFixed(2)} Mbit/s, $keyFrames key frames, '
      'CPU ${(cpuMs / 10 / seconds / Platform.numberOfProcessors).toStringAsFixed(1)}%, '
      'limited by $limit';
}

Future<_Encoder> _encoder(RtcLink link) async {
  final reports = await link.readRawStats();
  final byId = {for (final report in reports) report.id: report.values};
  final video = reports
      .firstWhere((r) => r.type == 'outbound-rtp' && r.values['kind'] == 'video')
      .values;
  num number(String key) => num.tryParse('${video[key]}') ?? 0;
  return _Encoder(
    codec: '${byId['${video['codecId']}']?['mimeType']}',
    implementation: '${video['encoderImplementation']}',
    content: '${video['contentType']}',
    frames: number('framesEncoded'),
    keyFrames: number('keyFramesEncoded'),
    bytes: number('bytesSent'),
    qp: number('qpSum'),
    encodeMs: number('totalEncodeTime') * 1000,
    width: number('frameWidth'),
    limit: '${video['qualityLimitationReason']}',
    cpuMs: _cpuTime(),
  );
}

num _cpuTime() => using((arena) {
  final times = arena<FILETIME>(4);
  GetProcessTimes(GetCurrentProcess(), times, times + 1, times + 2, times + 3);
  int ticks(FILETIME time) => (time.dwHighDateTime << 32) | time.dwLowDateTime;
  return (ticks(times[2]) + ticks(times[3])) / 10000;
});

HWND _ownWindow() => using(
  (arena) => FindWindow(
    arena.pcwstr('FLUTTER_RUNNER_WIN32_WINDOW'),
    arena.pcwstr('Abdy Remote Desktop'),
  ).value,
);

({int left, int top, int width, int height}) _clientArea(HWND window) => using((arena) {
  final rect = arena<RECT>();
  GetClientRect(window, rect);
  final corner = arena<POINT>();
  ClientToScreen(window, corner);
  return (left: corner.ref.x, top: corner.ref.y, width: rect.ref.right, height: rect.ref.bottom);
});

/// A dark editor with a dialog that can be opened, similar to the case that was seen.
class _Scene extends StatefulWidget {
  const _Scene({super.key});

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> with SingleTickerProviderStateMixin {
  late final AnimationController _scroll = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  bool _dialog = false;

  void set({bool? dialog, bool? moving}) {
    setState(() => _dialog = dialog ?? _dialog);
    if (moving ?? false) unawaited(_scroll.repeat());
    if (moving == false) _scroll.reset();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: ColoredBox(
      color: const Color(0xFF1B1D1F),
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _scroll,
            builder: (_, child) =>
                Transform.translate(offset: Offset(0, -1200 * _scroll.value), child: child),
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxHeight: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < 110; i++)
                    Text(
                      '${i + 1}'.padLeft(5) +
                          ('  ' * (i * 7 % 5)) +
                          ' final value$i = compute(${i * 37 % 91}, "ğüşıöç");' * (1 + i % 2),
                      softWrap: false,
                      style: TextStyle(
                        decoration: TextDecoration.none,
                        fontFamily: 'Consolas',
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                        // The middle is almost empty: leftovers show best there.
                        color: i > 12 && i < 26 ? const Color(0xFF232527) : const Color(0xFFB8BCC0),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_dialog)
            Center(
              child: Container(
                width: 520,
                height: 260,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B2E31),
                  border: Border.all(color: const Color(0xFF55595D)),
                  boxShadow: const [BoxShadow(blurRadius: 24)],
                ),
                child: const Text(
                  'Değişiklikler kaydedilsin mi?\n\nBelgeyi kapatmadan önce yaptığın '
                  'değişiklikleri kaydetmek istiyor musun? Kaydetmezsen kaybolur.\n\n'
                  'Kaydet      Kaydetme      Vazgeç',
                  style: TextStyle(
                    decoration: TextDecoration.none,
                    fontSize: 17,
                    height: 1.4,
                    color: Color(0xFFF2F2F2),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
