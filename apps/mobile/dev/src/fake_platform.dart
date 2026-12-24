import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:ard_mobile/src/platform/authenticator.dart';
import 'package:ard_mobile/src/platform/device_files.dart';
import 'package:ard_mobile/src/platform/motion_source.dart';
import 'package:ard_mobile/src/platform/secret_store.dart';
import 'package:ard_mobile/src/platform/speech_input.dart';
import 'package:ard_mobile/src/platform/system_bridge.dart';
import 'package:ard_mobile/src/services/api_client.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:crypto/crypto.dart';

// ignore_for_file: close_sinks

class FakeSystemBridge implements SystemBridge {
  bool screenLock = true;
  int? stamp;
  String? widget;
  bool isHiddenFromRecents = false;
  bool isScreenKeptOn = false;
  List<ExternalRequest> requests = [];
  final List<String> transferNotices = [];
  String? doneNotice;
  final StreamController<void> network = StreamController.broadcast();
  final StreamController<void> added = StreamController.broadcast();
  final StreamController<void> cancelled = StreamController.broadcast();

  @override
  Future<String> deviceName() async => 'Telefon';

  @override
  Future<void> keepScreenOn({required bool enabled}) async => isScreenKeptOn = enabled;

  @override
  Future<void> hideFromRecents({required bool hidden}) async => isHiddenFromRecents = hidden;

  @override
  Future<void> moveToBack() async {}

  @override
  Future<bool> hasScreenLock() async => screenLock;

  @override
  Future<bool> openSecuritySettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<int?> clipboardStamp() async => stamp;

  @override
  Future<bool> requestNotifications() async => true;

  @override
  Future<List<ExternalRequest>> takeRequests() async {
    final result = requests;
    requests = [];
    return result;
  }

  @override
  Future<bool> pinWidget() async => true;

  @override
  Future<void> updateWidget(String? content) async => widget = content;

  @override
  Future<void> showTransfer({
    required String title,
    required String text,
    required int progress,
    required bool start,
  }) async => transferNotices.add('$title|$text|$progress|$start');

  @override
  Future<void> stopTransfer({String? doneTitle, String? doneText}) async =>
      doneNotice = doneTitle == null ? null : '$doneTitle|$doneText';

  @override
  Stream<void> get networkChanges => network.stream;

  @override
  Stream<void> get requestsAdded => added.stream;

  @override
  Stream<void> get transferCancelled => cancelled.stream;
}

class FakeAuthenticator implements Authenticator {
  UnlockResult result = UnlockResult.success;
  int requests = 0;

  @override
  Future<UnlockResult> unlock({required String reason, required String title}) async {
    requests++;
    return result;
  }

  @override
  Future<void> cancel() async {}
}

class MemorySecretStore implements SecretStore {
  MemorySecretStore([this.seed]);

  String? seed;

  @override
  Future<String?> readSeed() async => seed;

  @override
  Future<void> writeSeed(String seed) async => this.seed = seed;
}

/// Files kept in memory. [content] is what the user can pick.
class FakeDeviceFiles implements DeviceFiles {
  final Map<String, Uint8List> content = {
    'content://demo/1': Uint8List.fromList(List.generate(900000, (i) => (i * 7) % 256)),
    'content://demo/2': Uint8List.fromList(List.generate(120000, (i) => (i * 3) % 256)),
  };
  final Map<String, String> names = {
    'content://demo/1': 'tatil-fotoğrafı.jpg',
    'content://demo/2': 'ders-programı.pdf',
  };
  final Map<String, Uint8List> downloads = {};
  final List<String> opened = [];

  /// Set to make reads fail, as when the sharing app takes its permission back.
  String? readError;

  @override
  Future<List<PickedFile>> pick() => describe(content.keys.toList());

  @override
  Future<List<PickedFile>> describe(List<String> uris) async => [
    for (final uri in uris)
      if (content[uri] case final bytes?)
        PickedFile(uri: uri, name: names[uri] ?? 'dosya', size: bytes.length),
  ];

  @override
  Future<FileSource> openSource(PickedFile file, {required int chunkSize}) async {
    if (readError case final code?) throw DeviceFileException(code);
    return _MemorySource(content[file.uri]!, chunkSize);
  }

  @override
  Future<FileSink> createDownload(String name) async => _MemorySink(this, name);

  @override
  Future<bool> open(String uri) async {
    opened.add(uri);
    return true;
  }

  @override
  Future<bool> share(String uri) async => true;
}

class _MemorySource implements FileSource {
  _MemorySource(this._bytes, this._chunkSize);

  final Uint8List _bytes;
  final int _chunkSize;
  int _position = 0;

  @override
  Future<Uint8List> read() async {
    final end = math.min(_bytes.length, _position + _chunkSize);
    final chunk = Uint8List.sublistView(_bytes, _position, end);
    _position = end;
    return chunk;
  }

  @override
  Future<String> finish() async =>
      sha256.convert(Uint8List.sublistView(_bytes, 0, _position)).toString();

  @override
  Future<void> close() async {}
}

class _MemorySink implements FileSink {
  _MemorySink(this._files, this._name);

  final FakeDeviceFiles _files;
  final String _name;
  final BytesBuilder _bytes = BytesBuilder();

  @override
  Future<void> write(Uint8List bytes) async => _bytes.add(bytes);

  @override
  Future<SavedFile?> finish(String expected) async {
    final bytes = _bytes.takeBytes();
    if (sha256.convert(bytes).toString() != expected) return null;
    final name = uniqueFileName(_name, _files.downloads.containsKey);
    _files.downloads[name] = bytes;
    return SavedFile(uri: 'content://downloads/$name', name: name);
  }

  @override
  Future<void> abort() async => _bytes.clear();
}

class FakeMotionSource implements MotionSource {
  final StreamController<RotationSample> samples = StreamController.broadcast();

  @override
  Stream<RotationSample> get rotations => samples.stream;
}

/// Says one sentence, word by word.
class FakeSpeechInput implements SpeechInput {
  FakeSpeechInput({this.problem});

  SpeechProblem? problem;
  bool isStopped = false;

  @override
  Stream<SpeechUpdate> listen({required String locale}) async* {
    if (problem case final problem?) {
      yield SpeechUpdate(isFinal: true, problem: problem);
      return;
    }
    const words = ['Yarınki', 'toplantı', 'saat', 'üçte', 'başlıyor'];
    for (var i = 1; i <= words.length; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      yield SpeechUpdate(text: words.take(i).join(' '), level: i.isEven ? 0.8 : 0.4);
    }
    yield SpeechUpdate(text: words.join(' '), isFinal: true);
  }

  @override
  Future<void> stop() async => isStopped = true;

  @override
  Future<List<(String, String)>> languages() async => const [('tr_TR', 'Türkçe')];
}

/// The server's REST side, with the same rules as the real one.
class FakeServerApi implements ServerApi {
  final Map<String, (int revision, SyncItem item)> items = {};
  final List<SessionLogEntry> sessions = [];
  final List<String> woken = [];
  final List<String> removedPairings = [];
  int _revision = 0;

  /// Set to make every call fail with this code.
  String? error;
  bool refuseUploads = false;

  static String _key(SyncItem item) => '${item.hostId}/${item.kind.name}/${item.id}';

  void _check() {
    if (error case final code?) throw ApiException(code);
  }

  /// Puts [item] on the server as if another phone had uploaded it.
  bool store(SyncItem item) {
    final current = items[_key(item)];
    if (current != null && current.$2.updatedAt >= item.updatedAt) return false;
    items[_key(item)] = (++_revision, item);
    return true;
  }

  @override
  Future<SyncPull> pullChanges(int since) async {
    _check();
    return SyncPull(
      items: [
        for (final (revision, item) in items.values)
          if (revision > since) item,
      ],
      cursor: _revision,
      hasMore: false,
    );
  }

  @override
  Future<List<String>> pushChanges(List<SyncItem> changes) async {
    _check();
    if (refuseUploads) throw const ApiException('bad_field');
    final body = utf8.encode(jsonEncode([for (final item in changes) item.toJson()]));
    if (body.length > 1024 * 1024) throw const ApiException('too_large');
    for (final item in changes) {
      if (jsonEncode(item.data).length > SyncItem.maxDataLength) {
        throw const ApiException('too_large');
      }
    }
    return [
      for (final item in changes)
        if (!store(item)) item.id,
    ];
  }

  @override
  Future<void> addSession(SessionLogEntry entry) async {
    _check();
    sessions.add(entry);
  }

  @override
  Future<void> wake(String hostId) async {
    _check();
    woken.add(hostId);
  }

  @override
  Future<void> removePairing(String peerId) async {
    _check();
    removedPairings.add(peerId);
  }
}
