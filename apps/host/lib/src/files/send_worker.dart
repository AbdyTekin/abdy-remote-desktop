import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';

import '../core/host_config.dart';
import 'file_worker.dart';
import 'shared_folders.dart';
import 'transfer_failure.dart';

sealed class SendEvent {
  const SendEvent();
}

class SendReady extends SendEvent {
  const SendReady({required this.name, required this.size});

  final String name;
  final int size;
}

class SendData extends SendEvent {
  const SendData(this.offset, this.data);

  final int offset;
  final Uint8List data;
}

class SendFinished extends SendEvent {
  const SendFinished(this.sha256);

  final String sha256;
}

class SendFailed extends SendEvent {
  const SendFailed(this.code);

  final String code;
}

typedef _Setup = ({List<SharedFolder> shares, String path});

/// Reads and hashes a shared file in its own isolate. It reads ahead only as far as
/// [allowUntil] permits, which is how the receiver's window is respected.
class SendWorker {
  SendWorker._(this._worker);

  static Future<SendWorker> start({
    required List<SharedFolder> shares,
    required String path,
    required void Function(SendEvent event) onEvent,
  }) async => SendWorker._(
    await FileWorker.spawn<_Setup, SendEvent>(
      _run,
      (shares: shares, path: path),
      onEvent: onEvent,
      onCrash: () => onEvent(const SendFailed('read_failed')),
      name: 'file-send',
    ),
  );

  final FileWorker<SendEvent> _worker;

  /// Lets the worker read up to file position [offset].
  void allowUntil(int offset) => _worker.send(offset);

  Future<void> stop() => _worker.stop();

  static void _run((SendPort, _Setup) start) {
    final (events, setup) = start;
    final ({RandomAccessFile file, String name, int size}) source;
    try {
      source = SharedFolders(setup.shares).open(setup.path);
    } on TransferFailure catch (failure) {
      events.send(SendFailed(failure.code));
      return;
    }
    final digest = AccumulatorSink<Digest>();
    final hash = sha256.startChunkedConversion(digest);
    final commands = ReceivePort();
    var offset = 0;

    void close() {
      commands.close();
      source.file.closeSync();
    }

    void sendUntil(int limit) {
      try {
        while (offset < source.size && offset < limit) {
          final data = source.file.readSync(kFileChunkSize);
          // The file became shorter while it was being read.
          if (data.isEmpty) throw const TransferFailure('read_failed');
          hash.add(data);
          events.send(SendData(offset, data));
          offset += data.length;
        }
        if (offset < source.size) return;
        // More than announced: the file grew, and the receiver would refuse the rest.
        if (offset > source.size) throw const TransferFailure('read_failed');
        hash.close();
        close();
        events.send(SendFinished(digest.events.single.toString()));
      } on TransferFailure catch (failure) {
        close();
        events.send(SendFailed(failure.code));
      } on FileSystemException {
        close();
        events.send(const SendFailed('read_failed'));
      }
    }

    commands.listen((message) => message is int ? sendUntil(message) : close());
    events
      ..send(commands.sendPort)
      ..send(SendReady(name: source.name, size: source.size));
  }
}
