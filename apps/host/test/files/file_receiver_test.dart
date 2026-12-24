import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:ard_host/src/files/file_receiver.dart';
import 'package:ard_host/src/files/receiving_file.dart';
import 'package:ard_host/src/files/transfer_failure.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/fakes.dart';

void main() {
  late Directory root;
  late Directory folder;
  late List<FileMessage> sent;
  late List<List<String>> saved;
  late FileReceiver receiver;

  setUp(() {
    root = Directory.systemTemp.createTempSync('ard-receive-');
    folder = Directory(p.join(root.path, 'Gelen'));
    sent = [];
    saved = [];
    receiver = FileReceiver(
      targetFolder: () => folder.path,
      onFilesSaved: saved.add,
      send: (message) {
        sent.add(message);
        return true;
      },
    );
  });

  tearDown(() async {
    await receiver.close();
    root.deleteSync(recursive: true);
  });

  final random = Random(1);
  Uint8List content(int size) =>
      Uint8List.fromList(List.generate(size, (_) => random.nextInt(256)));

  List<String> filesOnDisk() => [
    if (folder.existsSync())
      for (final entry in folder.listSync()) p.basename(entry.path),
  ]..sort();

  Future<void> accepted(int transfer) =>
      until(() => sent.whereType<FileAccept>().any((m) => m.transfer == transfer));

  Future<FileResult> result(int transfer) async {
    await until(() => sent.whereType<FileResult>().any((m) => m.transfer == transfer));
    return sent.whereType<FileResult>().firstWhere((m) => m.transfer == transfer);
  }

  void sendChunks(int transfer, Uint8List data) {
    for (var offset = 0; offset < data.length; offset += kFileChunkSize) {
      final end = min(offset + kFileChunkSize, data.length);
      receiver.onChunk(
        FileChunk(transfer: transfer, offset: offset, data: data.sublist(offset, end)),
      );
    }
  }

  Future<FileResult> transfer(int n, String name, Uint8List data, {String? hash}) async {
    receiver.onOffer(FileOffer(transfer: n, name: name, size: data.length));
    await accepted(n);
    sendChunks(n, data);
    receiver.onDone(FileDone(transfer: n, sha256: hash ?? sha256.convert(data).toString()));
    return result(n);
  }

  test('saves a file and confirms every byte', () async {
    final data = content(1000000);
    final done = await transfer(1, 'fotoğraf.jpg', data);
    expect((done.code, done.savedName), ('ok', 'fotoğraf.jpg'));
    expect(File(p.join(folder.path, 'fotoğraf.jpg')).readAsBytesSync(), data);
    expect(sent.whereType<FileProgress>().last.received, data.length);
    expect(filesOnDisk(), ['fotoğraf.jpg']);
    expect(saved, [
      ['fotoğraf.jpg'],
    ]);
  });

  test('saves an empty file', () async {
    expect((await transfer(1, 'boş.txt', Uint8List(0))).isOk, isTrue);
    expect(filesOnDisk(), ['boş.txt']);
  });

  test('never overwrites', () async {
    folder.createSync();
    File(p.join(folder.path, 'a.txt')).writeAsStringSync('eski');
    Directory(p.join(folder.path, 'a (1).txt')).createSync();
    expect((await transfer(1, 'a.txt', content(10))).savedName, 'a (2).txt');
    expect(File(p.join(folder.path, 'a.txt')).readAsStringSync(), 'eski');
  });

  test('three files with the same name at once get three names', () async {
    final results = await Future.wait([
      for (var i = 1; i <= 3; i++) transfer(i, 'a.txt', content(200000)),
    ]);
    expect(results.map((r) => r.savedName).toSet(), {'a.txt', 'a (1).txt', 'a (2).txt'});
  });

  test('refuses names that leave the folder', () async {
    final names = [
      '../a.txt',
      r'..\a.txt',
      '..',
      r'C:\a.txt',
      '/etc/a',
      'a.txt:evil',
      'a\u202Etxt',
    ];
    for (final (i, name) in names.indexed) {
      receiver.onOffer(FileOffer(transfer: i, name: name, size: 1));
      expect((await result(i)).code, 'bad_name', reason: name);
    }
    expect(filesOnDisk(), isEmpty);
    expect(root.listSync(), hasLength(lessThanOrEqualTo(1)));
  });

  test('defuses names that are special in Windows', () async {
    expect((await transfer(1, 'CON.txt', content(5))).savedName, '_CON.txt');
    expect((await transfer(2, 'a<b>?.txt. ', content(5))).savedName, 'a_b__.txt');
  });

  test('deletes a file whose hash is wrong', () async {
    final done = await transfer(1, 'a.txt', content(100), hash: 'a' * 64);
    expect((done.code, done.savedName), ('hash_mismatch', null));
    await receiver.close();
    expect(filesOnDisk(), isEmpty);
  });

  test('refuses gaps, repeats, excess and early ends', () async {
    final data = content(100);
    final attempts = <void Function(int n)>[
      (n) => receiver.onChunk(FileChunk(transfer: n, offset: 5, data: data)),
      (n) => receiver
        ..onChunk(FileChunk(transfer: n, offset: 0, data: data.sublist(0, 50)))
        ..onChunk(FileChunk(transfer: n, offset: 0, data: data.sublist(0, 50))),
      (n) => receiver.onChunk(FileChunk(transfer: n, offset: 0, data: content(101))),
      (n) => receiver.onDone(FileDone(transfer: n, sha256: sha256.convert(data).toString())),
    ];
    for (final (n, attempt) in attempts.indexed) {
      receiver.onOffer(FileOffer(transfer: n, name: 'a.txt', size: 100));
      await accepted(n);
      attempt(n);
      expect((await result(n)).code, 'bad_chunk', reason: 'attempt $n');
    }
    await receiver.close();
    expect(filesOnDisk(), isEmpty);
  });

  test('refuses content before the file was accepted', () async {
    receiver
      ..onOffer(const FileOffer(transfer: 1, name: 'a', size: 10))
      ..onChunk(FileChunk(transfer: 1, offset: 0, data: content(10)));
    expect((await result(1)).code, 'bad_chunk');
  });

  test('refuses a file that is too large', () {
    expect(
      () => ReceivingFile.open(folder: folder.path, offeredName: 'a', size: kMaxFileSize + 1),
      throwsA(isA<TransferFailure>().having((f) => f.code, 'code', 'too_large')),
    );
    expect(folder.existsSync(), isFalse);
  });

  test('a cancelled transfer and the end of the session leave nothing behind', () async {
    for (final n in [1, 2]) {
      receiver.onOffer(FileOffer(transfer: n, name: '$n.txt', size: 100000));
      await accepted(n);
      receiver.onChunk(FileChunk(transfer: n, offset: 0, data: content(1000)));
    }
    receiver.onCancel(const FileCancel(1));
    expect(sent.whereType<FileResult>(), isEmpty);
    await receiver.close();
    await until(() => filesOnDisk().isEmpty);
    expect(saved, isEmpty);
  });

  test('more files than slots wait for their turn', () async {
    for (var n = 0; n < 5; n++) {
      receiver.onOffer(FileOffer(transfer: n, name: '$n.txt', size: 3));
    }
    await until(() => sent.whereType<FileAccept>().length == FileReceiver.maxActive);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(sent.whereType<FileAccept>(), hasLength(FileReceiver.maxActive));
    final data = content(3);
    for (var n = 0; n < 5; n++) {
      await accepted(n);
      sendChunks(n, data);
      receiver.onDone(FileDone(transfer: n, sha256: sha256.convert(data).toString()));
      await result(n);
    }
    expect(saved.single, hasLength(5));
  });

  test('a number that is already in use is ignored', () async {
    // 1 to 3 are active, 7 waits.
    for (final (n, name) in [(1, 'a'), (2, 'b'), (3, 'c'), (7, 'd'), (7, 'e'), (1, 'f')]) {
      receiver.onOffer(FileOffer(transfer: n, name: name, size: 3));
    }
    await until(() => sent.whereType<FileAccept>().length == 3);
    receiver
      ..onCancel(const FileCancel(1))
      ..onCancel(const FileCancel(2));
    await accepted(7);
    final data = content(3);
    sendChunks(7, data);
    receiver.onDone(FileDone(transfer: 7, sha256: sha256.convert(data).toString()));
    expect((await result(7)).savedName, 'd');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(sent.whereType<FileAccept>().map((m) => m.transfer).toList()..sort(), [1, 2, 3, 7]);
    await receiver.close();
    // Everything was released, also what the repeated numbers could have left open.
    expect(filesOnDisk(), ['d']);
  });

  test('refused offers do not pile up workers', () async {
    var peak = 0;
    for (var n = 0; n < 60; n++) {
      receiver.onOffer(FileOffer(transfer: n, name: '../$n', size: 1));
    }
    while (sent.whereType<FileResult>().length < 60) {
      peak = max(peak, receiver.workerCount);
      await Future<void>.delayed(Duration.zero);
    }
    expect(peak, inInclusiveRange(1, FileReceiver.maxActive));
  });

  test('cleans up after a crash, but only its own files', () {
    folder.createSync();
    for (final name in ['ard-0123456789abcdef.part', 'film.part', 'ard-not.part']) {
      File(p.join(folder.path, name)).createSync();
    }
    ReceivingFile.deleteLeftovers(folder.path);
    expect(filesOnDisk(), ['ard-not.part', 'film.part']);
  });
}
