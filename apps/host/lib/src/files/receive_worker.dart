import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'file_worker.dart';
import 'receiving_file.dart';
import 'transfer_failure.dart';

sealed class ReceiveEvent {
  const ReceiveEvent();
}

class ReceiveReady extends ReceiveEvent {
  const ReceiveReady();
}

class ReceiveProgress extends ReceiveEvent {
  const ReceiveProgress(this.received);

  final int received;
}

class ReceiveFinished extends ReceiveEvent {
  const ReceiveFinished(this.savedName);

  final String savedName;
}

class ReceiveFailed extends ReceiveEvent {
  const ReceiveFailed(this.code);

  final String code;
}

typedef _Setup = ({String folder, String name, int size});

/// Runs a [ReceivingFile] in its own isolate, so writing and hashing a large file never
/// delays input or the user interface.
class ReceiveWorker {
  ReceiveWorker._(this._worker);

  static Future<ReceiveWorker> start({
    required String folder,
    required String name,
    required int size,
    required void Function(ReceiveEvent event) onEvent,
  }) async => ReceiveWorker._(
    await FileWorker.spawn<_Setup, ReceiveEvent>(
      _run,
      (folder: folder, name: name, size: size),
      onEvent: onEvent,
      onCrash: () => onEvent(const ReceiveFailed('write_failed')),
      name: 'file-receive',
    ),
  );

  final FileWorker<ReceiveEvent> _worker;

  void write(int offset, Uint8List data) => _worker.send((offset, data));

  void finish(String sha256) => _worker.send(sha256);

  /// Completes when the partial file, if there still is one, has been deleted.
  Future<void> discard() => _worker.stop();

  static void _run((SendPort, _Setup) start) {
    final (events, setup) = start;
    final ReceivingFile file;
    try {
      file = ReceivingFile.open(folder: setup.folder, offeredName: setup.name, size: setup.size);
    } on TransferFailure catch (failure) {
      events.send(ReceiveFailed(failure.code));
      return;
    }
    final commands = ReceivePort();
    commands.listen((message) {
      try {
        switch (message) {
          case (final int offset, final Uint8List data):
            file.write(offset, data);
            events.send(ReceiveProgress(file.received));
          case final String sha256:
            final name = file.finish(sha256);
            commands.close();
            events.send(ReceiveFinished(name));
          default:
            commands.close();
            file.discard();
        }
      } on TransferFailure catch (failure) {
        commands.close();
        file.discard();
        events.send(ReceiveFailed(failure.code));
      }
    });
    events
      ..send(commands.sendPort)
      ..send(const ReceiveReady());
  }
}
