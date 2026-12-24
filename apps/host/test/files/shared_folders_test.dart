import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/files/file_sender.dart';
import 'package:ard_host/src/files/shared_folders.dart';
import 'package:ard_host/src/files/transfer_failure.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/fakes.dart';

void main() {
  late Directory root;
  late String shared;
  late SharedFolders folders;

  setUp(() {
    root = Directory.systemTemp.createTempSync('ard-shared-');
    shared = p.join(root.path, 'Belgeler');
    Directory(p.join(shared, 'Alt klasör')).createSync(recursive: true);
    File(p.join(shared, 'ödev.txt')).writeAsStringSync('içerik');
    File(p.join(shared, 'Alt klasör', 'b.txt')).writeAsStringSync('b');
    // Neighbors that must stay out of reach; the second one shares the prefix.
    File(p.join(root.path, 'gizli.txt')).writeAsStringSync('gizli');
    Directory(p.join(root.path, 'Belgeler-2')).createSync();
    File(p.join(root.path, 'Belgeler-2', 'c.txt')).writeAsStringSync('c');
    folders = SharedFolders([SharedFolder(name: 'Belgeler', path: shared)]);
  });

  tearDown(() => root.deleteSync(recursive: true));

  Matcher fails(String code) =>
      throwsA(isA<TransferFailure>().having((failure) => failure.code, 'code', code));

  test('lists shares, folders and files', () {
    expect(folders.list('').entries.single.name, 'Belgeler');
    final entries = folders.list('Belgeler').entries;
    expect(entries.map((e) => (e.name, e.isFolder)), [('Alt klasör', true), ('ödev.txt', false)]);
    expect(entries.last.size, 7);
    expect(folders.list('Belgeler/Alt klasör').entries.single.name, 'b.txt');
  });

  test('shares nothing by default', () {
    expect(const SharedFolders([]).list('').entries, isEmpty);
    expect(() => const SharedFolders([]).list('Belgeler'), fails('not_found'));
  });

  test('refuses every written way out', () {
    for (final path in [
      'Belgeler/..',
      'Belgeler/../gizli.txt',
      'Belgeler/Alt klasör/../../gizli.txt',
      r'Belgeler/..\gizli.txt',
      r'Belgeler\..\gizli.txt',
      'Belgeler/.. /gizli.txt',
      'Belgeler/...',
      'Belgeler//gizli.txt',
      'Belgeler/',
      '/Belgeler',
      'Belgeler/./ödev.txt',
      'Belgeler/ödev.txt::\$DATA',
      'Belgeler/C:/Windows/win.ini',
      'Belgeler/\u0000',
    ]) {
      expect(() => folders.open(path), fails('forbidden'), reason: path);
      expect(() => folders.list(path), fails('forbidden'), reason: path);
    }
    for (final path in ['..', 'Belgeler-2/c.txt', root.path.split(p.separator).first]) {
      expect(() => folders.open(path), throwsA(isA<TransferFailure>()), reason: path);
    }
  });

  test('links that lead out are invisible and refused', () {
    Link(p.join(shared, 'dosya-link.txt')).createSync(p.join(root.path, 'gizli.txt'));
    Link(p.join(shared, 'klasör-link')).createSync(p.join(root.path, 'Belgeler-2'));
    Link(p.join(shared, 'iç-link')).createSync(p.join(shared, 'Alt klasör'));
    expect(
      folders.list('Belgeler').entries.map((e) => e.name),
      unorderedEquals(['Alt klasör', 'iç-link', 'ödev.txt']),
    );
    expect(() => folders.open('Belgeler/dosya-link.txt'), fails('forbidden'));
    expect(() => folders.open('Belgeler/klasör-link/c.txt'), fails('forbidden'));
    expect(() => folders.list('Belgeler/klasör-link'), fails('forbidden'));
    final inside = folders.open('Belgeler/iç-link/b.txt');
    expect(inside.name, 'b.txt');
    inside.file.closeSync();
  });

  test('junctions that lead out are invisible and refused', () {
    final junction = p.join(shared, 'kavşak');
    final made = Process.runSync('cmd', [
      '/c',
      'mklink',
      '/J',
      junction,
      p.join(root.path, 'Belgeler-2'),
    ]);
    expect(made.exitCode, 0);
    expect(folders.list('Belgeler').entries.map((e) => e.name), isNot(contains('kavşak')));
    expect(() => folders.open('Belgeler/kavşak/c.txt'), fails('forbidden'));
    expect(() => folders.list('Belgeler/kavşak'), fails('forbidden'));
    Directory(junction).deleteSync();
  }, testOn: 'windows');

  test('hidden files are invisible and refused', () {
    final hidden = p.join(shared, '.gizli');
    File(hidden).writeAsStringSync('x');
    if (Platform.isWindows) Process.runSync('attrib', ['+h', hidden]);
    expect(folders.list('Belgeler').entries.map((e) => e.name), isNot(contains('.gizli')));
    expect(() => folders.open('Belgeler/.gizli'), fails('not_found'));
  });

  test('names for shares are unique and have no separators', () {
    expect(shareNameFor(r'C:\Users\a\Belgeler', []), 'Belgeler');
    expect(shareNameFor(r'D:\Belgeler', ['Belgeler']), 'Belgeler (1)');
    expect(shareNameFor(r'D:\', []), 'D');
  });

  group('sending', () {
    late List<FileMessage> sent;
    late BytesBuilder received;
    late int maxAhead;
    late FileSender sender;

    setUp(() {
      sent = [];
      received = BytesBuilder();
      maxAhead = 0;
      sender = FileSender(
        shares: () => folders.shares,
        send: (message) {
          sent.add(message);
          return true;
        },
        sendChunk: (chunk) async {
          expect(chunk.offset, received.length);
          received.add(chunk.data);
          final confirmed = sent.isEmpty ? 0 : maxAhead;
          expect(received.length - confirmed, lessThanOrEqualTo(kFileWindow + kFileChunkSize));
        },
      );
    });

    tearDown(() => sender.close());

    test('stays within the window and ends with the right hash', () async {
      final data = Uint8List.fromList(List.generate(kFileWindow * 2 + 12345, (i) => i * 31 % 251));
      File(p.join(shared, 'büyük.bin')).writeAsBytesSync(data);
      await sender.onGet(const FileGet(ref: 'r', path: 'Belgeler/büyük.bin'));
      await until(() => sent.isNotEmpty);
      final offer = sent.single as FileOffer;
      expect((offer.name, offer.size, offer.ref), ('büyük.bin', data.length, 'r'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(received.length, 0, reason: 'nothing is sent before the phone accepts');

      sender.onAccept(FileAccept(offer.transfer));
      await until(() => received.length >= kFileWindow);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(received.length, lessThan(kFileWindow + kFileChunkSize));

      while (sent.whereType<FileDone>().isEmpty) {
        maxAhead = received.length;
        sender.onProgress(FileProgress(transfer: offer.transfer, received: received.length));
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(received.toBytes(), data);
      expect(sent.whereType<FileDone>().single.sha256, sha256.convert(data).toString());
      expect(sender.isIdle, isFalse);
      sender.onResult(FileResult(transfer: offer.transfer, code: 'ok'));
      expect(sender.isIdle, isTrue);
    });

    test('a phone that claims to have more than was sent gets no more', () async {
      final data = Uint8List(kFileWindow * 3);
      File(p.join(shared, 'büyük.bin')).writeAsBytesSync(data);
      final network = Completer<void>();
      var handedOver = 0;
      final slow = FileSender(
        shares: () => folders.shares,
        send: (message) {
          sent.add(message);
          return true;
        },
        sendChunk: (chunk) async {
          await network.future;
          handedOver += chunk.data.length;
        },
      );
      addTearDown(slow.close);
      await slow.onGet(const FileGet(ref: 'r', path: 'Belgeler/büyük.bin'));
      await until(() => sent.isNotEmpty);
      final transfer = (sent.single as FileOffer).transfer;
      slow.onAccept(FileAccept(transfer));
      for (final lie in [0x1FFFFFFFFFFFFF, data.length, 0]) {
        slow.onProgress(FileProgress(transfer: transfer, received: lie));
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
      network.complete();
      await until(() => handedOver >= kFileWindow);
      // Time in which a sender that believed the phone would send the rest.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      // One window, plus the one chunk that was on its way.
      expect(handedOver, lessThanOrEqualTo(kFileWindow + 2 * kFileChunkSize));
      expect(sent.whereType<FileDone>(), isEmpty);
    });

    test('asking and giving up quickly does not pile up workers', () async {
      var peak = 0;
      for (var i = 0; i < 60; i++) {
        unawaited(sender.onGet(FileGet(ref: '$i', path: 'Belgeler/ödev.txt')));
        // Numbers are easy to guess, also before the offer.
        sender.onResult(FileResult(transfer: i + 1, code: 'declined'));
        peak = max(peak, sender.workerCount);
      }
      expect(peak, FileSender.maxActive);
      expect(sent.whereType<FileGetFailed>().map((m) => m.code).toSet(), {'busy'});
      await until(() => sender.workerCount == 0);
    });

    test('explains a refusal', () async {
      await sender.onGet(const FileGet(ref: 'r', path: 'Belgeler/../gizli.txt'));
      await until(() => sent.isNotEmpty);
      final failed = sent.single as FileGetFailed;
      expect((failed.ref, failed.code), ('r', 'forbidden'));
      expect(received.length, 0);
    });
  });
}
