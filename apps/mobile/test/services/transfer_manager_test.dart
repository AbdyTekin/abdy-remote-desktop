import 'dart:async';
import 'dart:typed_data';

import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/history_repository.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/data/tables.dart';
import 'package:ard_mobile/src/platform/device_files.dart';
import 'package:ard_mobile/src/services/server_directory.dart';
import 'package:ard_mobile/src/services/transfer_manager.dart';
import 'package:ard_mobile/src/session/file_channel.dart';
import 'package:ard_mobile/src/session/remote_session.dart';
import 'package:ard_mobile/src/session/session_manager.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

/// The PC's end of the file channel, driven by hand.
class _Pc {
  // They live as long as the test.
  // ignore_for_file: close_sinks
  final StreamController<FileMessage> toPhone = StreamController.broadcast(sync: true);
  final StreamController<FileChunk> chunksToPhone = StreamController.broadcast(sync: true);
  final Completer<void> closed = Completer();
  final List<FileMessage> messages = [];
  final List<FileChunk> chunks = [];

  int get received => chunks.fold(0, (sum, chunk) => sum + chunk.data.length);

  T last<T extends FileMessage>() => messages.whereType<T>().last;
  bool has<T extends FileMessage>() => messages.whereType<T>().isNotEmpty;

  late final FilePort port = FilePort(
    send: (message) {
      messages.add(message);
      return true;
    },
    sendChunk: (chunk) async => chunks.add(chunk),
    messages: toPhone.stream,
    chunks: chunksToPhone.stream,
    closed: closed.future,
  );
}

Uint8List _bytes(int length) => Uint8List.fromList(List.generate(length, (i) => (i * 31) % 256));

Matcher _failsWith(String code) =>
    throwsA(isA<TransferException>().having((e) => e.code, 'code', code));

void main() {
  late _Pc pc;
  late FakeDeviceFiles files;
  late TransferCancellation cancellation;

  setUp(() {
    pc = _Pc();
    files = FakeDeviceFiles();
    cancellation = TransferCancellation();
  });

  group('sending', () {
    late Future<String> result;

    void start(Uint8List content, {String name = 'foto.jpg', int? claimedSize}) {
      files.content['content://x'] = content;
      result = FileSending(
        port: pc.port,
        transfer: 7,
        file: PickedFile(uri: 'content://x', name: name, size: claimedSize ?? content.length),
        files: files,
        cancellation: cancellation,
        patience: const Duration(milliseconds: 200),
        onProgress: (_) {},
      ).run();
      unawaited(result.then<void>((_) {}, onError: (Object _) {}));
    }

    test('waits for the PC, keeps the window and proves the content', () async {
      final content = _bytes(kFileWindow + 3 * kFileChunkSize);
      start(content);
      await settle();
      expect(pc.last<FileOffer>().size, content.length);
      expect(pc.chunks, isEmpty);

      pc.toPhone.add(const FileAccept(7));
      await waitFor(() => pc.received > kFileWindow - kFileChunkSize);
      await settle();
      // Nothing was confirmed, so not one byte more than the window may be on its way.
      expect(pc.received, lessThanOrEqualTo(kFileWindow));
      expect(pc.has<FileDone>(), isFalse);

      pc.toPhone.add(FileProgress(transfer: 7, received: pc.received));
      await waitFor(pc.has<FileDone>);
      expect(pc.last<FileDone>().sha256, sha256.convert(content).toString());
      final joined = [for (final chunk in pc.chunks) ...chunk.data];
      expect(sha256.convert(joined).toString(), pc.last<FileDone>().sha256);
      pc.toPhone.add(const FileResult(transfer: 7, code: 'ok', savedName: 'foto (1).jpg'));
      expect(await result, 'foto (1).jpg');
    });

    test('an empty file is a file', () async {
      start(_bytes(0));
      await settle();
      pc.toPhone.add(const FileAccept(7));
      await waitFor(pc.has<FileDone>);
      pc.toPhone.add(const FileResult(transfer: 7, code: 'ok'));
      expect(await result, 'foto.jpg');
    });

    test('reports why the PC refused, at the start and in the middle', () async {
      start(_bytes(10));
      await settle();
      pc.toPhone.add(const FileResult(transfer: 7, code: 'no_space'));
      await expectLater(result, _failsWith('no_space'));

      start(_bytes(kFileWindow * 2));
      await settle();
      pc.toPhone.add(const FileAccept(7));
      await waitFor(() => pc.chunks.isNotEmpty);
      pc.toPhone.add(const FileResult(transfer: 7, code: 'write_failed'));
      await expectLater(result, _failsWith('write_failed'));
    });

    test('a hash that does not match is a failure', () async {
      start(_bytes(10));
      await settle();
      pc.toPhone.add(const FileAccept(7));
      await waitFor(pc.has<FileDone>);
      pc.toPhone.add(const FileResult(transfer: 7, code: 'hash_mismatch'));
      await expectLater(result, _failsWith('hash_mismatch'));
    });

    test('cancelling, losing the connection and silence', () async {
      start(_bytes(10));
      await settle();
      cancellation.cancel();
      await expectLater(result, _failsWith('cancelled'));
      expect(pc.has<FileCancel>(), isTrue);

      cancellation = TransferCancellation();
      start(_bytes(10));
      await expectLater(result, _failsWith('timeout'));

      start(_bytes(10));
      await settle();
      pc.closed.complete();
      await expectLater(result, _failsWith('connection_lost'));
    });

    test('a file that changes or disappears is not sent as if it were whole', () async {
      start(_bytes(100), claimedSize: 50);
      await settle();
      pc.toPhone.add(const FileAccept(7));
      await expectLater(result, _failsWith('changed'));

      files.readError = 'denied';
      start(_bytes(100));
      await settle();
      pc.toPhone.add(const FileAccept(7));
      await expectLater(result, _failsWith('denied'));
    });

    test('path characters never leave the phone', () async {
      start(_bytes(1), name: '../gizli/dosya:1.txt');
      await settle();
      expect(sanitizeFileName(pc.last<FileOffer>().name), '.._gizli_dosya_1.txt');
    });
  });

  group('receiving', () {
    late Future<SavedFile> result;
    final content = _bytes(kFileChunkSize * 7 + 11);

    Future<void> start({String name = 'rapor.pdf', int? size}) async {
      result = FileReceiving(
        port: pc.port,
        path: 'Belgeler/rapor.pdf',
        files: files,
        cancellation: cancellation,
        patience: const Duration(milliseconds: 200),
        onStart: (_, _) {},
        onProgress: (_) {},
      ).run();
      unawaited(result.then<void>((_) {}, onError: (Object _) {}));
      await settle();
      pc.toPhone.add(
        FileOffer(
          transfer: 3,
          name: name,
          size: size ?? content.length,
          ref: pc.last<FileGet>().ref,
        ),
      );
      await settle();
    }

    void sendChunk(int offset, int end, {int transfer = 3}) => pc.chunksToPhone.add(
      FileChunk(
        transfer: transfer,
        offset: offset,
        data: Uint8List.sublistView(content, offset, end),
      ),
    );

    void sendAll() {
      for (var offset = 0; offset < content.length; offset += kFileChunkSize) {
        final end = offset + kFileChunkSize;
        sendChunk(offset, end > content.length ? content.length : end);
      }
    }

    test('stores the file and confirms it', () async {
      await start();
      expect(pc.has<FileAccept>(), isTrue);
      sendAll();
      pc.toPhone.add(FileDone(transfer: 3, sha256: sha256.convert(content).toString()));
      expect((await result).name, 'rapor.pdf');
      expect(files.downloads['rapor.pdf'], content);
      expect(pc.last<FileProgress>().received, content.length);
      expect(pc.last<FileResult>().isOk, isTrue);
    });

    test('a damaged file is deleted', () async {
      await start();
      sendAll();
      pc.toPhone.add(FileDone(transfer: 3, sha256: 'a' * 64));
      await expectLater(result, _failsWith('hash_mismatch'));
      expect(files.downloads, isEmpty);
      expect(pc.last<FileResult>().code, 'hash_mismatch');
    });

    test('names that point elsewhere are refused', () async {
      for (final name in ['../x.txt', r'..\x.txt', 'C:x.txt', '..', 'a/b']) {
        await start(name: name);
        await expectLater(result, _failsWith('bad_name'));
        expect(pc.last<FileResult>().code, 'bad_name');
      }
      expect(files.downloads, isEmpty);
    });

    test('gaps, repeats and too much data are refused', () async {
      await start();
      sendChunk(100, 200);
      await expectLater(result, _failsWith('bad_chunk'));

      await start(size: 50);
      sendChunk(0, 100);
      await expectLater(result, _failsWith('bad_chunk'));

      await start();
      sendChunk(0, 100);
      pc.toPhone.add(FileDone(transfer: 3, sha256: 'a' * 64));
      await expectLater(result, _failsWith('bad_chunk'));
      expect(files.downloads, isEmpty);
    });

    test('a file nobody asked for is ignored', () async {
      await start();
      pc.toPhone.add(const FileOffer(transfer: 9, name: 'x.exe', size: 5));
      sendChunk(0, 5, transfer: 9);
      await settle();
      expect(pc.messages.whereType<FileAccept>().map((a) => a.transfer), [3]);
      cancellation.cancel();
      await expectLater(result, _failsWith('cancelled'));
      expect(pc.last<FileResult>().code, 'declined');
    });

    test('a file that no longer exists', () async {
      final receiving = FileReceiving(
        port: pc.port,
        path: 'yok.txt',
        files: files,
        cancellation: cancellation,
        onStart: (_, _) {},
        onProgress: (_) {},
      ).run();
      unawaited(receiving.then<void>((_) {}, onError: (Object _) {}));
      await settle();
      pc.toPhone.add(FileGetFailed(ref: pc.last<FileGet>().ref, code: 'not_found'));
      await expectLater(receiving, _failsWith('not_found'));
    });
  });

  group('TransferManager', () {
    late AppDatabase db;
    late FakeHost host;
    late FakeSystemBridge system;
    late TransferManager manager;
    late FakePeerLink link;

    setUp(() async {
      db = testDatabase();
      host = await testHost();
      await addHost(db, host);
      system = FakeSystemBridge();
      final directory = ServerDirectory(
        identity: await DeviceIdentity.generate(),
        deviceName: 'Telefon',
        hosts: HostRepository(db),
        connect: ({required identity, required server, required deviceName, required keyFor}) =>
            FakeSignaling(identity: identity, hosts: [host]),
      )..start();
      addTearDown(directory.dispose);
      final sessions = SessionManager(
        directory: directory,
        hosts: HostRepository(db),
        history: HistoryRepository(db),
        openLink: ({required sessionId, required mode, required sendSignal}) async =>
            link = FakePeerLink(host: host, mode: mode, isLive: false),
        options: () => const SessionOptions(),
        linger: const Duration(milliseconds: 200),
        scheduleFlush: scheduleMicrotask,
      );
      manager = TransferManager(
        sessions: sessions,
        files: files,
        system: system,
        history: HistoryRepository(db),
        texts: () => const _Texts(),
      );
      addTearDown(() async {
        await manager.dispose();
        await sessions.closeAll();
        await settle();
      });
    });

    Future<Map<String, TransferRow>> rows() async => {
      for (final row in await HistoryRepository(db).watchTransfers().first) row.name: row,
    };

    test('sends several files, keeps the notification and the history', () async {
      await manager.send(host.id, await files.pick());
      await waitFor(() => system.doneNotice != null);
      expect(host.savedFiles['tatil-fotoğrafı.jpg'], files.content['content://demo/1']);
      expect(host.savedFiles['ders-programı.pdf'], files.content['content://demo/2']);
      expect((await rows()).values.map((r) => r.state), everyElement(TransferState.done));
      expect(system.transferNotices.first, endsWith('true'));
      expect(system.transferNotices.skip(1), everyElement(endsWith('false')));
      expect(system.doneNotice, 'done 2/0|2/0');
      expect(manager.active.value, isEmpty);
    });

    test('receives a file and remembers where it is', () async {
      await manager.receive(host.id, path: 'Belgeler/notlar.txt', name: 'notlar.txt');
      await waitFor(() => system.doneNotice != null);
      expect(files.downloads['notlar.txt'], host.sharedFiles['Belgeler/notlar.txt']);
      expect((await rows())['notlar.txt']!.savedUri, 'content://downloads/notlar.txt');
    });

    test('one failure does not stop the others', () async {
      final picked = await files.pick();
      await manager.send(host.id, [
        const PickedFile(uri: 'content://demo/1', name: 'eksik.jpg', size: 5),
        picked.last,
      ]);
      await waitFor(() => system.doneNotice != null);
      final result = await rows();
      expect(result['eksik.jpg']!.state, TransferState.failed);
      expect(result['eksik.jpg']!.code, 'changed');
      expect(result['ders-programı.pdf']!.state, TransferState.done);
      expect(system.doneNotice, 'done 1/1|1/1');
    });

    test('a file the PC cannot take is refused before it is offered', () async {
      final picked = await files.pick();
      await manager.send(host.id, [
        const PickedFile(uri: 'content://demo/1', name: 'film.mkv', size: kMaxFileSize + 1),
        const PickedFile(uri: 'content://demo/1', name: 'akış.bin', size: -1),
        picked.last,
      ]);
      await waitFor(() => system.doneNotice != null);
      final result = await rows();
      expect(result['film.mkv']!.code, 'too_large');
      expect(result['akış.bin']!.code, 'size_unknown');
      expect(result['ders-programı.pdf']!.state, TransferState.done);
    });

    test('files left after a lost connection use a new session', () async {
      host.delay = const Duration(milliseconds: 10);
      final picked = await files.pick();
      var isCut = false;
      manager.active.addListener(() {
        final transfer = manager.active.value.firstOrNull;
        if (isCut || transfer == null || transfer.bytes < 100000) return;
        isCut = true;
        unawaited(link.close());
      });
      await manager.send(host.id, picked);
      await waitFor(() => system.doneNotice != null);
      final result = await rows();
      expect(result['tatil-fotoğrafı.jpg']!.state, TransferState.failed);
      expect(result['ders-programı.pdf']!.state, TransferState.done);
    });

    test('cancel in the notification stops everything', () async {
      host.delay = const Duration(milliseconds: 80);
      await manager.send(host.id, await files.pick());
      await settle();
      system.cancelled.add(null);
      await waitFor(() => manager.active.value.isEmpty);
      await settle();
      expect((await rows()).values.map((r) => r.state), everyElement(TransferState.cancelled));
      expect(system.doneNotice, isNull);
    });

    test('an unreachable PC is explained', () async {
      host.isOnline = false;
      await manager.send(host.id, [(await files.pick()).first]);
      await waitFor(() => system.doneNotice != null);
      expect((await rows()).values.single.code, 'hostOffline');
    });
  });
}

class _Texts implements TransferTexts {
  const _Texts();

  @override
  String title(ActiveTransfer transfer, int remaining) => transfer.name;

  @override
  String progress(ActiveTransfer transfer) => '${transfer.bytes}';

  @override
  String doneTitle({required int succeeded, required int failed}) => 'done $succeeded/$failed';

  @override
  String doneText({required int succeeded, required int failed}) => '$succeeded/$failed';
}
